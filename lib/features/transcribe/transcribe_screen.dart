import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/markup/codex_markup_controller.dart';
import '../../core/theme/codex_theme.dart';
import '../../core/theme/codex_tokens.dart';
import '../../models/artifact.dart';
import '../../models/lore_entry.dart';
import '../../providers/codex_providers.dart';
import '../../widgets/codex_ambient_shell.dart';
import '../../widgets/codex_components.dart';
import '../auth/auth_screen.dart';
import 'widgets/chapter_composer.dart';
import 'widgets/memorandum_editor_section.dart';

class TranscribeScreen extends ConsumerStatefulWidget {
  const TranscribeScreen({super.key});

  @override
  ConsumerState<TranscribeScreen> createState() => _TranscribeScreenState();
}

class _TranscribeScreenState extends ConsumerState<TranscribeScreen> {
  ArtifactStatus? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final submissionsAsync = ref.watch(authorSubmissionsProvider);
    final realmSubs =
        ref.watch(authorLoreSubmissionsProvider(ArchiveDivision.realms)).valueOrNull ??
        const <LoreEntry>[];
    final goiSubs =
        ref
            .watch(
              authorLoreSubmissionsProvider(ArchiveDivision.groupsOfInterest),
            )
            .valueOrNull ??
        const <LoreEntry>[];
    final entitySubs =
        ref.watch(authorLoreSubmissionsProvider(ArchiveDivision.entities)).valueOrNull ??
        const <LoreEntry>[];
    final allLoreSubs = [...realmSubs, ...goiSubs, ...entitySubs];

