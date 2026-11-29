import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/markup/codex_markup.dart';
import '../../models/artifact.dart';
import '../../models/lore_entry.dart';
import '../../providers/codex_providers.dart';
import '../../widgets/codex_components.dart';
import '../reader/reader_screen.dart';
import 'data/lore_seed_data.dart';
import 'lore_entry_detail_screen.dart';

Future<void> navigateToCodexLog(
  BuildContext context,
  WidgetRef ref,
  CodexLogLink link,
) async {
  final user = ref.read(currentUserProvider).valueOrNull;
  final firebaseReady = ref.read(firebaseReadyProvider);

  if (link.division == ArchiveDivision.artifacts) {
    final cached = ref.read(approvedArtifactsProvider).valueOrNull ?? const [];
    Artifact? target = cached.cast<Artifact?>().firstWhere(
      (a) => a?.id == link.entryId,
      orElse: () => null,
    );

    if (target == null && firebaseReady) {
      try {
        target = await ref
            .read(firestoreServiceProvider)
            .watchArtifactById(link.entryId)
            .first
            .timeout(const Duration(seconds: 4));
      } catch (_) {}
    }

    if (!context.mounted) return;
    if (target == null) {
      showCodexToast(context, 'Referenced artifact log is sealed or unavailable.');
      return;
    }

    if (user != null && firebaseReady) {
      ref
          .read(firestoreServiceProvider)
          .incrementTruthPoints(user.uid, points: 2);
    }
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => ReaderScreen(artifact: target!)),
    );
    return;
  }

  final cachedLore =
      ref.read(loreDivisionEntriesProvider(link.division)).valueOrNull ??
      seedEntriesForDivision(link.division);
  LoreEntry? loreTarget = cachedLore.cast<LoreEntry?>().firstWhere(
    (e) => e?.id == link.entryId,
    orElse: () => null,
  );

  if (loreTarget == null && firebaseReady) {
    try {
      loreTarget = await ref
          .read(firestoreServiceProvider)
          .watchLoreEntryById(link.division, link.entryId)
          .first
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  if (!context.mounted) return;
  if (loreTarget == null) {
    showCodexToast(
      context,
      'Referenced ${link.division.label.toLowerCase()} log is sealed or unavailable.',
    );
    return;
  }

  if (user != null && firebaseReady) {
    ref
        .read(firestoreServiceProvider)
        .incrementTruthPoints(user.uid, points: 2);
  }
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute(
      builder: (_) => LoreEntryDetailScreen(entry: loreTarget!),
    ),
  );
}
