// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:codex_catalouge/features/archive/codex_link_navigator.dart';
import 'package:codex_catalouge/models/app_user.dart';
import 'package:codex_catalouge/models/artifact.dart';
import 'package:codex_catalouge/services/firestore_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryFirestore implements FirebaseFirestore {
  final Map<String, Map<String, dynamic>> docs = {};

  void seedDoc(String path, Map<String, dynamic> data) {
    docs[path] = Map<String, dynamic>.from(data);
  }

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _InMemoryCollectionRef(this, collectionPath);

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    final tx = _InMemoryTransaction(this);
    final result = await transactionHandler(tx);
    tx.commit();
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryCollectionRef
    implements CollectionReference<Map<String, dynamic>> {
  _InMemoryCollectionRef(this.db, this.path);

  final _InMemoryFirestore db;
  @override
  final String path;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? docPath]) {
    final id = docPath ?? 'auto_${db.docs.length + 1}';
    return _InMemoryDocRef(db, '$path/$id', id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryDocRef implements DocumentReference<Map<String, dynamic>> {
  _InMemoryDocRef(this.db, this.path, this.id);

  final _InMemoryFirestore db;
  @override
  final String path;
  @override
  final String id;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _InMemoryCollectionRef(db, '$path/$collectionPath');

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([GetOptions? options]) async {
    final raw = db.docs[path];
    return _InMemoryDocSnap(
      id,
      raw == null ? null : Map<String, dynamic>.from(raw),
    );
  }

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    if (options?.merge == true && db.docs.containsKey(path)) {
      db.docs[path] = {...db.docs[path]!, ...data};
    } else {
      db.docs[path] = Map<String, dynamic>.from(data);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryDocSnap implements DocumentSnapshot<Map<String, dynamic>> {
  _InMemoryDocSnap(this.id, this._data);

  @override
  final String id;
  final Map<String, dynamic>? _data;

  @override
  bool get exists => _data != null;

  @override
  Map<String, dynamic>? data() =>
      _data == null ? null : Map<String, dynamic>.from(_data);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryTransaction implements Transaction {
  _InMemoryTransaction(this.db);

  final _InMemoryFirestore db;
  final List<void Function()> _pendingWrites = [];

  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> documentReference,
  ) async {
    if (_pendingWrites.isNotEmpty) {
      throw StateError('Reads must happen before writes in a transaction.');
    }
    final raw = db.docs[documentReference.path];
    return _InMemoryDocSnap(
          documentReference.id,
          raw == null ? null : Map<String, dynamic>.from(raw),
        )
        as DocumentSnapshot<T>;
  }

  @override
  Transaction set<T>(
    DocumentReference<T> documentReference,
    T data, [
    SetOptions? options,
  ]) {
    final map = Map<String, dynamic>.from(data as Map);
    _pendingWrites.add(() {
      if (options?.merge == true && db.docs.containsKey(documentReference.path)) {
        db.docs[documentReference.path] = {
          ...db.docs[documentReference.path]!,
          ...map,
        };
      } else {
        db.docs[documentReference.path] = map;
      }
    });
    return this;
  }

  @override
  Transaction update(
    DocumentReference<Object?> documentReference,
    Map<String, dynamic> data,
  ) {
    final map = Map<String, dynamic>.from(data);
    _pendingWrites.add(() {
      final existing = db.docs[documentReference.path];
      if (existing == null) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'not-found',
          message: 'Document ${documentReference.path} does not exist.',
        );
      }
      db.docs[documentReference.path] = {...existing, ...map};
    });
    return this;
  }

  void commit() {
    for (final write in _pendingWrites) {
      write();
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('FirestoreService Truth Points acquisition', () {
    test('accumulates open, complete, and create TP and ignores duplicate claims', () async {
      final db = _InMemoryFirestore();
      db.seedDoc('users/u1', {
        'displayName': 'Seeker',
        'email': 'u1@codex.org',
        'role': 'READER',
        'truthPoints': 0,
      });
      final fs = FirestoreService(firestore: db);

      final openAward = await fs.awardTruthPointsOnce(
        userId: 'u1',
        claimKey: CodexTruthPoints.artifactOpenClaim('art_1'),
        points: CodexTruthPoints.storyOpen,
      );
      final dupOpen = await fs.awardTruthPointsOnce(
        userId: 'u1',
        claimKey: CodexTruthPoints.artifactOpenClaim('art_1'),
        points: CodexTruthPoints.storyOpen,
      );
      final completeAward = await fs.awardTruthPointsOnce(
        userId: 'u1',
        claimKey: CodexTruthPoints.artifactCompleteClaim('art_1'),
        points: CodexTruthPoints.storyComplete,
      );
      final createAward = await fs.awardTruthPointsOnce(
        userId: 'u1',
        claimKey: CodexTruthPoints.createLogClaim('artifacts', 'art_2'),
        points: CodexTruthPoints.logCreate,
      );

      expect(openAward, CodexTruthPoints.storyOpen);
      expect(dupOpen, 0);
      expect(completeAward, CodexTruthPoints.storyComplete);
      expect(createAward, CodexTruthPoints.logCreate);
      expect(db.docs['users/u1']?['truthPoints'], 11);
      expect(db.docs['users/u1/tp_claims/open_art_art_1']?['points'], 2);
      expect(db.docs['users/u1/tp_claims/complete_art_art_1']?['points'], 4);
      expect(
        db.docs['users/u1/tp_claims/create_artifacts_art_2']?['points'],
        5,
      );
    });

    test('heals missing user doc and missing truthPoints field when awarding TP', () async {
      final db = _InMemoryFirestore();
      // Legacy user doc with missing truthPoints field
      db.seedDoc('users/u_legacy', {
        'displayName': 'Legacy',
        'email': 'legacy@codex.org',
        'role': 'READER',
      });
      final fs = FirestoreService(firestore: db);

      final legacyAward = await fs.awardTruthPointsOnce(
        userId: 'u_legacy',
        claimKey: CodexTruthPoints.artifactOpenClaim('art_1'),
        points: CodexTruthPoints.storyOpen,
      );
      expect(legacyAward, CodexTruthPoints.storyOpen);
      expect(db.docs['users/u_legacy']?['truthPoints'], 2);

      // User doc completely missing in Firestore
      final missingAward = await fs.awardTruthPointsOnce(
        userId: 'u_missing',
        claimKey: CodexTruthPoints.artifactCompleteClaim('art_1'),
        points: CodexTruthPoints.storyComplete,
      );
      expect(missingAward, CodexTruthPoints.storyComplete);
      expect(db.docs['users/u_missing']?['truthPoints'], 4);
      expect(db.docs['users/u_missing']?['role'], 'READER');
    });

    test('castVote awards vote TP once, updates vote counts, and heals missing user doc', () async {
      final db = _InMemoryFirestore();
      db.seedDoc('artifacts/art_1', {
        'title': 'Test Relic',
        'anomalyClass': 'Harmless',
        'historicalOrigin': 'Rome',
        'description': 'Desc',
        'adventurerRecoveryNote': 'Rec',
        'chapterContent': 'Chap',
        'status': ArtifactStatus.approved.firestoreValue,
        'visibility': ArtifactVisibility.public.firestoreValue,
        'upvotes': 0,
        'downvotes': 0,
        'rating': 0,
        'downvoteThreshold': -10,
      });
      final fs = FirestoreService(firestore: db);

      final firstVoteTp = await fs.castVote(
        artifactId: 'art_1',
        userId: 'u_voter',
        voteValue: 1,
      );
      final toggleVoteTp = await fs.castVote(
        artifactId: 'art_1',
        userId: 'u_voter',
        voteValue: -1,
      );

      expect(firstVoteTp, CodexTruthPoints.voteArtifact);
      expect(toggleVoteTp, 0);
      expect(db.docs['users/u_voter']?['truthPoints'], 2);
      expect(db.docs['artifacts/art_1']?['upvotes'], 0);
      expect(db.docs['artifacts/art_1']?['downvotes'], 1);
      expect(db.docs['artifacts/art_1']?['rating'], -1);
    });
  });

  testWidgets('CodexReadCompletionTracker retries after failure and stops once succeeded', (tester) async {
    final ctrl = ScrollController();
    var attempts = 0;
    var shouldSucceed = false;

    final tracker = CodexReadCompletionTracker(
      scrollController: ctrl,
      minDwell: const Duration(milliseconds: 50),
      onCompleted: () async {
        attempts += 1;
        return shouldSucceed;
      },
    );

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          height: 300,
          width: 300,
          child: SingleChildScrollView(
            controller: ctrl,
            child: const SizedBox(height: 2000, width: 300),
          ),
        ),
      ),
    );

    tracker.start();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump();
    expect(attempts, 0);

    // Reaching bottom when claim fails allows a retry
    ctrl.jumpTo(ctrl.position.maxScrollExtent);
    await tester.pump();
    expect(attempts, 1);

    // Retry succeeds and locks completion
    shouldSucceed = true;
    ctrl.jumpTo(ctrl.position.maxScrollExtent - 10);
    await tester.pump();
    expect(attempts, 2);

    // Further scrolling does not re-trigger after success
    ctrl.jumpTo(ctrl.position.maxScrollExtent);
    await tester.pump();
    expect(attempts, 2);

    tracker.dispose();
    ctrl.dispose();
  });
}