    if (user == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'CLAIRVOYANCE STUDIO',
              style: CodexTypography.screenTitle(p.textPrimary)
                  .copyWith(letterSpacing: 1.5),
            ),
            Text(
              'Transcribe recovered artifact memories',
              style: CodexTypography.metadata(p.textMuted),
            ),
            const Spacer(),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: CodexSectionCard(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit_note, size: 36, color: p.accent),
                      const SizedBox(height: 10),
                      Text(
                        'Only initiated Scribes of The Clairvoyance may transcribe artifact memories.',
                        textAlign: TextAlign.center,
                        style: CodexTypography.body(p.textMuted),
                      ),
                      const SizedBox(height: 16),
                      CodexButton(
                        label: 'Sign Up / Sign In to Transcribe',
                        onTap: () => Navigator.of(context).push(
                          buildCodexSlideRoute(
                            const AuthScreen(initialSignUp: true),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Spacer(),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CLAIRVOYANCE STUDIO',
                      style: CodexTypography.screenTitle(p.textPrimary)
                          .copyWith(letterSpacing: 1.5),
                    ),
                    Text(
                      'Your memory transcriptions & drafts',
                      style: CodexTypography.metadata(p.textMuted),
                    ),
                  ],
                ),
              ),
              CodexIconPillButton(
                label: '＋ New',
                active: true,
                onTap: () =>
                    Navigator.of(context)
                        .push(buildCodexSlideRoute(const StudioWizardScreen())),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                CodexChip(
                  label: 'All',
                  selected: _statusFilter == null,
                  onTap: () => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 6),
                for (final s in ArtifactStatus.values) ...[
                  CodexChip(
                    label: s.displayLabel,
                    selected: _statusFilter == s,
                    onTap: () => setState(
                      () => _statusFilter = _statusFilter == s ? null : s,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: switch (submissionsAsync) {
              AsyncData(:final value) => Builder(
                builder: (context) {
                  final filtered = _statusFilter == null
                      ? value
                      : value
                            .where((a) => a.status == _statusFilter)
                            .toList();
                  final filteredLore = _statusFilter == null
                      ? allLoreSubs
                      : allLoreSubs
                            .where((e) => e.status == _statusFilter)
                            .toList();
                  if (filtered.isEmpty && filteredLore.isEmpty) {
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: CodexSectionCard(
                          padding: const EdgeInsets.all(22),
                          child: Text(
                            value.isEmpty && allLoreSubs.isEmpty
                                ? 'No transcriptions submitted yet. Tap ＋ New to open the Clairvoyance Studio.'
                                : 'No transcriptions match this status filter.',
                            textAlign: TextAlign.center,
                            style: CodexTypography.body(p.textMuted),
                          ),
                        ),
                      ),
                    );
                  }

                  final combinedCount = filtered.length + filteredLore.length;
                  return ListView.separated(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: combinedCount,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) {
                      if (i >= filtered.length) {
                        final lore = filteredLore[i - filtered.length];
                        final statusText = lore.hasPendingRevision
                            ? '${lore.status.displayLabel} · Revision pending'
                            : lore.status.displayLabel;
                        final codePrefix = lore.status == ArtifactStatus.approved
                            ? '[${lore.entryCode}] · '
                            : '';
                        return CodexSectionCard(
                          padding: const EdgeInsets.all(13),
                          glowColor: lore.classificationColor,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    lore.division.glyph,
                                    style: CodexTypography.chip(
                                      lore.division.accentColor,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      lore.title,
                                      style: CodexTypography.cardTitle(
                                        p.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.pillSurface,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      statusText,
                                      style: CodexTypography.badge(
                                        lore.status == ArtifactStatus.approved &&
                                                !lore.hasPendingRevision
                                            ? AnomalyClass.beneficial.color
                                            : p.accent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$codePrefix${lore.division.label} · ${lore.classification} · ${lore.originOrDomain}',
                                style: CodexTypography.metadata(p.textMuted),
                              ),
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: CodexIconPillButton(
                                  label: lore.status == ArtifactStatus.approved
                                      ? 'Edit'
                                      : 'Edit',
                                  onTap: () => Navigator.of(ctx).push(
                                    buildCodexSlideRoute(
                                      StudioWizardScreen(
                                        initialLoreEntry: lore,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      final item = filtered[i];
                      final statusText = item.hasPendingRevision
                          ? '${item.status.displayLabel} · Revision pending'
                          : item.status.displayLabel;
                      final codePrefix = item.status == ArtifactStatus.approved
                          ? '[${item.numberCode}] · '
                          : '';
                      return CodexSectionCard(
                        padding: const EdgeInsets.all(13),
                        glowColor: item.anomalyClass.color,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: item.anomalyClass.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: CodexTypography.cardTitle(
                                      p.textPrimary,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.pillSurface,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    statusText,
                                    style: CodexTypography.badge(
                                      item.status == ArtifactStatus.approved &&
                                              !item.hasPendingRevision
                                          ? AnomalyClass.beneficial.color
                                          : p.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$codePrefix${item.anomalyClass.label} · ${item.historicalOrigin}',
                              style: CodexTypography.metadata(p.textMuted),
                            ),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: CodexIconPillButton(
                                label: 'Edit',
                                onTap: () => Navigator.of(ctx).push(
                                  buildCodexSlideRoute(
                                    StudioWizardScreen(initialArtifact: item),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
              AsyncError(:final error) => Center(
                child: Text(
                  'Error loading submissions: $error',
                  style: CodexTypography.body(p.danger),
                ),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

class StudioWizardScreen extends ConsumerStatefulWidget {
  const StudioWizardScreen({
    super.key,
    this.initialArtifact,
    this.initialLoreEntry,
    this.initialDivision,
  });

  final Artifact? initialArtifact;
  final LoreEntry? initialLoreEntry;
  final ArchiveDivision? initialDivision;

  @override
  ConsumerState<StudioWizardScreen> createState() => _StudioWizardScreenState();
}

class _StudioWizardScreenState extends ConsumerState<StudioWizardScreen> {
  late ArchiveDivision _division;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _eraCtrl;
  late final TextEditingController _descriptionCtrl;
  late final TextEditingController _recoveryCtrl;
  late final CodexMarkupEditingController _chapterCtrl;
  late Map<String, TextEditingController> _attributeCtrls;
  late List<TextEditingController> _memorandumCtrls;
  AnomalyClass? _anomalyClass;
  String? _loreClassification;
  String? _stagedBase64;
  late List<ArtifactSection> _sectionOrder;
  String? _validationError;
  bool _submitting = false;

  bool get _isPublishedRevision =>
      (widget.initialArtifact?.status == ArtifactStatus.approved) ||
      (widget.initialLoreEntry?.status == ArtifactStatus.approved);

  @override
  void initState() {
    super.initState();
    final initArt = widget.initialArtifact?.withPendingRevision();
    final initLore = widget.initialLoreEntry?.withPendingRevision();
    _division =
        initLore?.division ??
        (initArt != null
            ? ArchiveDivision.artifacts
            : (widget.initialDivision ?? ArchiveDivision.artifacts));
    _titleCtrl = TextEditingController(
      text: initLore?.title ?? initArt?.title ?? '',
    );
    _eraCtrl = TextEditingController(
      text: initLore?.originOrDomain ?? initArt?.historicalOrigin ?? '',
    );
    _descriptionCtrl = TextEditingController(
      text: initLore?.summary ?? initArt?.description ?? '',
    );
    _recoveryCtrl = TextEditingController(
      text: initArt?.adventurerRecoveryNote ?? '',
    );
    _chapterCtrl = CodexMarkupEditingController(
      text: initLore?.dossierContent ?? initArt?.chapterContent ?? '',
    );
    _anomalyClass = initArt?.anomalyClass;
    _loreClassification = initLore?.classification;
    _stagedBase64 = initArt?.stagedImageBase64;
    _sectionOrder = List.of(
      initArt?.sectionOrder ?? kDefaultArtifactSectionOrder,
    );
    _attributeCtrls = _buildAttributeCtrls(
      _division,
      initLore?.attributes ?? const {},
    );
    final seedMemos =
        initLore?.memorandums ?? initArt?.memorandums ?? const <String>[];
    _memorandumCtrls = [
      for (final memo in seedMemos) TextEditingController(text: memo),
    ];
    if (initArt == null && initLore == null) _restoreLocalDraft();
  }

  void _addMemorandum() {
    setState(() => _memorandumCtrls.add(TextEditingController()));
  }

  void _removeMemorandum(int index) {
    if (index < 0 || index >= _memorandumCtrls.length) return;
    final removed = _memorandumCtrls.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  List<String> _collectedMemorandums() => _memorandumCtrls
      .map((c) => c.text.trim())
      .where((text) => text.isNotEmpty)
      .toList();

  Map<String, TextEditingController> _buildAttributeCtrls(
    ArchiveDivision division,
    Map<String, String> seed,
  ) => {
    for (final key in division.attributeKeys)
      key: TextEditingController(text: seed[key] ?? ''),
  };

  void _selectDivision(ArchiveDivision next) {
    if (_division == next) return;
    for (final c in _attributeCtrls.values) {
      c.dispose();
    }
    setState(() {
      _division = next;
      _loreClassification = null;
      _validationError = null;
      _attributeCtrls = _buildAttributeCtrls(next, const {});
    });
  }

  Future<void> _restoreLocalDraft() async {
    final draft = await ref.read(vaultLocalServiceProvider).loadLocalDraft();
    if (draft == null || !mounted) return;
    setState(() {
      _titleCtrl.text = (draft['title'] as String?) ?? '';
      _eraCtrl.text = (draft['era'] as String?) ?? '';
      _descriptionCtrl.text = (draft['description'] as String?) ?? '';
      _recoveryCtrl.text = (draft['recovery'] as String?) ?? '';
      _chapterCtrl.text = (draft['chapter'] as String?) ?? '';
      if (draft['anomalyClass'] != null) {
        _anomalyClass = AnomalyClass.fromString(
          draft['anomalyClass'] as String?,
        );
      }
      _stagedBase64 = draft['stagedBase64'] as String?;
      final rawOrder = draft['sectionOrder'];
      if (rawOrder is List) {
        _sectionOrder = List.of(ArtifactSection.normalizeOrder(rawOrder));
      }
      final rawMemos = Artifact.parseMemorandums(draft['memorandums']);
      if (rawMemos.isNotEmpty) {
        for (final c in _memorandumCtrls) {
          c.dispose();
        }
        _memorandumCtrls = [
          for (final m in rawMemos) TextEditingController(text: m),
        ];
      }
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _eraCtrl.dispose();
    _descriptionCtrl.dispose();
    _recoveryCtrl.dispose();
    _chapterCtrl.dispose();
    for (final c in _attributeCtrls.values) {
      c.dispose();
    }
    for (final c in _memorandumCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validateForm() {
    String? error;
    if (_division == ArchiveDivision.artifacts) {
      if (_titleCtrl.text.trim().isEmpty) {
        error = 'Enter an artifact title.';
      } else if (_anomalyClass == null) {
        error = 'Select an anomaly class.';
      } else if (_eraCtrl.text.trim().isEmpty) {
        error = 'Enter an era, time, or place of origin.';
      } else if (_descriptionCtrl.text.trim().isEmpty) {
        error = 'Enter a short description of what is recorded in the logs.';
      } else if (_recoveryCtrl.text.trim().isEmpty) {
        error = 'Enter the Adventurer recovery log.';
      } else if (_chapterCtrl.text.trim().isEmpty) {
        error = 'Write the Discoverer POV chapter.';
      }
    } else {
      if (_titleCtrl.text.trim().isEmpty) {
        error = 'Enter a ${_division.label.toLowerCase()} title.';
      } else if ((_loreClassification ?? '').trim().isEmpty) {
        error = 'Select a classification.';
      } else if (_eraCtrl.text.trim().isEmpty) {
        error = 'Enter ${_division.originFieldLabel.toLowerCase()}.';
      } else if (_descriptionCtrl.text.trim().isEmpty) {
        error = 'Enter a short summary.';
      } else if (_chapterCtrl.text.trim().isEmpty) {
        error = 'Write the full dossier entry.';
      }
    }
    setState(() => _validationError = error);
    return error == null;
  }

  Future<void> _pickIllustration() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 960,
      maxHeight: 640,
      imageQuality: 72,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() => _stagedBase64 = base64Encode(bytes));
  }

  Future<void> _saveDraft() async {
    await ref.read(vaultLocalServiceProvider).saveLocalDraft({
      'title': _titleCtrl.text.trim(),
      'description': _descriptionCtrl.text.trim(),
      'recovery': _recoveryCtrl.text.trim(),
      'chapter': _chapterCtrl.text.trim(),
      'anomalyClass': _anomalyClass?.label,
      'era': _eraCtrl.text.trim(),
      'stagedBase64': _stagedBase64,
      'sectionOrder': _sectionOrder.map((s) => s.key).toList(),
      'memorandums': _collectedMemorandums(),
    });
    if (mounted) showCodexToast(context, 'Draft saved on this device');
  }

  Future<void> _submitForReview() async {
    if (!_validateForm()) return;
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null) return;

    setState(() => _submitting = true);
    try {
      final fs = ref.read(firestoreServiceProvider);
      final memos = _collectedMemorandums();
      if (_division == ArchiveDivision.artifacts) {
        final baseArt = widget.initialArtifact;
        final artifact = Artifact(
          id: baseArt?.id ?? '',
          artifactNumber: baseArt?.artifactNumber,
          title: _titleCtrl.text.trim(),
          description: _descriptionCtrl.text.trim(),
          anomalyClass: _anomalyClass ?? AnomalyClass.cursed,
          historicalOrigin: _eraCtrl.text.trim(),
          discovererPerspective: 'First-hand Discoverer Account',
          adventurerRecoveryNote: _recoveryCtrl.text.trim(),
          clairvoyanceName: baseArt?.clairvoyanceName ?? user.displayName,
          chapterContent: _chapterCtrl.text.trim(),
          imageUrls: baseArt?.imageUrls ?? const [],
          stagedImageBase64: _stagedBase64,
          sectionOrder: List.unmodifiable(_sectionOrder),
          memorandums: memos,
          authorId: baseArt?.authorId ?? user.uid,
          status: baseArt?.status ?? ArtifactStatus.pending,
          visibility: baseArt?.visibility ?? ArtifactVisibility.public,
          isOfficialCanon: baseArt?.isOfficialCanon ?? false,
          upvotes: baseArt?.upvotes ?? 0,
          downvotes: baseArt?.downvotes ?? 0,
          downvoteThreshold: baseArt?.downvoteThreshold ?? -10,
          updatedAt: DateTime.now(),
        );

        if (_isPublishedRevision) {
          await fs.submitPublishedArtifactRevision(artifact);
        } else {
          await fs.saveSubmission(artifact.copyWith(status: ArtifactStatus.pending));
          await ref.read(vaultLocalServiceProvider).clearLocalDraft();
        }
      } else {
        final baseLore = widget.initialLoreEntry;
        final attrs = <String, String>{};
        _attributeCtrls.forEach((key, ctrl) {
          final v = ctrl.text.trim();
          if (v.isNotEmpty) attrs[key] = v;
        });
        final entry = LoreEntry(
          id: baseLore?.id ?? '',
          division: _division,
          entryNumber: baseLore?.entryNumber,
          entryCode: baseLore?.entryCode ?? 'PENDING',
          title: _titleCtrl.text.trim(),
          classification: _loreClassification!.trim(),
          originOrDomain: _eraCtrl.text.trim(),
          summary: _descriptionCtrl.text.trim(),
          dossierContent: _chapterCtrl.text.trim(),
          attributes: attrs,
          memorandums: memos,
          authorId: baseLore?.authorId ?? user.uid,
          status: baseLore?.status ?? ArtifactStatus.pending,
          isOfficialCanon: baseLore?.isOfficialCanon ?? false,
          updatedAt: DateTime.now(),
        );
        if (_isPublishedRevision) {
          await fs.submitPublishedLoreRevision(entry);
        } else {
          await fs.saveLoreSubmission(
            entry.copyWith(
              status: ArtifactStatus.pending,
              isOfficialCanon: false,
            ),
          );
        }
      }

      if (!mounted) return;
      showCodexToast(
        context,
        _isPublishedRevision
            ? 'Revision submitted for Council review'
            : 'Submitted for review',
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _validationError = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _reorderSections(int oldIndex, int newIndex) {
    setState(() {
      final moved = _sectionOrder.removeAt(oldIndex);
      _sectionOrder.insert(newIndex, moved);
    });
  }

  void _moveSectionBy(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _sectionOrder.length) return;
    setState(() {
      final moved = _sectionOrder.removeAt(index);
      _sectionOrder.insert(target, moved);
    });
  }

  List<String> _buildEraSuggestions() {
    final base =
        ref.watch(loreConfigProvider).valueOrNull?.historicalOrigins ??
        const ['Ancient Egypt', 'Rome', 'Athens', 'Multiverse'];
    final arts = ref.watch(approvedArtifactsProvider).valueOrNull ?? const [];
    final seen = <String>{};
    final result = <String>[];

    void addOrigin(String raw) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return;
      if (seen.add(trimmed.toLowerCase())) result.add(trimmed);
    }

    for (final origin in base) {
      addOrigin(origin);
    }
    for (final art in arts) {
      addOrigin(art.historicalOrigin);
    }
    return result;
  }

  Widget _buildSectionBody(ArtifactSection section, double baseFontSize) =>
      switch (section) {
        ArtifactSection.description => TextField(
          controller: _descriptionCtrl,
          maxLines: 3,
          style: CodexTypography.body(context.codex.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Briefly describe what is recorded across these logs…',
          ),
        ),
        ArtifactSection.recovery => TextField(
          controller: _recoveryCtrl,
          maxLines: 5,
          style: CodexTypography.textArea(context.codex.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Where it was found, who held it, what was lost…',
          ),
        ),
        ArtifactSection.chapter => ChapterComposer(
          controller: _chapterCtrl,
          baseFontSize: baseFontSize,
        ),
        ArtifactSection.illustration => _IllustrationSectionBody(
          stagedBase64: _stagedBase64,
          onAttach: _pickIllustration,
          onRemove: () => setState(() => _stagedBase64 = null),
        ),
      };

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    ref.watch(currentUserProvider);
    final eraSuggestions = _buildEraSuggestions();
    final baseFontSize = ref.watch(readerFontSizeProvider);

    return Scaffold(
      backgroundColor: p.background,
      body: CodexAmbientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CodexIconPillButton(
                          label: '‹ Cancel',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isPublishedRevision
                                    ? 'SUBMIT REVISION'
                                    : (widget.initialArtifact != null ||
                                          widget.initialLoreEntry != null)
                                    ? 'REVISE TRANSCRIPTION'
                                    : 'NEW TRANSCRIPTION',
                                style: CodexTypography.screenTitle(
                                  p.textPrimary,
                                ).copyWith(letterSpacing: 1.4),
                              ),
                              Text(
                                _isPublishedRevision
                                    ? 'Live published version stays active until Council approves your edits'
                                    : 'Set identity, dynamic era, and arrange dossier sections freely',
                                style: CodexTypography.metadata(p.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (widget.initialArtifact == null &&
                        widget.initialLoreEntry == null) ...[
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final div in ArchiveDivision.values)
                            CodexChip(
                              label: '${div.glyph} ${div.label}',
                              selected: _division == div,
                              dotColor: div.accentColor,
                              onTap: () => _selectDivision(div),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (_division == ArchiveDivision.artifacts) ...[
                      _IdentityCard(
                        titleCtrl: _titleCtrl,
                        eraCtrl: _eraCtrl,
                        anomalyClass: _anomalyClass,
                        eraSuggestions: eraSuggestions,
                        onSelectClass: (c) => setState(() => _anomalyClass = c),
                        onSelectEraSuggestion: (era) => setState(() {
                          _eraCtrl.text = era;
                        }),
                        onEraChanged: () => setState(() {}),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'DOSSIER SECTION ORDER',
                              style: CodexTypography.artifactId(p.accent),
                            ),
                          ),
                          Text(
                            'Drag or use ↑ / ↓',
                            style: CodexTypography.metadata(p.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        onReorderItem: _reorderSections,
                        itemCount: _sectionOrder.length,
                        itemBuilder: (ctx, i) {
                          final section = _sectionOrder[i];
                          return _ReorderableSectionCard(
                            key: ValueKey(section),
                            index: i,
                            total: _sectionOrder.length,
                            section: section,
                            onMoveUp:
                                i > 0 ? () => _moveSectionBy(i, -1) : null,
                            onMoveDown: i < _sectionOrder.length - 1
                                ? () => _moveSectionBy(i, 1)
                                : null,
                            child: _buildSectionBody(section, baseFontSize),
                          );
                        },
                      ),
                    ] else ...[
                      _LoreIdentityCard(
                        division: _division,
                        titleCtrl: _titleCtrl,
                        originCtrl: _eraCtrl,
                        classification: _loreClassification,
                        attributeCtrls: _attributeCtrls,
                        onSelectClassification: (c) =>
                            setState(() => _loreClassification = c),
                      ),
                      const SizedBox(height: 12),
                      CodexSectionCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Summary',
                              style: CodexTypography.chip(p.accent),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _descriptionCtrl,
                              maxLines: 3,
                              style: CodexTypography.body(p.textPrimary),
                              decoration: const InputDecoration(
                                hintText:
                                    'Concise summary shown in the Archive index…',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      CodexSectionCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Dossier Entry',
                              style: CodexTypography.chip(p.accent),
                            ),
                            const SizedBox(height: 8),
                            ChapterComposer(
                              controller: _chapterCtrl,
                              baseFontSize: baseFontSize,
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    MemorandumEditorSection(
                      controllers: _memorandumCtrls,
                      onAdd: _addMemorandum,
                      onRemove: _removeMemorandum,
                    ),
                    if (_validationError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _validationError!,
                        style: CodexTypography.metadata(p.danger),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: CodexButton(
                            label: 'Cancel',
                            filled: false,
                            mutedOutline: true,
                            onTap: () => Navigator.of(context).pop(),
                          ),
                        ),
                        if (_division == ArchiveDivision.artifacts &&
                            !_isPublishedRevision) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: CodexButton(
                              label: 'Save draft',
                              filled: false,
                              onTap: _saveDraft,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    CodexButton(
                      label: _submitting
                          ? 'Submitting...'
                          : _isPublishedRevision
                          ? 'Submit revision for review'
                          : 'Submit for review',
                      onTap: _submitting ? null : _submitForReview,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.titleCtrl,
    required this.eraCtrl,
    required this.anomalyClass,
    required this.eraSuggestions,
    required this.onSelectClass,
    required this.onSelectEraSuggestion,
    required this.onEraChanged,
  });

  final TextEditingController titleCtrl;
  final TextEditingController eraCtrl;
  final AnomalyClass? anomalyClass;
  final List<String> eraSuggestions;
  final ValueChanged<AnomalyClass> onSelectClass;
  final ValueChanged<String> onSelectEraSuggestion;
  final VoidCallback onEraChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    final currentEra = eraCtrl.text.trim().toLowerCase();

    return CodexSectionCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Artifact title', style: CodexTypography.chip(p.textMuted)),
          const SizedBox(height: 6),
          TextField(
            controller: titleCtrl,
            style: CodexTypography.body(p.textPrimary),
            decoration: const InputDecoration(
              hintText: 'e.g. The Silent Astrolabe',
            ),
          ),
          const SizedBox(height: 14),
          Text('Anomaly class', style: CodexTypography.chip(p.textMuted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final c in AnomalyClass.values)
                CodexChip(
                  label: c.label,
                  selected: anomalyClass == c,
                  dotColor: c.color,
                  onTap: () => onSelectClass(c),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Era / Origin (anywhere)',
            style: CodexTypography.chip(p.textMuted),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: eraCtrl,
            onChanged: (_) => onEraChanged(),
            style: CodexTypography.body(p.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Enter any era, year, or place (e.g. 1920s London, Outer Rim)...',
            ),
          ),
          if (eraSuggestions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final era in eraSuggestions)
                  CodexChip(
                    label: era,
                    selected: currentEra == era.toLowerCase(),
                    onTap: () => onSelectEraSuggestion(era),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReorderableSectionCard extends StatelessWidget {
  const _ReorderableSectionCard({
    super.key,
    required this.index,
    required this.total,
    required this.section,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.child,
  });

  final int index;
  final int total;
  final ArtifactSection section;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    return Padding(
      padding: EdgeInsets.only(bottom: index < total - 1 ? 12 : 0),
      child: CodexSectionCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Icon(
                        Icons.drag_indicator,
                        size: 18,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${index + 1} · ${section.label}',
                    style: CodexTypography.chip(p.accent),
                  ),
                ),
                IconButton(
                  tooltip: 'Move ${section.label} up',
                  visualDensity: VisualDensity.compact,
                  iconSize: 18,
                  color: onMoveUp != null ? p.textPrimary : p.border,
                  onPressed: onMoveUp,
                  icon: const Icon(Icons.arrow_upward),
                ),
                IconButton(
                  tooltip: 'Move ${section.label} down',
                  visualDensity: VisualDensity.compact,
                  iconSize: 18,
                  color: onMoveDown != null ? p.textPrimary : p.border,
                  onPressed: onMoveDown,
                  icon: const Icon(Icons.arrow_downward),
                ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _IllustrationSectionBody extends StatelessWidget {
  const _IllustrationSectionBody({
    required this.stagedBase64,
    required this.onAttach,
    required this.onRemove,
  });

  final String? stagedBase64;
  final VoidCallback onAttach;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (stagedBase64 != null && stagedBase64!.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 150,
              decoration: BoxDecoration(
                border: Border.all(color: p.accent),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Image.memory(
                base64Decode(stagedBase64!),
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          )
        else
          const CorruptedVisionFallback(),
        const SizedBox(height: 10),
        CodexButton(
          label: stagedBase64 != null
              ? 'Remove illustration'
              : 'Attach illustration',
          filled: false,
          onTap: stagedBase64 != null ? onRemove : onAttach,
        ),
        const SizedBox(height: 8),
        Text(
          'Without an illustration, readers see the redacted fallback card.',
          style: CodexTypography.metadata(p.textMuted),
        ),
      ],
    );
  }
}

class _LoreIdentityCard extends StatelessWidget {
  const _LoreIdentityCard({
    required this.division,
    required this.titleCtrl,
    required this.originCtrl,
    required this.classification,
    required this.attributeCtrls,
    required this.onSelectClassification,
  });

  final ArchiveDivision division;
  final TextEditingController titleCtrl;
  final TextEditingController originCtrl;
  final String? classification;
  final Map<String, TextEditingController> attributeCtrls;
  final ValueChanged<String> onSelectClassification;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    return CodexSectionCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${division.label} title', style: CodexTypography.chip(p.textMuted)),
          const SizedBox(height: 6),
          TextField(
            controller: titleCtrl,
            style: CodexTypography.body(p.textPrimary),
            decoration: InputDecoration(
              hintText: 'Enter ${division.label.toLowerCase()} name...',
            ),
          ),
          const SizedBox(height: 14),
          Text('Classification', style: CodexTypography.chip(p.textMuted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final option in division.classificationOptions)
                CodexChip(
                  label: option,
                  selected: classification == option,
                  dotColor: division.accentColor,
                  onTap: () => onSelectClassification(option),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(division.originFieldLabel, style: CodexTypography.chip(p.textMuted)),
          const SizedBox(height: 6),
          TextField(
            controller: originCtrl,
            style: CodexTypography.body(p.textPrimary),
            decoration: InputDecoration(
              hintText: 'Enter ${division.originFieldLabel.toLowerCase()}...',
            ),
          ),
          for (final entry in attributeCtrls.entries) ...[
            const SizedBox(height: 12),
            Text(entry.key, style: CodexTypography.chip(p.textMuted)),
            const SizedBox(height: 6),
            TextField(
              controller: entry.value,
              style: CodexTypography.body(p.textPrimary),
              decoration: InputDecoration(hintText: 'Optional (${entry.key})'),
            ),
          ],
        ],
      ),
    );
  }
}
