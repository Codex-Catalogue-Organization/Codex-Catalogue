import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/markup/codex_markup.dart';
import '../../core/theme/codex_theme.dart';
import '../../core/theme/codex_tokens.dart';
import '../../models/artifact.dart';
import '../../models/lore_entry.dart';
import '../../providers/codex_providers.dart';
import '../../widgets/codex_ambient_shell.dart';
import '../../widgets/codex_components.dart';
import '../archive/lore_entry_detail_screen.dart';
import '../reader/reader_screen.dart';

class CouncilScreen extends ConsumerStatefulWidget {
  const CouncilScreen({
    super.key,
    this.initialDivision = ArchiveDivision.artifacts,
  });

  final ArchiveDivision initialDivision;

  @override
  ConsumerState<CouncilScreen> createState() => _CouncilScreenState();
}

class _CouncilScreenState extends ConsumerState<CouncilScreen> {
  late ArchiveDivision _division;
  int _tab = 0; // 0 = Pending, 1 = Published
  String? _selectedId;
  final _numberCtrl = TextEditingController();
  bool _canon = false;
  bool _importantLore = false;
  String? _actionError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _division = widget.initialDivision;
  }

  @override
  void dispose() {
    _numberCtrl.dispose();
    super.dispose();
  }

  void _switchDivision(ArchiveDivision next) {
    if (_division == next) return;
    setState(() {
      _division = next;
      _tab = 0;
      _selectedId = null;
      _importantLore = false;
      _actionError = null;
    });
  }

  void _switchTab(int nextTab) {
    if (_tab == nextTab) return;
    setState(() {
      _tab = nextTab;
      _selectedId = null;
      _importantLore = false;
      _actionError = null;
    });
  }

  void _selectItem(_CouncilItem item, List<_CouncilItem> published) {
    setState(() {
      if (_selectedId == item.id) {
        _selectedId = null;
        _importantLore = false;
        _actionError = null;
      } else {
        _selectedId = item.id;
        final nextNum =
            item.assignedNumber ??
            Artifact.nextAvailableNumber(published.map((e) => e.assignedNumber));
        _importantLore = item.assignedNumber == 0;
        _numberCtrl.text = Artifact.formatFourDigitNumber(nextNum);
        _canon = item.isOfficialCanon;
        _actionError = null;
      }
    });
  }

  void _toggleImportantLore(List<_CouncilItem> published) {
    setState(() {
      _importantLore = !_importantLore;
      _actionError = null;
      if (_importantLore) {
        _numberCtrl.text = '0000';
        _canon = true;
      } else {
        _numberCtrl.text = Artifact.formatFourDigitNumber(
          Artifact.nextAvailableNumber(published.map((e) => e.assignedNumber)),
        );
      }
    });
  }

  void _openPreview(_CouncilItem item) {
    final nav = Navigator.of(context);
    final previewRev = _tab == 0 && item.hasPendingRevision;
    if (item.artifact != null) {
      nav.push(
        MaterialPageRoute(
          builder: (_) => ReaderScreen(
            artifact: previewRev
                ? item.artifact!.withPendingRevision()
                : item.artifact!,
            backLabel: '‹ Council',
            previewPendingRevision: previewRev,
          ),
        ),
      );
      return;
    }
    if (item.loreEntry != null) {
      nav.push(
        MaterialPageRoute(
          builder: (_) => LoreEntryDetailScreen(
            entry: previewRev
                ? item.loreEntry!.withPendingRevision()
                : item.loreEntry!,
            previewPendingRevision: previewRev,
          ),
        ),
      );
    }
  }

  Future<void> _runModerationAction(
    Future<void> Function() action, {
    required String successToast,
  }) async {
    setState(() {
      _actionError = null;
      _busy = true;
    });

    try {
      await action();
      if (!mounted) return;
      setState(() {
        _selectedId = null;
        _importantLore = false;
      });
      showCodexToast(context, successToast);
    } catch (e) {
      if (!mounted) return;
      setState(() => _actionError = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _approve(_CouncilItem item, List<_CouncilItem> published) async {
    final numInput = _numberCtrl.text.trim();
    if (!_importantLore && numInput == '0000') {
      setState(
        () => _actionError =
            '0000 is reserved for important lore logs. Enable "Reserve 0000 (Lore)" to use it.',
      );
      return;
    }
    if (!Artifact.isValidFourDigitNumber(
      numInput,
      allowReservedZero: _importantLore,
    )) {
      setState(
        () => _actionError = 'Enter a 4-digit catalog number (0001–9999).',
      );
      return;
    }

    final number = int.parse(numInput);
    if (number >= 1 &&
        published.any((e) => e.id != item.id && e.assignedNumber == number)) {
      setState(
        () => _actionError =
            '[${_division.formatNumberCode(number)}] is already published.',
      );
      return;
    }

    final formattedCode = _division.formatNumberCode(number);
    await _runModerationAction(() async {
      final fs = ref.read(firestoreServiceProvider);
      if (item.artifact != null) {
        final art = item.artifact!;
        String? rawUrl;
        final staged = item.stagedImageBase64;
        if (staged != null && staged.isNotEmpty) {
          rawUrl = await ref
              .read(githubImageServiceProvider)
              .commitRelicImage(
                artifactNumber: number,
                base64Image: staged,
              );
        }
        await fs.approveArtifact(
          artifact: art,
          artifactNumber: number,
          isOfficialCanon: _canon,
          committedRawUrl: rawUrl,
        );
      } else if (item.loreEntry != null) {
        await fs.approveLoreEntry(
          entry: item.loreEntry!,
          entryNumber: number,
          isOfficialCanon: _canon,
        );
      }
    }, successToast: item.hasPendingRevision
        ? 'Revision [$formattedCode] approved & published'
        : 'Approved [$formattedCode] and published');
  }

  Future<void> _retract(_CouncilItem item) => _runModerationAction(() {
    final fs = ref.read(firestoreServiceProvider);
    if (item.artifact != null) return fs.retractArtifact(item.id);
    return fs.retractLoreEntry(item.division, item.id);
  }, successToast: 'Retracted to pending queue');

  Future<void> _reject(_CouncilItem item, {bool fromPublished = false}) =>
      _runModerationAction(
        () {
          final fs = ref.read(firestoreServiceProvider);
          if (!fromPublished && item.hasPendingRevision) {
            return item.artifact != null
                ? fs.rejectArtifactRevision(item.id)
                : fs.rejectLoreRevision(item.division, item.id);
          }
          if (item.artifact != null) return fs.rejectArtifact(item.id);
          return fs.rejectLoreEntry(item.division, item.id);
        },
        successToast: (!fromPublished && item.hasPendingRevision)
            ? 'Revision rejected · published log kept'
            : (fromPublished
                  ? 'Retracted and rejected'
                  : 'Submission rejected'),
      );

  Future<void> _confirmDelete(_CouncilItem item) async {
    final p = context.codex;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        title: Text(
          'Delete published ${_division == ArchiveDivision.artifacts ? 'artifact' : 'entry'}?',
          style: CodexTypography.button(p.textPrimary),
        ),
        content: Text(
          'Permanently remove "${item.title}" from the Codex? This cannot be undone.',
          style: CodexTypography.body(p.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel', style: CodexTypography.chip(p.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Delete', style: CodexTypography.chip(p.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runModerationAction(() {
      final fs = ref.read(firestoreServiceProvider);
      if (item.artifact != null) return fs.deleteArtifact(item.id);
      return fs.deleteLoreEntry(item.division, item.id);
    }, successToast: 'Entry deleted permanently');
  }

  void _invalidateAllQueues() {
    ref.invalidate(pendingArtifactsProvider);
    ref.invalidate(approvedArtifactsProvider);
    for (final div in const [
      ArchiveDivision.realms,
      ArchiveDivision.groupsOfInterest,
      ArchiveDivision.entities,
    ]) {
      ref.invalidate(pendingLoreEntriesProvider(div));
      ref.invalidate(liveApprovedLoreEntriesProvider(div));
    }
  }

  int _divisionPendingCount(ArchiveDivision div) {
    if (div == ArchiveDivision.artifacts) {
      final asyncVal = ref.watch(pendingArtifactsProvider);
      return asyncVal.hasError ? 0 : (asyncVal.valueOrNull?.length ?? 0);
    }
    final asyncVal = ref.watch(pendingLoreEntriesProvider(div));
    return asyncVal.hasError ? 0 : (asyncVal.valueOrNull?.length ?? 0);
  }

  (
    AsyncValue<List<_CouncilItem>>,
    AsyncValue<List<_CouncilItem>>,
  ) _watchDivisionQueues() {
    if (_division == ArchiveDivision.artifacts) {
      final pend = ref.watch(pendingArtifactsProvider);
      final pub = ref.watch(approvedArtifactsProvider);
      return (
        pend.whenData((list) => list.map(_CouncilItem.fromArtifact).toList()),
        pub.whenData((list) => list.map(_CouncilItem.fromArtifact).toList()),
      );
    }
    final pend = ref.watch(pendingLoreEntriesProvider(_division));
    final pub = ref.watch(liveApprovedLoreEntriesProvider(_division));
    return (
      pend.whenData((list) => list.map(_CouncilItem.fromLore).toList()),
      pub.whenData((list) => list.map(_CouncilItem.fromLore).toList()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final (pendingAsync, publishedAsync) = _watchDivisionQueues();
    final pending = pendingAsync.hasError
        ? const <_CouncilItem>[]
        : (pendingAsync.valueOrNull ?? const <_CouncilItem>[]);
    final published = publishedAsync.hasError
        ? const <_CouncilItem>[]
        : (publishedAsync.valueOrNull ?? const <_CouncilItem>[]);
    final activeAsync = _tab == 0 ? pendingAsync : publishedAsync;
    final isArtifacts = _division == ArchiveDivision.artifacts;
    final numberFieldLabel = isArtifacts
        ? 'Official artifact number'
        : 'Official ${_division.label.toLowerCase()} number';

    return Scaffold(
      backgroundColor: p.background,
      body: CodexAmbientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CodexIconPillButton(
                          label: '‹ Sanctum',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "PUPPETEER'S COUNCIL",
                                style: CodexTypography.screenTitle(
                                  p.textPrimary,
                                ).copyWith(letterSpacing: 1.4),
                              ),
                              Text(
                                'Review & canonize Clairvoyance submissions',
                                style: CodexTypography.metadata(p.textMuted),
                              ),
                            ],
                          ),
                        ),
                        CodexIconPillButton(
                          label: '↻ Refresh',
                          onTap: _invalidateAllQueues,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final div in ArchiveDivision.values) ...[
                            Builder(
                              builder: (_) {
                                final count = _divisionPendingCount(div);
                                final suffix = count > 0 ? ' ($count)' : '';
                                return CodexChip(
                                  label: '${div.glyph} ${div.label}$suffix',
                                  selected: _division == div,
                                  dotColor: div.accentColor,
                                  onTap: () => _switchDivision(div),
                                );
                              },
                            ),
                            const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _CouncilTab(
                          label: 'Pending (${pending.length})',
                          active: _tab == 0,
                          onTap: () => _switchTab(0),
                        ),
                        const SizedBox(width: 8),
                        _CouncilTab(
                          label: 'Published (${published.length})',
                          active: _tab == 1,
                          onTap: () => _switchTab(1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: switch (activeAsync) {
                        AsyncError(:final error) => Center(
                          child: CodexSectionCard(
                            borderColor: p.danger.withValues(alpha: 0.6),
                            glowColor: p.danger,
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Unable to load Council queue: $error',
                                  textAlign: TextAlign.center,
                                  style: CodexTypography.body(p.danger),
                                ),
                                if (error.toString().contains(
                                  'permission-denied',
                                )) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Publish firebase/firestore.rules in Firebase Console → Firestore Database → Rules, and ensure users/${user?.uid ?? '<uid>'}.role is "ADMIN" or "MODERATOR".',
                                    textAlign: TextAlign.center,
                                    style: CodexTypography.metadata(
                                      p.textMuted,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                CodexIconPillButton(
                                  label: 'Retry',
                                  onTap: _invalidateAllQueues,
                                ),
                              ],
                            ),
                          ),
                        ),
                        AsyncLoading() when activeAsync.valueOrNull == null =>
                          const Center(child: CircularProgressIndicator()),
                        _ => Builder(
                          builder: (context) {
                            final items = _tab == 0 ? pending : published;
                            if (items.isEmpty) {
                              return Center(
                                child: Text(
                                  _tab == 0
                                      ? 'No pending ${isArtifacts ? 'submissions' : '${_division.label.toLowerCase()} dossiers'}.'
                                      : 'No published ${isArtifacts ? 'artifacts' : _division.pluralNoun.toLowerCase()}.',
                                  style: CodexTypography.body(p.textMuted),
                                ),
                              );
                            }
                            return ListView.separated(
                              padding: const EdgeInsets.only(bottom: 24),
                              itemCount: items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (ctx, i) {
                                final item = items[i];
                                final selected = _selectedId == item.id;
                                return InkWell(
                                  onTap: () => _openPreview(item),
                                  borderRadius: BorderRadius.circular(8),
                                  child: CodexSectionCard(
                                    padding: const EdgeInsets.all(13),
                                    glowColor: item.glowColor,
                                    borderColor: selected ? p.accent : p.border,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.title,
                                                    style:
                                                        CodexTypography.button(
                                                          p.textPrimary,
                                                        ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    _tab == 0
                                                        ? item.subtitlePending
                                                        : item.subtitlePublished,
                                                    style:
                                                        CodexTypography.metadata(
                                                          p.textMuted,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (_tab == 0)
                                              CodexIconPillButton(
                                                label: selected
                                                    ? 'Hide'
                                                    : 'Review',
                                                active: selected,
                                                onTap: () => _selectItem(
                                                  item,
                                                  published,
                                                ),
                                              )
                                            else
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    'Read ›',
                                                    style: CodexTypography.chip(
                                                      p.accent,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  CodexIconPillButton(
                                                    label: selected
                                                        ? 'Hide'
                                                        : 'Retract',
                                                    active: selected,
                                                    onTap: () => _selectItem(
                                                      item,
                                                      published,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                          ],
                                        ),
                                        if (selected && _tab == 0) ...[
                                          const SizedBox(height: 12),
                                          _ReviewPreviewSection(item: item),
                                          const SizedBox(height: 12),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  numberFieldLabel,
                                                  style: CodexTypography.chip(
                                                    p.textMuted,
                                                  ),
                                                ),
                                              ),
                                              CodexIconPillButton(
                                                label: _importantLore
                                                    ? 'Important Lore [0000] ✓'
                                                    : 'Reserve 0000 (Lore)',
                                                active: _importantLore,
                                                onTap: () {
                                                  if (!_busy) {
                                                    _toggleImportantLore(
                                                      published,
                                                    );
                                                  }
                                                },
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          TextField(
                                            controller: _numberCtrl,
                                            readOnly: _importantLore,
                                            keyboardType: TextInputType.number,
                                            maxLength: 4,
                                            style: CodexTypography.body(
                                              p.textPrimary,
                                            ),
                                            decoration: InputDecoration(
                                              counterText: '',
                                              prefixText:
                                                  _division.codePrefix != null
                                                      ? '${_division.codePrefix}-'
                                                      : null,
                                              prefixStyle: CodexTypography.body(
                                                p.accent,
                                              ),
                                              hintText: 'e.g. 0001',
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            _importantLore
                                                ? 'Reserved slot [${_division.formatNumberCode(0)}] for key lore entries.'
                                                : 'Auto-increments from ${_division.formatNumberCode(1)} · ${_division.formatNumberCode(0)} reserved for important lore.',
                                            style: CodexTypography.metadata(
                                              p.textMuted,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Canon',
                                                style: CodexTypography.body(
                                                  p.textPrimary,
                                                ),
                                              ),
                                              Switch.adaptive(
                                                value: _canon,
                                                activeThumbColor: p.accent,
                                                onChanged: (v) =>
                                                    setState(() => _canon = v),
                                              ),
                                            ],
                                          ),
                                          if (_actionError != null) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              _actionError!,
                                              style: CodexTypography.metadata(
                                                p.danger,
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: CodexButton(
                                                  label: 'Reject',
                                                  filled: false,
                                                  dangerOutline: true,
                                                  onTap: _busy
                                                      ? null
                                                      : () => _reject(item),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: CodexButton(
                                                  label: _busy
                                                      ? 'Committing...'
                                                      : 'Approve',
                                                  onTap: _busy
                                                      ? null
                                                      : () => _approve(
                                                            item,
                                                            published,
                                                          ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ] else if (selected && _tab == 1) ...[
                                          const SizedBox(height: 12),
                                          Text(
                                            'Retracting removes this log from the public Archive and shifts later numbered logs up to fill its slot.',
                                            style: CodexTypography.metadata(
                                              p.textMuted,
                                            ),
                                          ),
                                          if (_actionError != null) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              _actionError!,
                                              style: CodexTypography.metadata(
                                                p.danger,
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: CodexButton(
                                                  label: 'Reject',
                                                  filled: false,
                                                  dangerOutline: true,
                                                  onTap: _busy
                                                      ? null
                                                      : () => _reject(
                                                            item,
                                                            fromPublished: true,
                                                          ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: CodexButton(
                                                  label: _busy
                                                      ? 'Retracting...'
                                                      : 'Return to Pending',
                                                  filled: false,
                                                  onTap: _busy
                                                      ? null
                                                      : () => _retract(item),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (user?.role.isAdmin ?? false) ...[
                                            const SizedBox(height: 8),
                                            CodexButton(
                                              label: 'Delete permanently',
                                              filled: false,
                                              dangerOutline: true,
                                              onTap: _busy
                                                  ? null
                                                  : () => _confirmDelete(item),
                                            ),
                                          ],
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      },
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

class _CouncilItem {
  const _CouncilItem._({
    required this.id,
    required this.division,
    required this.title,
    required this.subtitlePending,
    required this.subtitlePublished,
    required this.glowColor,
    required this.assignedNumber,
    required this.isOfficialCanon,
    required this.hasPendingRevision,
    required this.summaryText,
    required this.bodyText,
    required this.memorandums,
    required this.stagedImageBase64,
    this.artifact,
    this.loreEntry,
  });

  factory _CouncilItem.fromArtifact(Artifact a) {
    final p = a.withPendingRevision();
    return _CouncilItem._(
      id: a.id,
      division: ArchiveDivision.artifacts,
      title: p.title,
      subtitlePending: a.hasPendingRevision
          ? 'Revision · [${a.numberCode}] · ${p.anomalyClass.label} · ${p.historicalOrigin}'
          : '${p.anomalyClass.label} · ${p.historicalOrigin}',
      subtitlePublished:
          '${a.anomalyClass.label} · ${a.historicalOrigin} · [${a.numberCode}]',
      glowColor: p.anomalyClass.color,
      assignedNumber: a.artifactNumber,
      isOfficialCanon: a.isOfficialCanon,
      hasPendingRevision: a.hasPendingRevision,
      summaryText: p.description.trim(),
      bodyText: CodexMarkup.stripTags(p.chapterContent),
      memorandums: p.memorandums,
      stagedImageBase64: p.stagedImageBase64,
      artifact: a,
    );
  }

  factory _CouncilItem.fromLore(LoreEntry e) {
    final p = e.withPendingRevision();
    return _CouncilItem._(
      id: e.id,
      division: e.division,
      title: p.title,
      subtitlePending: e.hasPendingRevision
          ? 'Revision · [${e.entryCode}] · ${p.classification} · ${p.originOrDomain}'
          : '${p.classification} · ${p.originOrDomain}',
      subtitlePublished:
          '${e.classification} · ${e.originOrDomain} · [${e.entryCode}]',
      glowColor: p.classificationColor,
      assignedNumber: e.resolvedNumber,
      isOfficialCanon: e.isOfficialCanon,
      hasPendingRevision: e.hasPendingRevision,
      summaryText: p.summary.trim(),
      bodyText: CodexMarkup.stripTags(p.dossierContent),
      memorandums: p.memorandums,
      stagedImageBase64: null,
      loreEntry: e,
    );
  }

  final String id;
  final ArchiveDivision division;
  final String title;
  final String subtitlePending;
  final String subtitlePublished;
  final Color glowColor;
  final int? assignedNumber;
  final bool isOfficialCanon;
  final bool hasPendingRevision;
  final String summaryText;
  final String bodyText;
  final List<String> memorandums;
  final String? stagedImageBase64;
  final Artifact? artifact;
  final LoreEntry? loreEntry;
}

class _ReviewPreviewSection extends StatelessWidget {
  const _ReviewPreviewSection({required this.item});

  final _CouncilItem item;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    final hasImageSlot = item.division == ArchiveDivision.artifacts;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.hasPendingRevision && item.assignedNumber != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: p.pillSurface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: p.accent),
                  ),
                  child: Text(
                    'Revision pending for [${item.division.formatNumberCode(item.assignedNumber!)}]',
                    style: CodexTypography.badge(p.accent),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (item.summaryText.isNotEmpty) ...[
                Text(
                  item.division == ArchiveDivision.artifacts
                      ? 'Description'
                      : 'Summary',
                  style: CodexTypography.chip(p.textMuted),
                ),
                const SizedBox(height: 4),
                Text(
                  item.summaryText,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: CodexTypography.body(p.textMuted),
                ),
                const SizedBox(height: 8),
              ],
              Text('Text', style: CodexTypography.chip(p.textMuted)),
              const SizedBox(height: 4),
              Text(
                item.bodyText,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: CodexTypography.body(p.textPrimary),
              ),
              if (item.memorandums.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Memorandums (${item.memorandums.length})',
                  style: CodexTypography.chip(p.accent),
                ),
                const SizedBox(height: 4),
                Text(
                  item.memorandums.last,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: CodexTypography.metadata(p.textMuted),
                ),
              ],
            ],
          ),
        ),
        if (hasImageSlot) ...[
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Staged image', style: CodexTypography.chip(p.textMuted)),
                const SizedBox(height: 4),
                if (item.stagedImageBase64 != null &&
                    item.stagedImageBase64!.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.memory(
                      base64Decode(item.stagedImageBase64!),
                      height: 76,
                      width: 100,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  const CorruptedVisionFallback(height: 76),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CouncilTab extends StatelessWidget {
  const _CouncilTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? p.pillSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.accent : p.border),
        ),
        child: Text(
          label,
          style: CodexTypography.dossierLabel(
            active ? p.accent : p.textMuted,
            active: active,
          ),
        ),
      ),
    );
  }
}
