import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/codex_theme.dart';
import '../../core/theme/codex_tokens.dart';
import '../../models/lore_entry.dart';
import '../../providers/codex_providers.dart';
import '../../widgets/codex_ambient_shell.dart';
import '../../widgets/codex_components.dart';
import '../../widgets/codex_memorandums_list.dart';
import '../../widgets/codex_rich_text.dart';
import 'codex_link_navigator.dart';

class LoreEntryDetailScreen extends ConsumerWidget {
  const LoreEntryDetailScreen({
    super.key,
    required this.entry,
    this.previewPendingRevision = false,
  });

  final LoreEntry entry;
  final bool previewPendingRevision;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final globalMode = ref.watch(globalThemeModeProvider);
    final readerMode = ref.watch(readerThemeOverrideProvider) ?? globalMode;
    final fontSize = ref.watch(readerFontSizeProvider);
    final useLiveStream = ref.watch(firebaseReadyProvider) && !entry.isSeedEntry;

    final liveStream = useLiveStream
        ? ref
              .watch(firestoreServiceProvider)
              .watchLoreEntryById(entry.division, entry.id)
        : Stream.value(entry);

    return Theme(
      data: CodexTheme.build(readerMode),
      child: StreamBuilder<LoreEntry?>(
        stream: liveStream,
        initialData: entry,
        builder: (context, snap) {
          final rawCurrent = snap.data ?? entry;
          final current = previewPendingRevision
              ? rawCurrent.withPendingRevision()
              : rawCurrent;
          final p = context.codex;
          final classColor = current.classificationColor;
          final orderedKeys = _orderedAttributeKeys(current);

          return Scaffold(
            backgroundColor: p.background,
            body: CodexAmbientBackground(
              child: SafeArea(
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 86),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 740),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  CodexIconPillButton(
                                    label: '‹ ${current.division.label}',
                                    onTap: () => Navigator.of(context).pop(),
                                  ),
                                  Row(
                                    children: [
                                      if (current.isOfficialCanon)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: p.pillSurface,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            border: Border.all(color: p.accent),
                                          ),
                                          child: Text(
                                            'Canon',
                                            style: CodexTypography.badge(
                                              p.accent,
                                            ),
                                          ),
                                        ),
                                      if (current.isSeedEntry) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: p.pillSurface,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            border: Border.all(color: p.border),
                                          ),
                                          child: Text(
                                            'Archive Seed',
                                            style: CodexTypography.badge(
                                              p.textMuted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              CodexSectionCard(
                                padding: const EdgeInsets.all(16),
                                glowColor: classColor,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${current.division.glyph}  ${current.entryCode}',
                                          style: CodexTypography.dossierTitle(
                                            p.accent,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: classColor.withValues(
                                              alpha: 0.16,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            border: Border.all(
                                              color: classColor,
                                            ),
                                          ),
                                          child: Text(
                                            current.classification,
                                            style: CodexTypography.badge(
                                              classColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      current.title,
                                      style: CodexTypography.screenTitle(
                                        p.textPrimary,
                                      ).copyWith(fontSize: 22),
                                    ),
                                    const SizedBox(height: 10),
                                    _LoreMetaRow(
                                      label: current.division.originFieldLabel,
                                      value: current.originOrDomain,
                                    ),
                                    for (final key in orderedKeys) ...[
                                      const SizedBox(height: 6),
                                      _LoreMetaRow(
                                        label: key,
                                        value: current.attributes[key]!,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (current.summary.trim().isNotEmpty) ...[
                                const SizedBox(height: 12),
                                CodexSectionCard(
                                  padding: const EdgeInsets.all(14),
                                  borderColor: current.division.accentColor
                                      .withValues(alpha: 0.45),
                                  glowColor: current.division.accentColor,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'SYNOPSIS',
                                        style: CodexTypography.artifactId(
                                          p.accent,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        current.summary,
                                        style: CodexTypography.body(
                                          p.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              CodexSectionCard(
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'ARCHIVED DOSSIER',
                                      style: CodexTypography.artifactId(
                                        p.accent,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    if (current.dossierContent.trim().isEmpty)
                                      Text(
                                        'No further dossier records transcribed.',
                                        style: CodexTypography.transcript(
                                          p.textPrimary,
                                          fontSize: fontSize,
                                        ),
                                      )
                                    else
                                      CodexRichText(
                                        content: current.dossierContent,
                                        baseFontSize: fontSize,
                                        onLinkTap: (link) =>
                                            navigateToCodexLog(
                                              context,
                                              ref,
                                              link,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                              CodexMemorandumsList(
                                memorandums: current.memorandums,
                                accentColor: current.division.accentColor,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 14,
                      child: Center(
                        child: CodexReaderToolbar(
                          activeMode: readerMode,
                          onDecreaseFont: () {
                            final next = fontSize >= 21 ? 17.0 : 13.0;
                            ref.read(readerFontSizeProvider.notifier).state =
                                next;
                          },
                          onIncreaseFont: () {
                            final next = fontSize <= 13 ? 17.0 : 21.0;
                            ref.read(readerFontSizeProvider.notifier).state =
                                next;
                          },
                          onSelectMode: (m) =>
                              ref
                                      .read(
                                        readerThemeOverrideProvider.notifier,
                                      )
                                      .state =
                                  m,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<String> _orderedAttributeKeys(LoreEntry entry) {
    final ordered = <String>[];
    for (final k in entry.division.attributeKeys) {
      if (entry.attributes.containsKey(k)) ordered.add(k);
    }
    for (final k in entry.attributes.keys) {
      if (!ordered.contains(k)) ordered.add(k);
    }
    return ordered;
  }
}

class _LoreMetaRow extends StatelessWidget {
  const _LoreMetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 144,
          child: Text(label, style: CodexTypography.metadata(p.textMuted)),
        ),
        Expanded(
          child: Text(value, style: CodexTypography.body(p.textPrimary)),
        ),
      ],
    );
  }
}
