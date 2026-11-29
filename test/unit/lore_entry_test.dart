import 'package:codex_catalouge/features/archive/data/lore_seed_data.dart';
import 'package:codex_catalouge/models/artifact.dart';
import 'package:codex_catalouge/models/lore_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ArchiveDivision & LoreEntry', () {
    test('maps each division to expected label, glyph, and collection', () {
      expect(ArchiveDivision.artifacts.label, 'Artifacts');
      expect(ArchiveDivision.artifacts.firestoreCollection, isNull);
      expect(ArchiveDivision.realms.label, 'Realm');
      expect(ArchiveDivision.realms.firestoreCollection, 'realms');
      expect(ArchiveDivision.groupsOfInterest.label, 'Group of Interest');
      expect(
        ArchiveDivision.groupsOfInterest.firestoreCollection,
        'groups_of_interest',
      );
      expect(ArchiveDivision.entities.label, 'Entities');
      expect(ArchiveDivision.entities.firestoreCollection, 'entities');
    });

    test('serializes and deserializes LoreEntry via toMap / fromMap', () {
      final original = LoreEntry(
        id: 'rlm_099',
        division: ArchiveDivision.realms,
        entryCode: 'RLM-099',
        title: 'The Clockwork Vault',
        classification: 'Fractured',
        originOrDomain: 'Sub-Veil IV',
        summary: 'A gear-driven subterranean sanctuary.',
        dossierContent: 'Full log text here.',
        attributes: const {
          'Planar Stability': 'Moderate',
          'Governing Force': 'Pendulum Inertia',
        },
        status: ArtifactStatus.approved,
        isOfficialCanon: true,
        updatedAt: DateTime(2026, 4, 1),
      );

      final map = original.toMap();
      final decoded = LoreEntry.fromMap(
        'rlm_099',
        ArchiveDivision.realms,
        map,
      );

      expect(decoded.id, 'rlm_099');
      expect(decoded.division, ArchiveDivision.realms);
      expect(decoded.entryCode, 'RLM-099');
      expect(decoded.title, 'The Clockwork Vault');
      expect(decoded.classification, 'Fractured');
      expect(decoded.originOrDomain, 'Sub-Veil IV');
      expect(decoded.summary, 'A gear-driven subterranean sanctuary.');
      expect(decoded.dossierContent, 'Full log text here.');
      expect(decoded.attributes['Planar Stability'], 'Moderate');
      expect(decoded.status, ArtifactStatus.approved);
      expect(decoded.isOfficialCanon, isTrue);
      expect(decoded.isSeedEntry, isFalse);
    });

    test('seed lore collections have unique ids, codes, and non-empty fields', () {
      for (final division in const [
        ArchiveDivision.realms,
        ArchiveDivision.groupsOfInterest,
        ArchiveDivision.entities,
      ]) {
        final entries = seedEntriesForDivision(division);
        expect(entries, isNotEmpty);
        expect(entries.map((e) => e.id).toSet().length, entries.length);
        expect(entries.map((e) => e.entryCode).toSet().length, entries.length);
        for (final entry in entries) {
          expect(entry.division, division);
          expect(entry.isSeedEntry, isTrue);
          expect(entry.summary.trim(), isNotEmpty);
          expect(entry.dossierContent.trim(), isNotEmpty);
          expect(entry.attributes, isNotEmpty);
        }
      }
    });
  });
}
