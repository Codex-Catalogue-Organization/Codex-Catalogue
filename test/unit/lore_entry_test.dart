import 'package:codex_catalouge/features/archive/data/lore_seed_data.dart';
import 'package:codex_catalouge/models/app_user.dart';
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

    test(
      'formats 4-digit division codes from 0001, reserves 0000, and re-indexes on retraction',
      () {
        LoreEntry buildEntry(
          ArchiveDivision division,
          String id,
          int num,
        ) => LoreEntry(
          id: id,
          division: division,
          entryNumber: num,
          entryCode: division.formatNumberCode(num),
          title: 'Dossier $id',
          classification: 'Fractured',
          originOrDomain: 'Outer Veil',
          summary: 'Summary',
          dossierContent: 'Body',
          status: ArtifactStatus.approved,
          updatedAt: DateTime(2026),
        );

        expect(ArchiveDivision.realms.formatNumberCode(0), 'RLM-0000');
        expect(ArchiveDivision.realms.formatNumberCode(1), 'RLM-0001');
        expect(ArchiveDivision.groupsOfInterest.formatNumberCode(2), 'GOI-0002');
        expect(ArchiveDivision.entities.formatNumberCode(12), 'ENT-0012');

        for (final division in const [
          ArchiveDivision.realms,
          ArchiveDivision.groupsOfInterest,
          ArchiveDivision.entities,
        ]) {
          expect(LoreEntry.nextIncrementalNumber(const []), 1);
          expect(
            LoreEntry.nextIncrementalNumber([buildEntry(division, 'lore', 0)]),
            1,
          );
          expect(
            LoreEntry.nextIncrementalNumber([
              buildEntry(division, 'lore', 0),
              buildEntry(division, 'e1', 1),
              buildEntry(division, 'e2', 2),
            ]),
            3,
          );

          final reindex = LoreEntry.computeApprovedReindex([
            buildEntry(division, 'lore', 0),
            buildEntry(division, 'e1', 1),
            buildEntry(division, 'e3', 3),
          ]);
          expect(reindex, {'e3': 2});
          expect(reindex.containsKey('lore'), isFalse);
        }
      },
    );

    test(
      'LoreEntry serializes memorandums and overlays pendingRevision cleanly',
      () {
        final base = LoreEntry(
          id: 'rlm_live',
          division: ArchiveDivision.realms,
          entryNumber: 1,
          entryCode: 'RLM-0001',
          title: 'Ash Meridian',
          classification: 'Stable',
          originOrDomain: 'Outer Rim',
          summary: 'Original summary.',
          dossierContent: 'Original dossier.',
          memorandums: const ['Surveyor report #1'],
          status: ArtifactStatus.approved,
          updatedAt: DateTime(2026),
        );
        final staged = base.copyWith(
          hasPendingRevision: true,
          pendingRevision: base
              .copyWith(
                summary: 'Expanded perimeter recorded.',
                memorandums: const [
                  'Surveyor report #1',
                  'The Sages expanded safe corridor boundaries.',
                ],
              )
              .toRevisionPayload(),
        );

        final decoded = LoreEntry.fromMap(
          'rlm_live',
          ArchiveDivision.realms,
          staged.toMap(),
        );
        expect(decoded.summary, 'Original summary.');
        expect(decoded.hasPendingRevision, isTrue);

        final merged = decoded.withPendingRevision();
        expect(merged.entryCode, 'RLM-0001');
        expect(merged.summary, 'Expanded perimeter recorded.');
        expect(merged.memorandums, hasLength(2));
      },
    );
  });

  group('AppUser dynamic level and rankTitle', () {
    test('progresses reader level and title dynamically with truthPoints', () {
      AppUser userAt(int tp, {UserRole role = UserRole.reader}) => AppUser(
        uid: 'u1',
        displayName: 'Seeker',
        email: 's@codex.org',
        role: role,
        truthPoints: tp,
        createdAt: DateTime(2026),
      );

      expect(userAt(0).hierarchyLevel, 1);
      expect(userAt(0).rankTitle, 'The Seeker');

      expect(userAt(25).hierarchyLevel, 2);
      expect(userAt(25).rankTitle, 'The Initiate');

      expect(userAt(100).hierarchyLevel, 3);
      expect(userAt(100).rankTitle, 'The Chronicler');

      expect(userAt(250).hierarchyLevel, 4);
      expect(userAt(250).rankTitle, 'The Archivist');

      expect(userAt(500).hierarchyLevel, 5);
      expect(userAt(500).rankTitle, 'The Ascendant Seeker');
    });

    test('overrides stale sign-up inUniverseRole when role or level advances', () {
      final promotedAdmin = AppUser.fromMap('u_admin', {
        'displayName': 'ThirdTempest',
        'email': 'admin@codex.org',
        'role': 'ADMIN',
        'inUniverseRole': 'The Seeker',
        'truthPoints': 0,
      });

      expect(promotedAdmin.hierarchyLevel, 5);
      expect(promotedAdmin.rankTitle, 'The Overseer');
      expect(promotedAdmin.inUniverseRole, 'The Overseer');

      final modLv5 = AppUser.fromMap('u_mod', {
        'displayName': 'Mod_5',
        'email': 'mod@codex.org',
        'role': 'MODERATOR',
        'inUniverseRole': 'The Inquisitor',
        'truthPoints': 520,
      });
      expect(modLv5.hierarchyLevel, 5);
      expect(modLv5.rankTitle, 'The High Inquisitor');
    });
  });
}
