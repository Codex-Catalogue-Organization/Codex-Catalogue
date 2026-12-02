import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/markup/codex_markup.dart';
import '../../core/theme/codex_theme.dart';
import '../../core/theme/codex_tokens.dart';
import '../../models/app_user.dart';
import '../../models/artifact.dart';
import '../../providers/codex_providers.dart';
import '../../widgets/codex_ambient_shell.dart';
import '../../widgets/codex_components.dart';
import '../../widgets/codex_memorandums_list.dart';
import '../../widgets/codex_rich_text.dart';
import '../archive/codex_link_navigator.dart';
import '../transcribe/transcribe_screen.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    super.key,
    required this.artifact,
    this.backLabel = '‹ Archive',
    this.previewPendingRevision = false,
  });

  final Artifact artifact;
  final String backLabel;
  final bool previewPendingRevision;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  bool _bypassFlagOverlay = false;
  bool _routeSettled = false;
  Animation<double>? _routeAnim;
  Stream<Artifact?>? _liveArtifactStream;
  final _scrollCtrl = ScrollController();
  late final CodexReadCompletionTracker _completionTracker =
      CodexReadCompletionTracker(
        scrollController: _scrollCtrl,
        onCompleted: _awardReadCompletion,
      );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final anim = ModalRoute.of(context)?.animation;
    if (anim != _routeAnim) {
      _routeAnim?.removeStatusListener(_onRouteStatus);
      _routeAnim = anim;
      if (anim == null || anim.isCompleted) {
        _routeSettled = true;
        _startCompletionTrackingIfEligible();
      } else {
        anim.addStatusListener(_onRouteStatus);
      }
    }
  }

  void _onRouteStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_routeSettled && mounted) {
      setState(() => _routeSettled = true);
      _startCompletionTrackingIfEligible();
    }
  }

  void _startCompletionTrackingIfEligible() {
    if (!ref.read(firebaseReadyProvider) ||
        widget.previewPendingRevision ||
        widget.artifact.status != ArtifactStatus.approved) {
      return;
    }
    _completionTracker.start();
  }

  Future<void> _awardReadCompletion() async {
    final ready = ref.read(firebaseReadyProvider);
    final user = ref.read(currentUserProvider).valueOrNull;
    if (!ready || user == null || widget.previewPendingRevision) return;
    if (widget.artifact.status != ArtifactStatus.approved) return;
    try {
      final awarded = await ref
          .read(firestoreServiceProvider)
          .awardTruthPointsOnce(
            userId: user.uid,
            claimKey: CodexTruthPoints.artifactCompleteClaim(widget.artifact.id),
            points: CodexTruthPoints.storyComplete,
          );
      if (awarded > 0 && mounted) {
        showCodexToast(context, '✦ +$awarded Truth Points · Completed reading');
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _routeAnim?.removeStatusListener(_onRouteStatus);
    _completionTracker.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final globalMode = ref.watch(globalThemeModeProvider);
    final readerMode = ref.watch(readerThemeOverrideProvider) ?? globalMode;
    final sceneEnabled = ref.watch(readerBackdropEnabledProvider);
    final fontSize = ref.watch(readerFontSizeProvider);
    final vaultMap = ref.watch(vaultProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;

    final ready = ref.watch(firebaseReadyProvider);
    if (_routeSettled && ready && _liveArtifactStream == null) {
      _liveArtifactStream = ref
          .read(firestoreServiceProvider)
          .watchArtifactById(widget.artifact.id);
    }

    return Theme(
      data: CodexTheme.build(readerMode),
      child: StreamBuilder<Artifact?>(
        stream: _routeSettled && ready ? _liveArtifactStream : null,
        initialData: widget.artifact,
        builder: (context, snap) {
          final rawArt = snap.data ?? widget.artifact;
          final art =
              widget.previewPendingRevision ? rawArt.withPendingRevision() : rawArt;
          final p = context.codex;
          final vaultEntry = vaultMap[art.id];
          final isBookmarked = vaultEntry?.isBookmarked ?? false;
          final isOffline = vaultEntry?.isOfflineSaved ?? false;
          final showFlagged = art.isFlagged && !_bypassFlagOverlay;
          final canRevise =
              user != null && (user.uid == art.authorId || user.role.isCouncil);

          final hasCustomBackdrop = art.backdropStyle?.isCustomized ?? false;

          return Scaffold(
            backgroundColor: p.background,
            body: CodexAmbientBackground(
              style: art.backdropStyle,
              enabled: sceneEnabled,
              child: SafeArea(
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      controller: _scrollCtrl,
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
                                    label: widget.backLabel,
                                    onTap: () => Navigator.of(context).pop(),
                                  ),
                                  Row(
                                    children: [
                                      CodexIconPillButton(
                                        label: isBookmarked ? '★' : '☆',
                                        active: isBookmarked,
                                        onTap: () async {
                                          final next = await ref
                                              .read(vaultProvider.notifier)
                                              .toggleBookmark(art);
                                          if (user != null &&
                                              ref.read(firebaseReadyProvider)) {
                                            await ref
                                                .read(firestoreServiceProvider)
                                                .toggleUserBookmark(
                                                  userId: user.uid,
                                                  artifactId: art.id,
                                                  bookmark: next,
                                                );
                                          }
                                          if (context.mounted) {
                                            showCodexToast(
                                              context,
                                              next
                                                  ? 'Bookmarked'
                                                  : 'Removed bookmark',
                                            );
                                          }
                                        },
                                      ),
                                      const SizedBox(width: 6),
                                      CodexIconPillButton(
                                        label: '⇩',
                                        active: isOffline,
                                        onTap: () async {
                                          final next = await ref
                                              .read(vaultProvider.notifier)
                                              .toggleOffline(art);
                                          if (context.mounted) {
                                            showCodexToast(
                                              context,
                                              next
                                                  ? 'Saved for offline reading'
                                                  : 'Removed offline copy',
                                            );
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              _DossierHeaderCard(artifact: art),
                              for (final section in art.sectionOrder)
                                _OrderedSectionBlock(
                                  section: section,
                                  artifact: art,
                                  fontSize: fontSize,
                                  localImagePath: vaultEntry?.localImagePath,
                                  onLinkTap: (link) =>
                                      navigateToCodexLog(context, ref, link),
                                ),
                              CodexMemorandumsList(
                                memorandums: art.memorandums,
                                accentColor: art.anomalyClass.color,
                              ),
                              if (art.status == ArtifactStatus.approved &&
                                  !widget.previewPendingRevision) ...[
                                const SizedBox(height: 16),
                                _VoteBar(
                                  artifact: art,
                                  userId: user?.uid,
                                  enableStream: _routeSettled,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 14,
                      child: Center(
                        child: CodexReaderToolbar(
                          activeMode: readerMode,
                          sceneActive: hasCustomBackdrop ? sceneEnabled : null,
                          onToggleScene: hasCustomBackdrop
                              ? () => ref
                                        .read(
                                          readerBackdropEnabledProvider
                                              .notifier,
                                        )
                                        .state =
                                    !sceneEnabled
                              : null,
                          onDecreaseFont: () {
                            final next = fontSize >= 21
                                ? 17.0
                                : (fontSize <= 13 ? 13.0 : 13.0);
                            ref.read(readerFontSizeProvider.notifier).state =
                                next;
                          },
                          onIncreaseFont: () {
                            final next = fontSize <= 13
                                ? 17.0
                                : (fontSize >= 21 ? 21.0 : 21.0);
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
                    if (showFlagged)
                      Positioned.fill(
                        child: _FlaggedAnomalyOverlay(
                          rating: art.rating,
                          canRevise: canRevise,
                          onProceed: () =>
                              setState(() => _bypassFlagOverlay = true),
                          onRevise: () {
                            Navigator.of(context).pushReplacement(
                              buildCodexSlideRoute<void>(
                                StudioWizardScreen(initialArtifact: art),
                              ),
                            );
                          },
                          onBack: () => Navigator.of(context).pop(),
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
}

class _DossierHeaderCard extends StatelessWidget {
  const _DossierHeaderCard({required this.artifact});

  final Artifact artifact;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    return CodexSectionCard(
      padding: const EdgeInsets.all(15),
      glowColor: artifact.anomalyClass.color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                artifact.bracketedCode,
                style: CodexTypography.dossierTitle(p.textPrimary),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: artifact.anomalyClass.color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: artifact.anomalyClass.color),
                ),
                child: Text(
                  artifact.anomalyClass.label,
                  style: CodexTypography.badge(artifact.anomalyClass.color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _DossierRow(label: 'Origin', value: artifact.historicalOrigin),
          const SizedBox(height: 4),
          _DossierRow(label: 'Catalogued by', value: artifact.clairvoyanceName),
          if (artifact.status != ArtifactStatus.approved) ...[
            const SizedBox(height: 4),
            _DossierRow(
              label: 'Status',
              value: artifact.status.displayLabel,
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderedSectionBlock extends StatelessWidget {
  const _OrderedSectionBlock({
    required this.section,
    required this.artifact,
    required this.fontSize,
    required this.localImagePath,
    required this.onLinkTap,
  });

  final ArtifactSection section;
  final Artifact artifact;
  final double fontSize;
  final String? localImagePath;
  final ValueChanged<CodexLogLink> onLinkTap;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    return switch (section) {
      ArtifactSection.description =>
        artifact.description.trim().isEmpty
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(top: 14),
                child: CodexSectionCard(
                  padding: const EdgeInsets.all(14),
                  glowColor: artifact.anomalyClass.color,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LOG DESCRIPTION',
                        style: CodexTypography.artifactId(p.accent),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        artifact.description.trim(),
                        style: CodexTypography.body(p.textPrimary),
                      ),
                    ],
                  ),
                ),
              ),
      ArtifactSection.illustration => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: _RelicVisualFrame(
          artifact: artifact,
          localImagePath: localImagePath,
        ),
      ),
      ArtifactSection.recovery =>
        artifact.adventurerRecoveryNote.trim().isEmpty
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(top: 14),
                child: CodexSectionCard(
                  padding: const EdgeInsets.all(14),
                  glowColor: artifact.anomalyClass.color,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ADVENTURER RECOVERY LOG',
                        style: CodexTypography.artifactId(p.accent),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        artifact.adventurerRecoveryNote.trim(),
                        style: CodexTypography.body(p.textPrimary),
                      ),
                    ],
                  ),
                ),
              ),
      ArtifactSection.chapter => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: CodexRichText(
          content: artifact.chapterContent,
          baseFontSize: fontSize,
          onLinkTap: onLinkTap,
        ),
      ),
    };
  }
}

class _DossierRow extends StatelessWidget {
  const _DossierRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 88,
          child: Text(label, style: CodexTypography.dossierLabel(p.textMuted)),
        ),
        Expanded(
          child: Text(
            value,
            style: CodexTypography.dossierLabel(p.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _RelicVisualFrame extends StatelessWidget {
  const _RelicVisualFrame({required this.artifact, this.localImagePath});

  final Artifact artifact;
  final String? localImagePath;

  void _inspectImage(BuildContext context, Widget image) {
    final p = context.codex;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: p.accent.withValues(alpha: 0.7)),
        ),
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: image,
              ),
            ),
            IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.of(ctx).pop(),
              icon: Icon(Icons.close, color: p.textPrimary),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    if (localImagePath != null && File(localImagePath!).existsSync()) {
      final file = File(localImagePath!);
      return CodexIllustrationFrame(
        maxHeight: 340,
        onTap: () => _inspectImage(
          context,
          Image.file(file, fit: BoxFit.contain),
        ),
        child: Image.file(
          file,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const CorruptedVisionFallback(),
        ),
      );
    }

    final url = artifact.primaryImageUrl;
    if (url == null) {
      final staged = artifact.stagedImageBase64;
      if (staged != null && staged.isNotEmpty) {
        try {
          final bytes = base64Decode(staged);
          return CodexIllustrationFrame(
            maxHeight: 340,
            onTap: () => _inspectImage(
              context,
              Image.memory(bytes, fit: BoxFit.contain),
            ),
            child: Image.memory(
              bytes,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const CorruptedVisionFallback(),
            ),
          );
        } catch (_) {
          return const CorruptedVisionFallback();
        }
      }
      return const CorruptedVisionFallback();
    }

    return CodexIllustrationFrame(
      maxHeight: 340,
      onTap: () => _inspectImage(
        context,
        CachedNetworkImage(imageUrl: url, fit: BoxFit.contain),
      ),
      child: CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.contain,
        placeholder: (_, _) => Container(
          height: 180,
          color: p.surface,
          alignment: Alignment.center,
          child: CircularProgressIndicator(color: p.accent),
        ),
        errorWidget: (_, _, _) => const CorruptedVisionFallback(),
      ),
    );
  }
}

class _VoteBar extends ConsumerWidget {
  const _VoteBar({
    required this.artifact,
    this.userId,
    this.enableStream = true,
  });

  final Artifact artifact;
  final String? userId;
  final bool enableStream;

  Future<void> _submitVote(
    BuildContext context,
    WidgetRef ref,
    bool ready,
    int voteValue,
  ) async {
    if (userId == null || !ready) return;
    final awarded = await ref
        .read(firestoreServiceProvider)
        .castVote(
          artifactId: artifact.id,
          userId: userId!,
          voteValue: voteValue,
        );
    if (awarded > 0 && context.mounted) {
      showCodexToast(context, '✦ +$awarded Truth Points · Vote recorded');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.codex;
    final ready = ref.watch(firebaseReadyProvider);
    final voteStream = enableStream && ready && userId != null
        ? ref
              .watch(firestoreServiceProvider)
              .watchUserVote(artifact.id, userId!)
        : null;

    return StreamBuilder<int>(
      stream: voteStream,
      initialData: 0,
      builder: (context, snap) {
        final myVote = snap.data ?? 0;
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  'Rate this chapter',
                  style: CodexTypography.metadata(p.textMuted),
                ),
                const SizedBox(width: 8),
                CodexIconPillButton(
                  label: '▲',
                  active: myVote == 1,
                  onTap: () => _submitVote(context, ref, ready, 1),
                ),
                const SizedBox(width: 6),
                CodexIconPillButton(
                  label: '▼',
                  active: myVote == -1,
                  onTap: () => _submitVote(context, ref, ready, -1),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: p.pillSurface,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                artifact.signedRating,
                style: CodexTypography.chip(
                  artifact.rating < 0 ? p.danger : p.textMuted,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FlaggedAnomalyOverlay extends StatelessWidget {
  const _FlaggedAnomalyOverlay({
    required this.rating,
    required this.canRevise,
    required this.onProceed,
    required this.onRevise,
    required this.onBack,
  });

  final int rating;
  final bool canRevise;
  final VoidCallback onProceed;
  final VoidCallback onRevise;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    final signed = rating >= 0 ? '+$rating' : '−${rating.abs()}';
    return Stack(
      fit: StackFit.expand,
      children: [
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
          child: Container(color: p.background.withValues(alpha: 0.80)),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Container(
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.danger),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('⚠', style: TextStyle(fontSize: 26, color: p.accent)),
                  const SizedBox(height: 6),
                  Text(
                    'Flagged anomaly',
                    style: CodexTypography.warningHeading(p.danger),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Readers rated this chapter $signed, below the visibility threshold.',
                    textAlign: TextAlign.center,
                    style: CodexTypography.body(p.textMuted),
                  ),
                  const SizedBox(height: 12),
                  CodexButton(label: 'Proceed anyway', onTap: onProceed),
                  if (canRevise) ...[
                    const SizedBox(height: 8),
                    CodexButton(
                      label: 'Revise transcription',
                      filled: false,
                      onTap: onRevise,
                    ),
                  ],
                  const SizedBox(height: 8),
                  CodexButton(
                    label: 'Back to archive',
                    filled: false,
                    mutedOutline: true,
                    onTap: onBack,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
