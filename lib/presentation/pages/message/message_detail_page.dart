import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mailtm_client/mailtm_client.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:temp_box/core/theme/app_palette.dart';
import 'package:temp_box/core/widgets/error_card.dart';
import 'package:temp_box/core/widgets/loading_indicator.dart';
import 'package:temp_box/core/widgets/theme_toggle_button.dart';
import 'package:temp_box/domain/entities/message_entity.dart';
import 'package:temp_box/presentation/pages/routing/app_router.dart';
import 'package:temp_box/presentation/providers/message_repository_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/widgets/utils/date_formatter.dart';

class MessageDetailPage extends ConsumerStatefulWidget {
  final String messageId;

  const MessageDetailPage({super.key, required this.messageId});

  @override
  ConsumerState<MessageDetailPage> createState() => _MessageDetailPageState();
}

class _MessageDetailPageState extends ConsumerState<MessageDetailPage> {
  late Future<MessageEntity> _messageFuture;
  Object? _repository;
  String? _loadedMessageId;
  final Set<String> _downloadingAttachments = {};
  bool _isDeleting = false;

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(messageRepositoryProvider);
    if (!identical(repository, _repository) ||
        _loadedMessageId != widget.messageId) {
      _repository = repository;
      _loadedMessageId = widget.messageId;
      _messageFuture = repository.messageFrom(widget.messageId);
    }

