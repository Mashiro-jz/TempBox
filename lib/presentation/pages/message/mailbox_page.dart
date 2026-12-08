// lib/presentation/pages/mailbox_page.dart
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:temp_box/core/theme/app_palette.dart';
import 'package:temp_box/core/widgets/app_drawer.dart';
import 'package:temp_box/core/widgets/error_card.dart';
import 'package:temp_box/core/widgets/loading_indicator.dart';
import 'package:temp_box/core/widgets/theme_toggle_button.dart';
import 'package:temp_box/domain/entities/message_entity.dart';
import 'package:temp_box/presentation/providers/auth_provider.dart';
import 'package:temp_box/presentation/providers/message_repository_provider.dart';

enum _Filter { all, unread, attachments }

class MailboxPage extends ConsumerStatefulWidget {
  const MailboxPage({super.key});

  @override
  ConsumerState<MailboxPage> createState() => _MailboxPageState();
}

class _MailboxPageState extends ConsumerState<MailboxPage> {
  final _searchController = TextEditingController();
  String _query = '';
  _Filter _filter = _Filter.all;

  /// Wiadomości usunięte lokalnie (znikają od razu, zanim odpowie serwer).
  final Set<String> _hiddenIds = {};

  // Stream trzymamy w stanie, żeby wpisywanie w wyszukiwarkę
  // nie zakładało za każdym razem nowej subskrypcji.
  Object? _repo;
  Stream<List<MessageEntity>>? _stream;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    // ignore: unused_result
    ref.refresh(messageRepositoryProvider);
    setState(() => _repo = null); // wymusza nowy stream
    await Future.delayed(const Duration(milliseconds: 600));
  }

  Future<void> _delete(MessageEntity message) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _hiddenIds.add(message.id));
    try {
      await ref.read(messageRepositoryProvider).deleteMessage(message.id);
      messenger.showSnackBar(
        const SnackBar(content: Text("Wiadomość usunięta")),
      );
    } catch (e) {
      if (mounted) setState(() => _hiddenIds.remove(message.id));
      messenger.showSnackBar(
        SnackBar(content: Text("Nie udało się usunąć: $e")),
      );
    }
  }

  bool _matches(MessageEntity m) {
    if (_filter == _Filter.unread && m.seen) return false;
    if (_filter == _Filter.attachments && !m.hasAttachments) return false;
    if (_query.isEmpty) return true;

    final from = m.from.values.isNotEmpty ? m.from.values.first : '';
    final haystack = '$from ${m.subject} ${m.intro} ${m.text}'.toLowerCase();
    return haystack.contains(_query);
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(messageRepositoryProvider);
    if (!identical(repo, _repo)) {
      _repo = repo;
      _stream = repo.allMessages();
    }
    final address = ref.watch(authProvider).user?.address;

    return Scaffold(
      drawer: const AppDrawer(),
      body: StreamBuilder<List<MessageEntity>>(
        stream: _stream,
        builder: (context, snapshot) {
          final loading = snapshot.connectionState == ConnectionState.waiting;
          final all = (snapshot.data ?? const <MessageEntity>[])
              .where((m) => !_hiddenIds.contains(m.id))
              .toList();
          final filtered = all.where(_matches).toList();
          final unreadCount = all.where((m) => !m.seen).length;
          final attachCount = all.where((m) => m.hasAttachments).length;
          final hasData = !loading && !snapshot.hasError;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverAppBar(
                  floating: true,
                  snap: true,
                  title: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          gradient: AppPalette.gradient.primaryGradient,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.mark_email_unread_rounded,
                          color: Colors.white,
                          size: 17,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text("TempBox"),
                    ],
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded),
                      tooltip: "Odśwież",
                      onPressed: _refresh,
                    ),
                    const ThemeToggleButton(),
                    const SizedBox(width: 4),
                  ],
                ),

                // ---------- Karta z adresem i statystykami ----------
                SliverToBoxAdapter(
                  child: _Pad(
                    top: 4,
                    child: _HeroCard(
                      address: address,
                      total: hasData ? all.length : null,
                      unread: hasData ? unreadCount : null,
                    ),
                  ),
                ),

                // ---------- Wyszukiwarka i filtry ----------
                if (hasData && all.isNotEmpty)
                  SliverToBoxAdapter(
                    child: _Pad(
                      top: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _searchController,
                            textInputAction: TextInputAction.search,
                            onChanged: (v) =>
                                setState(() => _query = v.trim().toLowerCase()),
                            decoration: InputDecoration(
                              hintText: "Szukaj wiadomości",
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _query.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: const Icon(Icons.close_rounded),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _query = '');
                                      },
                                    ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _filterChip(
                                  "Wszystkie",
                                  _Filter.all,
                                  all.length,
                                ),
                                const SizedBox(width: 8),
                                _filterChip(
                                  "Nieprzeczytane",
                                  _Filter.unread,
                                  unreadCount,
                                ),
                                const SizedBox(width: 8),
                                _filterChip(
                                  "Z załącznikami",
                                  _Filter.attachments,
                                  attachCount,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // ---------- Zawartość ----------
                if (loading)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: LoadingIndicator()),
                  )
                else if (snapshot.hasError)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: ErrorCard(
                          message:
                              "Nie udało się pobrać wiadomości: ${snapshot.error}",
                          onRetry: _refresh,
                        ),
                      ),
                    ),
                  )
                else if (all.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyState(
                      icon: Icons.inbox_outlined,
                      title: "Skrzynka jest pusta",
                      subtitle:
                          "Wyślij maila na swój adres — pojawi się tutaj automatycznie.",
                    ),
                  )
                else if (filtered.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyState(
                      icon: Icons.search_off_rounded,
                      title: "Brak wyników",
                      subtitle: "Spróbuj innej frazy lub zmień filtr.",
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.only(top: 16, bottom: 24),
                    sliver: SliverList.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final message = filtered[index];
                        return _Pad(
                          child: _MessageTile(
                            message: message,
                            onTap: () =>
                                context.go("/messageDetails/${message.id}"),
                            onDismissed: () => _delete(message),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _filterChip(String label, _Filter value, int count) {
    final cs = Theme.of(context).colorScheme;
    final selected = _filter == value;

    return ChoiceChip(
      label: Text("$label · $count"),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _filter = value),
      selectedColor: cs.primary,
      backgroundColor: cs.surface,
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : cs.onSurfaceVariant,
      ),
      side: BorderSide(color: selected ? Colors.transparent : cs.outline),
      shape: const StadiumBorder(),
    );
  }
}

// ======================================================================
// Elementy
// ======================================================================

/// Wyśrodkowuje zawartość i ogranicza jej szerokość (tablety / web).
class _Pad extends StatelessWidget {
  final Widget child;
  final double top;

  const _Pad({required this.child, this.top = 0});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, top, 16, 0),
          child: child,
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final String? address;
  final int? total;
  final int? unread;

  const _HeroCard({
    required this.address,
    required this.total,
    required this.unread,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppPalette.gradient.primaryGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppPalette.primary.main.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            // Dekoracyjne kółka
            Positioned(
              top: -40,
              right: -30,
              child: _Circle(size: 140, alpha: 0.10),
            ),
            Positioned(
              bottom: -50,
              left: -20,
              child: _Circle(size: 120, alpha: 0.07),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    address != null
                        ? "Twój adres e-mail"
                        : "Skrzynka odbiorcza",
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          address ?? "Twoje wiadomości",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      if (address != null)
                        Material(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: "Kopiuj adres",
                            icon: const Icon(
                              Icons.copy_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: address!));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Skopiowano adres do schowka"),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _Stat(value: total, label: "Wiadomości"),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Stat(value: unread, label: "Nieprzeczytane"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  final double size;
  final double alpha;

  const _Circle({required this.size, required this.alpha});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: alpha),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final int? value;
  final String label;

  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            value?.toString() ?? "–",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageTile extends StatelessWidget {
  final MessageEntity message;
  final VoidCallback onTap;
  final VoidCallback onDismissed;

  const _MessageTile({
    required this.message,
    required this.onTap,
    required this.onDismissed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final fromName = message.from.values.isNotEmpty
        ? message.from.values.first
        : "Nieznany nadawca";
    final unread = !message.seen;
    final time = _relativeTime(message.createdAt);

    return Dismissible(
      key: ValueKey(message.id),
      direction: DismissDirection.startToEnd,
      onDismissed: (_) => onDismissed(),
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 24),
        decoration: BoxDecoration(
          color: cs.error,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline_rounded, color: Colors.white),
            SizedBox(width: 8),
            Text(
              "Usuń wiadomość",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
      child: Card(
        // Nieprzeczytane: delikatne tło w kolorze akcentu
        color: unread
            ? Color.alphaBlend(cs.primary.withValues(alpha: 0.07), cs.surface)
            : cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: unread ? cs.primary.withValues(alpha: 0.35) : cs.outline,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Avatar(name: fromName, unread: unread),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              fromName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: unread
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                fontSize: 13.5,
                                color: unread
                                    ? cs.onSurface
                                    : cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            time,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: unread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: unread ? cs.primary : cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        message.subject.isNotEmpty
                            ? message.subject
                            : "(Brak tematu)",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: unread
                              ? FontWeight.w700
                              : FontWeight.w600,
                          fontSize: 15.5,
                          letterSpacing: -0.2,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              message.intro.isNotEmpty
                                  ? message.intro
                                  : message.text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: cs.onSurfaceVariant,
                                height: 1.35,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          if (message.hasAttachments)
                            Container(
                              margin: const EdgeInsets.only(left: 10, top: 2),
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.attach_file_rounded,
                                size: 15,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const List<List<Color>> _avatarGradients = [
  [Color(0xFF6366F1), Color(0xFF8B5CF6)],
  [Color(0xFF0EA5E9), Color(0xFF6366F1)],
  [Color(0xFF10B981), Color(0xFF0EA5E9)],
  [Color(0xFFF59E0B), Color(0xFFEF4444)],
  [Color(0xFFEC4899), Color(0xFF8B5CF6)],
  [Color(0xFF14B8A6), Color(0xFF22C55E)],
];

class _Avatar extends StatelessWidget {
  final String name;
  final bool unread;

  const _Avatar({required this.name, required this.unread});

  @override
  Widget build(BuildContext context) {
    // Każdy nadawca dostaje swój stały kolor.
    final seed = name.codeUnits.fold<int>(0, (a, b) => a + b);
    final colors = _avatarGradients[seed % _avatarGradients.length];

    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: unread
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              )
            : null,
        color: unread ? null : colors.first.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : "?",
        style: TextStyle(
          color: unread ? Colors.white : colors.first,
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 44, color: cs.onPrimaryContainer),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: cs.onSurfaceVariant, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

/// Krótki, względny czas: "teraz", "5 min", "2 godz.", "wczoraj", "08.12".
String _relativeTime(Object? raw) {
  final parsed = raw is DateTime ? raw : DateTime.tryParse('$raw');
  if (parsed == null) return '';

  final dt = parsed.toLocal();
  final now = DateTime.now();
  final diff = now.difference(dt);
  String two(int n) => n.toString().padLeft(2, '0');

  if (diff.inMinutes < 1) return "teraz";
  if (diff.inMinutes < 60) return "${diff.inMinutes} min";

  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(dt.year, dt.month, dt.day);
  final days = today.difference(day).inDays;

  if (days == 0) return "${diff.inHours} godz.";
  if (days == 1) return "wczoraj";
  if (dt.year == now.year) return "${two(dt.day)}.${two(dt.month)}";
  return "${two(dt.day)}.${two(dt.month)}.${dt.year}";
}
