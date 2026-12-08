// lib/presentation/pages/message_detail_page.dart
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:path_provider/path_provider.dart';
import 'package:temp_box/core/theme/app_palette.dart';
import 'package:temp_box/core/widgets/app_drawer.dart';
import 'package:temp_box/core/widgets/loading_indicator.dart';
import 'package:temp_box/core/widgets/theme_toggle_button.dart';
import 'package:temp_box/domain/entities/message_entity.dart';
import 'package:temp_box/presentation/pages/routing/app_router.dart';
import 'package:temp_box/presentation/providers/message_repository_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/widgets/utils/date_formatter.dart';

class MessageDetailPage extends ConsumerWidget {
  final String messageId;

  const MessageDetailPage({super.key, required this.messageId});

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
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
            child: const Text("Nie"),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: cs.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text("Tak, usuń"),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await ref.read(messageRepositoryProvider).deleteMessage(messageId);
      if (context.mounted) context.go(RouteNames.mailBox);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messageRepo = ref.watch(messageRepositoryProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Wiadomość"),
        leading: BackButton(onPressed: () => context.go(RouteNames.mailBox)),
        actions: [
          const ThemeToggleButton(),
          IconButton(
            icon: Icon(Icons.delete_outline_rounded, color: cs.error),
            tooltip: "Usuń wiadomość",
            onPressed: () => _confirmDelete(context, ref),
          ),
          const SizedBox(width: 4),
        ],
      ),
      drawer: const AppDrawer(),
      body: FutureBuilder<MessageEntity>(
        future: messageRepo.messageFrom(messageId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: LoadingIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  "Błąd podczas wczytywania wiadomości: ${snapshot.error}",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ),
            );
          }

          final message = snapshot.data!;
          final fromName = message.from.values.isNotEmpty
              ? message.from.values.first
              : "Nieznany nadawca";
          final sentTime = DateFormatter().formattedDate(message.createdAt);
          final retentionDate = DateFormatter().formattedDate(
            message.retentionDate,
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ---------- Header ----------
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.subject.isNotEmpty
                                  ? message.subject
                                  : "(Brak tematu)",
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                height: 1.25,
                                color: cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    gradient:
                                        AppPalette.gradient.primaryGradient,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    fromName.isNotEmpty
                                        ? fromName[0].toUpperCase()
                                        : "?",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Od",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                      Text(
                                        fromName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: cs.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _InfoChip(
                                  icon: Icons.schedule_rounded,
                                  label: "Wysłano: $sentTime",
                                ),
                                Tooltip(
                                  message:
                                      "Po tym czasie, wiadomość zostanie usunięta",
                                  child: _InfoChip(
                                    icon: Icons.hourglass_bottom_rounded,
                                    label: "Przechowywanie do: $retentionDate",
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ---------- Body ----------
                    if (message.html.isNotEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: message.html.map<Widget>((htmlPart) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: HtmlWidget(
                                  htmlPart,
                                  textStyle: Theme.of(
                                    context,
                                  ).textTheme.bodyMedium?.copyWith(height: 1.5),
                                  onTapUrl: (url) async {
                                    final uri = Uri.parse(url);
                                    if (await canLaunchUrl(uri)) {
                                      await launchUrl(
                                        uri,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    } else if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Nie można otworzyć linku: $url',
                                          ),
                                        ),
                                      );
                                    }
                                    return true;
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),

                    // ---------- Attachments ----------
                    if (message.hasAttachments) ...[
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.attach_file_rounded,
                                    size: 18,
                                    color: cs.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    "Załączniki",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: cs.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Tooltip(
                                message: "Naciśnij, aby pobrać załącznik",
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: message.attachments.map<Widget>((
                                    attachment,
                                  ) {
                                    return ActionChip(
                                      avatar: Icon(
                                        Icons.download_rounded,
                                        size: 18,
                                        color: cs.onPrimaryContainer,
                                      ),
                                      label: Text(
                                        attachment.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      backgroundColor: cs.primaryContainer,
                                      labelStyle: TextStyle(
                                        color: cs.onPrimaryContainer,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      side: BorderSide.none,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      onPressed: () async {
                                        try {
                                          final bytes = await messageRepo
                                              .downloadAttachment(
                                                attachment.downloadUrl,
                                              );

                                          final dir =
                                              await getTemporaryDirectory();
                                          final filePath =
                                              "${dir.path}/${attachment.name}";
                                          await File(
                                            filePath,
                                          ).writeAsBytes(bytes);

                                          await OpenFilex.open(filePath);
                                        } catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  "Błąd pobierania: $e",
                                                ),
                                              ),
                                            );
                                          }
                                        }
                                      },
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: cs.onSurfaceVariant),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