    return Scaffold(
      body: FutureBuilder<MessageEntity>(
        future: _messageFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _page([
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: LoadingIndicator()),
              ),
            ]);
          }

          if (snapshot.hasError) {
            return _page([
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: ErrorCard(
                      message:
                          "Nie udało się wczytać wiadomości: ${snapshot.error}",
                      onRetry: _reloadMessage,
                    ),
                  ),
                ),
              ),
            ]);
          }

          final message = snapshot.data;
          if (message == null) {
            return _page([
              const SliverFillRemaining(
                hasScrollBody: false,
                child: _MessageStatus(
                  icon: Icons.mail_outline_rounded,
                  title: "Nie znaleziono wiadomości",
                  subtitle: "Wróć do skrzynki i spróbuj ponownie.",
                ),
              ),
            ]);
          }

          return _page(_messageSlivers(message, repository.downloadAttachment));
        },
      ),
    );
  }

  Widget _page(List<Widget> content) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverAppBar(
          floating: true,
          snap: true,
          leading: IconButton(
            tooltip: "Wróć do skrzynki",
            onPressed: () => context.go(RouteNames.mailBox),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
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
                  Icons.mail_outline_rounded,
                  color: Colors.white,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              const Text("Wiadomość"),
            ],
          ),
          actions: [
            const ThemeToggleButton(),
            IconButton(
              tooltip: "Usuń wiadomość",
              onPressed: _isDeleting ? null : _confirmDelete,
              icon: _isDeleting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.delete_outline_rounded,
                      color: Theme.of(context).colorScheme.error,
                    ),
            ),
            const SizedBox(width: 4),
          ],
        ),
        ...content,
      ],
    );
  }

  List<Widget> _messageSlivers(
    MessageEntity message,
    Future<List<int>> Function(String) downloadAttachment,
  ) {
    final fromName = message.from.values.isNotEmpty
        ? message.from.values.first
        : "Nieznany nadawca";
    final dateFormatter = DateFormatter();

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        sliver: SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _MessageHeader(
                    subject: message.subject,
                    fromName: fromName,
                    sentTime: dateFormatter.formattedDate(message.createdAt),
                    retentionDate: dateFormatter.formattedDate(
                      message.retentionDate,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    icon: Icons.article_outlined,
                    title: "Treść wiadomości",
                    child: _messageBody(message),
                  ),
                  if (message.attachments.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _SectionCard(
                      icon: Icons.attach_file_rounded,
                      title: "Załączniki",
                      trailing: _AttachmentCount(
                        count: message.attachments.length,
                      ),
                      child: Column(
                        children: [
                          for (
                            var index = 0;
                            index < message.attachments.length;
                            index++
                          ) ...[
                            if (index > 0) const SizedBox(height: 8),
                            _attachmentTile(
                              message.attachments[index],
                              downloadAttachment,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _messageBody(MessageEntity message) {
    final textStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
      height: 1.65,
      color: Theme.of(context).colorScheme.onSurface,
    );

    if (message.html.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < message.html.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            HtmlWidget(
              message.html[index],
              textStyle: textStyle,
              onTapUrl: (url) => _openLink(url),
            ),
          ],
        ],
      );
    }

    if (message.text.trim().isNotEmpty) {
      return SelectableText(message.text, style: textStyle);
    }

    return const _MessageStatus(
      icon: Icons.mark_email_read_outlined,
      title: "Brak treści",
      subtitle: "Ta wiadomość nie zawiera tekstu.",
      compact: true,
    );
  }

  Widget _attachmentTile(
    Attachment attachment,
    Future<List<int>> Function(String) downloadAttachment,
  ) {
    final isDownloading = _downloadingAttachments.contains(
      attachment.downloadUrl,
    );
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.insert_drive_file_outlined,
              color: cs.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attachment.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: cs.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _formatFileSize(attachment.size),
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: "Pobierz ${attachment.name}",
            onPressed: isDownloading
                ? null
                : () => _downloadAttachment(attachment, downloadAttachment),
            icon: isDownloading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_rounded),
          ),
        ],
      ),
    );
  }

  Future<bool> _openLink(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) {
      _showMessage("Nie można otworzyć tego linku.");
      return true;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) _showMessage("Nie można otworzyć linku: $url");
    } catch (error) {
      _showMessage("Nie udało się otworzyć linku: $error");
    }
    return true;
  }

  Future<void> _downloadAttachment(
    Attachment attachment,
    Future<List<int>> Function(String) downloadAttachment,
  ) async {
    final downloadUrl = attachment.downloadUrl;
    setState(() => _downloadingAttachments.add(downloadUrl));

    try {
      final bytes = await downloadAttachment(downloadUrl);
      final directory = await getTemporaryDirectory();
      final fileName = _safeFileName(attachment.name);
      final file = File("${directory.path}${Platform.pathSeparator}$fileName");
      await file.writeAsBytes(bytes, flush: true);

      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done) {
        _showMessage(
          "Plik zapisano, ale nie można go otworzyć: ${result.message}",
        );
      }
    } catch (error) {
      _showMessage("Nie udało się pobrać załącznika: $error");
    } finally {
      if (mounted) {
        setState(() => _downloadingAttachments.remove(downloadUrl));
      }
    }
  }

  Future<void> _confirmDelete() async {
    final cs = Theme.of(context).colorScheme;
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(Icons.delete_outline_rounded, color: cs.error, size: 32),
        title: const Text("Usuń wiadomość"),
        content: const Text(
          "Czy na pewno chcesz usunąć tę wiadomość? Operacja jest nieodwracalna.",
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text("Anuluj"),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: cs.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text("Usuń wiadomość"),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !mounted) return;
    setState(() => _isDeleting = true);

    try {
      final deleted = await ref
          .read(messageRepositoryProvider)
          .deleteMessage(widget.messageId);
      if (!deleted) {
        throw StateError("Serwer nie potwierdził usunięcia wiadomości.");
      }
      if (mounted) context.go(RouteNames.mailBox);
    } catch (error) {
      _showMessage("Nie udało się usunąć wiadomości: $error");
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _reloadMessage() {
    setState(() {
      final repository = ref.read(messageRepositoryProvider);
      _repository = repository;
      _loadedMessageId = widget.messageId;
      _messageFuture = repository.messageFrom(widget.messageId);
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _safeFileName(String fileName) {
    final name = fileName.split(RegExp(r'[/\\]')).last.trim();
    return name.isEmpty ? "zalacznik" : name;
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return "$bytes B";
    if (bytes < 1024 * 1024) return "${(bytes / 1024).toStringAsFixed(1)} KB";
    return "${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB";
  }
}

class _MessageHeader extends StatelessWidget {
  final String subject;
  final String fromName;
  final String sentTime;
  final String retentionDate;

  const _MessageHeader({
    required this.subject,
    required this.fromName,
    required this.sentTime,
    required this.retentionDate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppPalette.gradient.primaryGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppPalette.primary.main.withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned(
              top: -50,
              right: -36,
              child: _DecorativeCircle(size: 150, opacity: 0.1),
            ),
            Positioned(
              bottom: -66,
              left: -28,
              child: _DecorativeCircle(size: 140, opacity: 0.08),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      "WIADOMOŚĆ",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    subject.isNotEmpty ? subject : "(Brak tematu)",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Text(
                          fromName.isNotEmpty ? fromName[0].toUpperCase() : "?",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "OD NADAWCY",
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.75),
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              fromName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _HeaderInfoPill(
                        icon: Icons.schedule_rounded,
                        label: "Wysłano: $sentTime",
                      ),
                      _HeaderInfoPill(
                        icon: Icons.hourglass_bottom_rounded,
                        label: "Do: $retentionDate",
                        tooltip: "Po tej dacie wiadomość zostanie usunięta",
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

class _HeaderInfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? tooltip;

  const _HeaderInfoPill({
    required this.icon,
    required this.label,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.17),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
    return tooltip == null ? pill : Tooltip(message: tooltip!, child: pill);
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 19, color: cs.onPrimaryContainer),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: cs.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _AttachmentCount extends StatelessWidget {
  final int count;

  const _AttachmentCount({required this.count});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        "$count",
        style: TextStyle(
          color: cs.onSurfaceVariant,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MessageStatus extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool compact;

  const _MessageStatus({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 32,
          vertical: compact ? 14 : 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 48 : 88,
              height: compact ? 48 : 88,
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: compact ? 24 : 40,
                color: cs.onPrimaryContainer,
              ),
            ),
            SizedBox(height: compact ? 10 : 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: cs.onSurface,
                fontSize: compact ? 15 : 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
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

class _DecorativeCircle extends StatelessWidget {
  final double size;
  final double opacity;

  const _DecorativeCircle({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
  }
}
