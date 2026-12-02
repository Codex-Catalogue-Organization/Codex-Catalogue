import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/artifact.dart';
import '../models/lore_config.dart';
import '../models/lore_entry.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _artifacts =>
      _db.collection('artifacts');

  Stream<LoreConfig> watchLoreConfig() => _db
      .collection('lore_config')
      .doc('catalogue_settings')
      .snapshots()
      .map((snap) => LoreConfig.fromMap(snap.data()));

  Stream<List<Artifact>> watchApprovedArtifacts() => _artifacts
      .where('status', isEqualTo: ArtifactStatus.approved.firestoreValue)
      .snapshots()
      .map((snap) {
        final list =
            snap.docs.map((d) => Artifact.fromMap(d.id, d.data())).toList()
              ..sort(
                (a, b) =>
                    (a.artifactNumber ?? 9999).compareTo(b.artifactNumber ?? 9999),
              );
        return list;
      });

  Stream<List<Artifact>> watchAuthorSubmissions(String authorId) => _artifacts
      .where('authorId', isEqualTo: authorId)
      .snapshots()
      .map((snap) {
        final list =
            snap.docs.map((d) => Artifact.fromMap(d.id, d.data())).toList()
              ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        return list;
      });

  Stream<List<Artifact>> watchPendingArtifacts() => _watchMergedPending(
    colRef: _artifacts,
    fromMap: Artifact.fromMap,
    updatedAtOf: (a) => a.updatedAt,
  );

  Stream<List<T>> _watchMergedPending<T>({
    required CollectionReference<Map<String, dynamic>> colRef,
    required T Function(String id, Map<String, dynamic> data) fromMap,
    required DateTime Function(T item) updatedAtOf,
  }) {
    late StreamController<List<T>> controller;
    final byId = <String, T>{};
    var statusDocs = <String>{};
    var revisionDocs = <String>{};
    var hasStatus = false;

    void emit() {
      if (!hasStatus || controller.isClosed) return;
      final merged = byId.values.toList()
        ..sort((a, b) => updatedAtOf(b).compareTo(updatedAtOf(a)));
      controller.add(merged);
    }

    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subStatus;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subRev;

    controller = StreamController<List<T>>(
      onListen: () {
        subStatus = colRef
            .where('status', isEqualTo: ArtifactStatus.pending.firestoreValue)
            .snapshots()
            .listen(
          (snap) {
            hasStatus = true;
            final nextIds = snap.docs.map((d) => d.id).toSet();
            for (final removed in statusDocs.difference(nextIds)) {
              if (!revisionDocs.contains(removed)) byId.remove(removed);
            }
            statusDocs = nextIds;
            for (final d in snap.docs) {
              byId[d.id] = fromMap(d.id, d.data());
            }
            emit();
          },
          onError: controller.addError,
        );

        subRev = colRef
            .where('hasPendingRevision', isEqualTo: true)
            .snapshots()
            .listen(
          (snap) {
            final nextIds = snap.docs.map((d) => d.id).toSet();
            for (final removed in revisionDocs.difference(nextIds)) {
              if (!statusDocs.contains(removed)) byId.remove(removed);
            }
            revisionDocs = nextIds;
            for (final d in snap.docs) {
              byId[d.id] = fromMap(d.id, d.data());
            }
            emit();
          },
          onError: controller.addError,
        );
      },
      onCancel: () async {
        await subStatus?.cancel();
        await subRev?.cancel();
      },
    );

    return controller.stream;
  }

  Stream<Artifact?> watchArtifactById(String id) => _artifacts
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists && doc.data() != null ? Artifact.fromMap(doc.id, doc.data()!) : null);

  Stream<List<LoreEntry>> watchApprovedLoreEntries(ArchiveDivision division) {
    final collection = division.firestoreCollection;
    if (collection == null) return Stream.value(const []);
    return _db
        .collection(collection)
        .where('status', isEqualTo: ArtifactStatus.approved.firestoreValue)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => LoreEntry.fromMap(d.id, division, d.data()))
              .toList()
            ..sort((a, b) {
              final byNum = (a.resolvedNumber ?? 9999).compareTo(
                b.resolvedNumber ?? 9999,
              );
              return byNum != 0 ? byNum : a.entryCode.compareTo(b.entryCode);
            });
          return list;
        });
  }

  Stream<List<LoreEntry>> watchPendingLoreEntries(ArchiveDivision division) {
    final collection = division.firestoreCollection;
    if (collection == null) return Stream.value(const []);
    return _watchMergedPending(
      colRef: _db.collection(collection),
      fromMap: (id, data) => LoreEntry.fromMap(id, division, data),
      updatedAtOf: (e) => e.updatedAt,
    );
  }

  Stream<List<LoreEntry>> watchAuthorLoreSubmissions(
    ArchiveDivision division,
    String authorId,
  ) {
    final collection = division.firestoreCollection;
    if (collection == null) return Stream.value(const []);
    return _db
        .collection(collection)
        .where('authorId', isEqualTo: authorId)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => LoreEntry.fromMap(d.id, division, d.data()))
              .toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return list;
        });
  }

  Future<String> saveLoreSubmission(LoreEntry entry) async {
    final collection = entry.division.firestoreCollection;
    if (collection == null) {
      throw ArgumentError('Artifacts must be saved via saveSubmission.');
    }
    final colRef = _db.collection(collection);
    final docRef = entry.id.isEmpty ? colRef.doc() : colRef.doc(entry.id);
    final updated = entry.copyWith(id: docRef.id, updatedAt: DateTime.now());
    await docRef.set(updated.toMap(), SetOptions(merge: true));
    return docRef.id;
  }

  Stream<LoreEntry?> watchLoreEntryById(ArchiveDivision division, String id) {
    final collection = division.firestoreCollection;
    if (collection == null) return Stream.value(null);
    return _db
        .collection(collection)
        .doc(id)
        .snapshots()
        .map(
          (doc) => doc.exists && doc.data() != null
              ? LoreEntry.fromMap(doc.id, division, doc.data()!)
              : null,
        );
  }

  Stream<int> watchUserVote(String artifactId, String userId) => _artifacts
      .doc(artifactId)
      .collection('votes')
      .doc(userId)
      .snapshots()
      .map((snap) => (snap.data()?['value'] as num?)?.toInt() ?? 0);

  Future<String> saveSubmission(Artifact artifact) async {
    final docRef =
        artifact.id.isEmpty ? _artifacts.doc() : _artifacts.doc(artifact.id);
    final updated = artifact.copyWith(id: docRef.id, updatedAt: DateTime.now());
    await docRef.set(updated.toMap(), SetOptions(merge: true));
    return docRef.id;
  }

  Future<void> castVote({
    required String artifactId,
    required String userId,
    required int voteValue, // 1 for upvote, -1 for downvote
  }) async {
    final artRef = _artifacts.doc(artifactId);
    final voteRef = artRef.collection('votes').doc(userId);

    await _db.runTransaction((tx) async {
      final artSnap = await tx.get(artRef);
      if (!artSnap.exists || artSnap.data() == null) return;
      final voteSnap = await tx.get(voteRef);

      final current = Artifact.fromMap(artSnap.id, artSnap.data()!);
      final prevVote = (voteSnap.data()?['value'] as num?)?.toInt() ?? 0;
      final nextVote = prevVote == voteValue ? 0 : voteValue;

      var upvotes = current.upvotes;
      var downvotes = current.downvotes;

      if (prevVote == 1) upvotes = (upvotes - 1).clamp(0, 1 << 30);
      if (prevVote == -1) downvotes = (downvotes - 1).clamp(0, 1 << 30);
      if (nextVote == 1) upvotes += 1;
      if (nextVote == -1) downvotes += 1;

      final netRating = upvotes - downvotes;
      final visibility =
          netRating <= current.downvoteThreshold
              ? ArtifactVisibility.flagged
              : ArtifactVisibility.public;

      tx.set(voteRef, {'value': nextVote, 'updatedAt': FieldValue.serverTimestamp()});
      tx.update(artRef, {
        'upvotes': upvotes,
        'downvotes': downvotes,
        'rating': netRating,
        'visibility': visibility.firestoreValue,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> submitPublishedArtifactRevision(Artifact revised) async {
    await _artifacts.doc(revised.id).update({
      'hasPendingRevision': true,
      'pendingRevision': revised.toRevisionPayload(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> submitPublishedLoreRevision(LoreEntry revised) async {
    final collection = revised.division.firestoreCollection;
    if (collection == null) {
      throw ArgumentError('Use submitPublishedArtifactRevision for Artifacts.');
    }
    await _db.collection(collection).doc(revised.id).update({
      'hasPendingRevision': true,
      'pendingRevision': revised.toRevisionPayload(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> rejectArtifactRevision(String artifactId) async {
    await _artifacts.doc(artifactId).update({
      'hasPendingRevision': false,
      'pendingRevision': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> rejectLoreRevision(ArchiveDivision division, String entryId) async {
    await _db.collection(division.firestoreCollection!).doc(entryId).update({
      'hasPendingRevision': false,
      'pendingRevision': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> approveArtifact({
    required Artifact artifact,
    required int artifactNumber,
    required bool isOfficialCanon,
    String? committedRawUrl,
  }) async {
    final base = artifact.withPendingRevision();
    final urls =
        committedRawUrl != null && committedRawUrl.isNotEmpty
            ? [committedRawUrl]
            : base.imageUrls;
    final approved = base.copyWith(
      artifactNumber: artifactNumber,
      isOfficialCanon: isOfficialCanon,
      imageUrls: urls,
      clearStagedImage: true,
      hasPendingRevision: false,
      clearPendingRevision: true,
      status: ArtifactStatus.approved,
      visibility: ArtifactVisibility.public,
      updatedAt: DateTime.now(),
    );
    await _artifacts.doc(artifact.id).set({
      ...approved.toMap(),
      'pendingRevision': FieldValue.delete(),
    }, SetOptions(merge: true));
  }

  Future<void> approveLoreEntry({
    required LoreEntry entry,
    required int entryNumber,
    required bool isOfficialCanon,
  }) async {
    final collection = entry.division.firestoreCollection;
    if (collection == null) {
      throw ArgumentError('Use approveArtifact for Artifacts division.');
    }
    final base = entry.withPendingRevision();
    final approved = base.copyWith(
      entryNumber: entryNumber,
      entryCode: entry.division.formatNumberCode(entryNumber),
      isOfficialCanon: isOfficialCanon,
      hasPendingRevision: false,
      clearPendingRevision: true,
      status: ArtifactStatus.approved,
      updatedAt: DateTime.now(),
    );
    await _db.collection(collection).doc(entry.id).set({
      ...approved.toMap(),
      'pendingRevision': FieldValue.delete(),
    }, SetOptions(merge: true));
  }

  Future<void> retractLoreEntry(ArchiveDivision division, String entryId) =>
      _unpublishDocAndReindex(
        collection: division.firestoreCollection!,
        docId: entryId,
        division: division,
        nextStatus: ArtifactStatus.pending,
      );

  Future<void> rejectLoreEntry(ArchiveDivision division, String entryId) =>
      _unpublishDocAndReindex(
        collection: division.firestoreCollection!,
        docId: entryId,
        division: division,
        nextStatus: ArtifactStatus.rejected,
      );

  Future<void> deleteLoreEntry(ArchiveDivision division, String entryId) =>
      _unpublishDocAndReindex(
        collection: division.firestoreCollection!,
        docId: entryId,
        division: division,
        deleteDoc: true,
      );

  Future<void> retractArtifact(String artifactId) => _unpublishDocAndReindex(
    collection: 'artifacts',
    docId: artifactId,
    nextStatus: ArtifactStatus.pending,
  );

  Future<void> rejectArtifact(String artifactId) => _unpublishDocAndReindex(
    collection: 'artifacts',
    docId: artifactId,
    nextStatus: ArtifactStatus.rejected,
  );

  Future<void> deleteArtifact(String artifactId) => _unpublishDocAndReindex(
    collection: 'artifacts',
    docId: artifactId,
    deleteDoc: true,
  );

  Future<void> _unpublishDocAndReindex({
    required String collection,
    required String docId,
    ArchiveDivision? division,
    ArtifactStatus? nextStatus,
    bool deleteDoc = false,
  }) async {
    final isLoreDivision = division != null && division != ArchiveDivision.artifacts;
    final numberField = isLoreDivision ? 'entryNumber' : 'artifactNumber';
    final colRef = _db.collection(collection);
    final docRef = colRef.doc(docId);

    final targetSnap = await docRef.get();
    final targetData = targetSnap.data();
    final targetStatus = ArtifactStatus.fromString(
      targetData?['status'] as String?,
    );
    final targetNumber = isLoreDivision && targetData != null
        ? LoreEntry.fromMap(docId, division, targetData).resolvedNumber
        : (targetData?['artifactNumber'] as num?)?.toInt();
    final wasApprovedNumbered =
        targetSnap.exists &&
        targetStatus == ArtifactStatus.approved &&
        (targetNumber ?? 0) >= 1;

    final batch = _db.batch();
    if (deleteDoc) {
      batch.delete(docRef);
    } else {
      batch.update(docRef, {
        'status': nextStatus!.firestoreValue,
        'isOfficialCanon': false,
        'hasPendingRevision': false,
        'pendingRevision': FieldValue.delete(),
        numberField: FieldValue.delete(),
        if (isLoreDivision) 'entryCode': nextStatus.firestoreValue,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    if (wasApprovedNumbered) {
      final approvedSnap = await colRef
          .where('status', isEqualTo: ArtifactStatus.approved.firestoreValue)
          .get();
      final otherDocs = approvedSnap.docs.where((d) => d.id != docId);
      final reindexUpdates = isLoreDivision
          ? LoreEntry.computeApprovedReindex(
              otherDocs.map((d) => LoreEntry.fromMap(d.id, division, d.data())),
            )
          : Artifact.computeApprovedReindex(
              otherDocs.map((d) => Artifact.fromMap(d.id, d.data())),
            );
      reindexUpdates.forEach((id, nextNumber) {
        batch.update(colRef.doc(id), {
          numberField: nextNumber,
          if (isLoreDivision) 'entryCode': division.formatNumberCode(nextNumber),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    }

    await batch.commit();
  }

  Future<void> toggleUserBookmark({
    required String userId,
    required String artifactId,
    required bool bookmark,
  }) async {
    await _db.collection('users').doc(userId).update({
      'bookmarkedArtifactIds':
          bookmark
              ? FieldValue.arrayUnion([artifactId])
              : FieldValue.arrayRemove([artifactId]),
    });
  }

  Future<void> incrementTruthPoints(String userId, {int points = 5}) async {
    await _db.collection('users').doc(userId).update({
      'truthPoints': FieldValue.increment(points),
    });
  }

  Future<void> updateUserDisplayName({
    required String userId,
    required String displayName,
  }) async {
    await _db.collection('users').doc(userId).update({
      'displayName': displayName.trim(),
    });
  }
}
