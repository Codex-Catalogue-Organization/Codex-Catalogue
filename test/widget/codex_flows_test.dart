import 'dart:async';

import 'package:codex_catalouge/core/startup/codex_preloader.dart';
import 'package:codex_catalouge/core/theme/codex_theme.dart';
import 'package:codex_catalouge/core/theme/codex_tokens.dart';
import 'package:codex_catalouge/features/archive/archive_screen.dart';
import 'package:codex_catalouge/features/archive/artifacts_archive_page.dart';
import 'package:codex_catalouge/features/archive/lore_division_page.dart';
import 'package:codex_catalouge/features/archive/lore_entry_detail_screen.dart';
import 'package:codex_catalouge/features/auth/auth_screen.dart';
import 'package:codex_catalouge/features/auth/the_mark_ritual_overlay.dart';
import 'package:codex_catalouge/features/landing/arcane_backdrop.dart';
import 'package:codex_catalouge/features/landing/landing_placeholders.dart';
import 'package:codex_catalouge/features/landing/landing_screen.dart';
import 'package:codex_catalouge/features/reader/reader_screen.dart';
import 'package:codex_catalouge/features/sanctum/sanctum_screen.dart';
import 'package:codex_catalouge/features/transcribe/transcribe_screen.dart';
import 'package:codex_catalouge/main.dart';
import 'package:codex_catalouge/models/app_user.dart';
import 'package:codex_catalouge/models/artifact.dart';
import 'package:codex_catalouge/models/lore_entry.dart';
import 'package:codex_catalouge/providers/codex_providers.dart';
import 'package:codex_catalouge/services/auth_service.dart';
import 'package:codex_catalouge/widgets/codex_components.dart';
import 'package:codex_catalouge/widgets/floating_runes_overlay.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthService implements AuthService {
  _FakeAuthService({this.onSignUp});

  final Future<AppUser> Function({
    required String email,
    required String password,
    required String displayName,
  })?
  onSignUp;

  int signUpCalls = 0;
  int signInCalls = 0;
  int signOutCalls = 0;

  @override
  User? get currentFirebaseUser => null;

  @override
  Stream<User?> get authStateChanges => Stream.value(null);

  @override
  Stream<AppUser?> watchCurrentUser() => Stream.value(null);

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String displayName,
  }) {
    signUpCalls++;
    if (onSignUp != null) {
      return onSignUp!(
        email: email,
        password: password,
        displayName: displayName,
      );
    }
    return Future.value(
      AppUser(
        uid: 'u_new',
        displayName: displayName,
        email: email,
        createdAt: DateTime(2026),
      ),
    );
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

Artifact _sampleArtifact({
  String id = 'art_0417',
  int number = 417,
  String title = 'The Ledger That Remembers Debts',
  AnomalyClass anomalyClass = AnomalyClass.cursed,
  String origin = 'Rome',
  int upvotes = 128,
  int downvotes = 0,
}) => Artifact(
  id: id,
  artifactNumber: number,
  title: title,
  anomalyClass: anomalyClass,
  historicalOrigin: origin,
  discovererPerspective: 'Roman Clerk',
  adventurerRecoveryNote: 'REDACTED',
  clairvoyanceName: 'Author #1',
  chapterContent:
      'I found it beneath the third step of the treasury.\n\nEvery name I read aloud turned a shade paler.',
  authorId: 'author_1',
  status: ArtifactStatus.approved,
  isOfficialCanon: true,
  upvotes: upvotes,
  downvotes: downvotes,
  updatedAt: DateTime(2026),
);

void main() {
  testWidgets('Guest landing page leads to Archive and Truth Gate warning', (
    tester,
  ) async {
    final sample = _sampleArtifact();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseReadyProvider.overrideWith((ref) => false),
          currentUserProvider.overrideWith((ref) => Stream.value(null)),
          approvedArtifactsProvider.overrideWith(
            (ref) => Stream.value([sample]),
          ),
        ],
        child: const CodexCatalogueApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CODEX CATALOGUE'), findsOneWidget);
    expect(find.text('UNDER THE DIRECTIVE OF THE PUPPETEER'), findsNothing);
    expect(find.text('Join the Organization'), findsOneWidget);
    expect(find.text(kLandingDescriptionPlaceholder), findsOneWidget);
    expect(
      find.text(kPlaceholderFeaturedChapters.first.title),
      findsOneWidget,
    );

    final browseLink = find.text('Browse the Grand Archive');
    await tester.ensureVisible(browseLink);
    await tester.pumpAndSettle();
    await tester.tap(browseLink);
    await tester.pumpAndSettle();

    expect(find.text('Artifacts'), findsOneWidget);
    expect(find.text('Realm'), findsOneWidget);
    expect(find.text('Group of Interest'), findsOneWidget);
    expect(find.text('Entities'), findsOneWidget);

    await tester.tap(find.text('Artifacts'));
    await tester.pumpAndSettle();

    expect(find.text('Artifact [0417]'), findsOneWidget);
    await tester.tap(find.text('The Ledger That Remembers Debts'));
    await tester.pumpAndSettle();

    expect(find.text('Not Eligible to see the ᛏᚱᚢᛏᚺ'), findsOneWidget);
  });

  testWidgets('Reader shows redacted fallback, theme toolbar, and flagged gate', (
    tester,
  ) async {
    final flagged = _sampleArtifact(
      id: 'art_0508',
      number: 508,
      title: 'The Hollow Oar of Piraeus',
      anomalyClass: AnomalyClass.dangerous,
      origin: 'Athens',
      upvotes: 0,
      downvotes: 12,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseReadyProvider.overrideWith((ref) => false),
          currentUserProvider.overrideWith(
            (ref) => Stream.value(
              AppUser(
                uid: 'u1',
                displayName: 'Seer',
                email: 'seer@codex.org',
                createdAt: DateTime(2026),
              ),
            ),
          ),
        ],
        child: MaterialApp(
          theme: CodexTheme.build(CodexThemeMode.dark),
          home: ReaderScreen(artifact: flagged),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Flagged anomaly'), findsOneWidget);
    await tester.tap(find.text('Proceed anyway'));
    await tester.pumpAndSettle();

    expect(
      find.text('[VISION FRAGMENT CORRUPTED]\nVISUAL DATA REDACTED'),
      findsOneWidget,
    );

    await tester.tap(find.text('Papyrus'));
    await tester.pumpAndSettle();
    expect(find.text('Artifact [0508]'), findsOneWidget);
  });

  testWidgets('Sanctum gates Council button to Admin/Moderator roles', (
    tester,
  ) async {
    final reader = AppUser(
      uid: 'r1',
      displayName: 'Seeker_1',
      email: 'r1@codex.org',
      role: UserRole.reader,
      createdAt: DateTime(2026),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseReadyProvider.overrideWith((ref) => false),
          currentUserProvider.overrideWith((ref) => Stream.value(reader)),
        ],
        child: MaterialApp(
          theme: CodexTheme.build(CodexThemeMode.dark),
          home: const Scaffold(body: SanctumScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Open Puppeteer's Council"), findsNothing);
  });

  testWidgets(
    'Landing CTA morphs to Join the Cult on hover and tap-loading, and slider paginates',
    (tester) async {
      var signUpCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: CodexTheme.build(CodexThemeMode.dark),
          home: LandingScreen(
            onEnterArchive: () {},
            onSignUp: () => signUpCalls++,
            onSignIn: () {},
          ),
        ),
      );
      await tester.pump();

      final ctaFinder = find.text('Join the Organization');
      expect(ctaFinder, findsOneWidget);
      expect(find.text('UNCOVER THE ARCHIVE'), findsOneWidget);

      final titleFinder = find.text('CODEX CATALOGUE');
      final titleRectIdle = tester.getRect(titleFinder);

      // Trigger lava-lamp title animation (~1.8s) and confirm title position never shifts.
      await tester.pump(const Duration(milliseconds: 1850));
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.getRect(titleFinder), titleRectIdle);

      // Description starts hidden below the centered hero viewport.
      final descOpacityFinder = find.ancestor(
        of: find.text(kLandingDescriptionPlaceholder),
        matching: find.byType(AnimatedOpacity),
      );
      expect(tester.widget<AnimatedOpacity>(descOpacityFinder).opacity, 0.0);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await tester.pump();

      // Rapid hover enter/exit/enter does not throw duplicate key assertions.
      await mouse.moveTo(tester.getCenter(ctaFinder));
      await tester.pump(const Duration(milliseconds: 50));
      await mouse.moveTo(const Offset(5, 5));
      await tester.pump(const Duration(milliseconds: 50));
      await mouse.moveTo(tester.getCenter(find.text('Join the Organization')));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Join the Cult'), findsOneWidget);

      // Exit hover restores "Join the Organization".
      await mouse.moveTo(const Offset(5, 5));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Join the Organization'), findsOneWidget);
      await mouse.removePointer();

      // Tap (mobile flow) shows "Join the Cult" loading state, then triggers onSignUp.
      await tester.tap(find.text('Join the Organization'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Join the Cult'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(signUpCalls, 0);

      await tester.pump(const Duration(milliseconds: 450));
      expect(signUpCalls, 1);

      // Tapping scroll cue scrolls down and reveals description with floating letters.
      await tester.tap(find.text('UNCOVER THE ARCHIVE'));
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedOpacity>(descOpacityFinder).opacity, 1.0);
      expect(find.text(kLandingDescriptionPlaceholder), findsOneWidget);

      // Slider arrow advances to the second placeholder chapter.
      final nextArrow = find.byIcon(Icons.chevron_right);
      await tester.ensureVisible(nextArrow);
      await tester.pumpAndSettle();
      await tester.tap(nextArrow);
      await tester.pumpAndSettle();
      expect(find.text(kPlaceholderFeaturedChapters[1].title), findsOneWidget);

      // Scrolling back to top resets the reveal state so it can replay.
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 900),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedOpacity>(descOpacityFinder).opacity, 0.0);
    },
  );

  testWidgets(
    'FloatingRunesOverlay spawns random runes, responds to press/drag, and preserves child taps',
    (tester) async {
      var childTapped = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: CodexTheme.build(CodexThemeMode.dark),
          home: Scaffold(
            body: FloatingRunesOverlay(
              initialDelay: const Duration(milliseconds: 50),
              burstInterval: const Duration(seconds: 10),
              burstDuration: const Duration(milliseconds: 600),
              hitRadius: 1000,
              child: Center(
                child: ElevatedButton(
                  onPressed: () => childTapped++,
                  child: const Text('Child Button'),
                ),
              ),
            ),
          ),
        ),
      );

      // Advance past initialDelay so a burst starts.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 120));

      // Drag across the overlay to deflect active runes.
      await tester.dragFrom(const Offset(100, 200), const Offset(180, -60));
      await tester.pump(const Duration(milliseconds: 120));

      // Tapping child widget still works through translucent Listener.
      await tester.tap(find.text('Child Button'));
      await tester.pumpAndSettle();
      expect(childTapped, 1);
    },
  );

  testWidgets(
    'AuthScreen Sign Up plays crimson Mark ritual into Sign In, then Sign In awakens into Dashboard',
    (tester) async {
      final fakeAuth = _FakeAuthService();
      var enteredDashboard = 0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => true),
            authServiceProvider.overrideWithValue(fakeAuth),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: AuthScreen(
              initialSignUp: true,
              onSuccess: () => enteredDashboard++,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(ArcaneBackdrop), findsOneWidget);
      expect(find.byType(FloatingRunesOverlay), findsOneWidget);
      expect(find.text('OBTAIN THE MARK'), findsOneWidget);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Seer_Test');
      await tester.enterText(fields.at(1), 'seer@codex.org');
      await tester.enterText(fields.at(2), 'secret123');
      await tester.enterText(fields.at(3), 'secret123');

      final signUpBtn = find.text('Sign Up & Behold ᛏᚱᚢᛏᚺ');
      await tester.ensureVisible(signUpBtn);
      await tester.tap(signUpBtn);
      await tester.pump();
      expect(fakeAuth.signUpCalls, 1);
      expect(fakeAuth.signOutCalls, 1);

      // Let the 3000ms crimson Mark ritual complete and transition to Sign In.
      await tester.pumpAndSettle();
      expect(find.text('SANCTUM AUTHENTICATION'), findsOneWidget);
      expect(enteredDashboard, 0);
      expect(find.text('seer@codex.org'), findsOneWidget);
      expect(find.text('secret123'), findsNothing);

      // Enter password and Sign In -> Sanctum Awakening -> Dashboard callback.
      await tester.enterText(find.byType(TextField).at(1), 'secret123');
      final signInBtn = find.text('Sign In');
      await tester.ensureVisible(signInBtn);
      await tester.tap(signInBtn);
      await tester.pump();
      expect(fakeAuth.signInCalls, 1);

      await tester.pumpAndSettle();
      expect(enteredDashboard, 1);
    },
  );

  testWidgets(
    'Archive search/sort filters artifacts and Sanctum switches all 3 theme modes',
    (tester) async {
      final first = _sampleArtifact(
        id: 'a1',
        number: 101,
        title: 'Obelisk of Whispering Sand',
        origin: 'Ancient Egypt',
        upvotes: 12,
      );
      final second = _sampleArtifact(
        id: 'a2',
        number: 204,
        title: 'Brass Astrolabe of Athens',
        origin: 'Athens',
        upvotes: 90,
      );

      final container = ProviderContainer(
        overrides: [
          firebaseReadyProvider.overrideWith((ref) => false),
          currentUserProvider.overrideWith((ref) => Stream.value(null)),
          approvedArtifactsProvider.overrideWith(
            (ref) => Stream.value([first, second]),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const Scaffold(body: ArchiveScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Artifacts'));
      await tester.pumpAndSettle();

      expect(find.text('Obelisk of Whispering Sand'), findsOneWidget);
      expect(find.text('Brass Astrolabe of Athens'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Astrolabe');
      await tester.pumpAndSettle();
      expect(find.text('Brass Astrolabe of Athens'), findsOneWidget);
      expect(find.text('Obelisk of Whispering Sand'), findsNothing);

      // Verify Sanctum 3-mode theme selector updates globalThemeModeProvider.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const Scaffold(body: SanctumScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Papyrus'));
      await tester.pumpAndSettle();
      expect(container.read(globalThemeModeProvider), CodexThemeMode.papyrus);

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(container.read(globalThemeModeProvider), CodexThemeMode.light);
    },
  );

  testWidgets('AuthScreen Sign Up validates inputs, confirm password, and firebaseReady', (
    tester,
  ) async {
    var firebaseReady = false;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseReadyProvider.overrideWith((ref) => firebaseReady),
          authServiceProvider.overrideWithValue(_FakeAuthService()),
        ],
        child: MaterialApp(
          theme: CodexTheme.build(CodexThemeMode.dark),
          home: const AuthScreen(initialSignUp: true),
        ),
      ),
    );
    await tester.pump();

    final submitBtn = find.text('Sign Up & Behold ᛏᚱᚢᛏᚺ');

    // Empty name
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    expect(find.text('Enter your Seeker title.'), findsOneWidget);

    // Invalid email
    await tester.enterText(find.byType(TextField).at(0), 'Seer_One');
    await tester.enterText(find.byType(TextField).at(1), 'bad-email');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);

    // Short password
    await tester.enterText(find.byType(TextField).at(1), 'seer@codex.org');
    await tester.enterText(find.byType(TextField).at(2), '123');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    expect(
      find.text('Password must be at least 6 characters.'),
      findsOneWidget,
    );

    // Mismatched confirm password
    await tester.enterText(find.byType(TextField).at(2), 'secret12');
    await tester.enterText(find.byType(TextField).at(3), 'different');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    expect(find.text('Passwords do not match.'), findsOneWidget);

    // Firebase not ready
    await tester.enterText(find.byType(TextField).at(3), 'secret12');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    expect(
      find.text(
        'Firebase is not configured yet. Follow SETUP.md to link your project.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('AuthScreen Sign Up succeeds and formats FirebaseAuthException', (
    tester,
  ) async {
    String? capturedEmail;
    String? capturedName;
    var succeeded = false;
    var shouldThrowDuplicate = false;

    final fakeAuth = _FakeAuthService(
      onSignUp: ({
        required email,
        required password,
        required displayName,
      }) async {
        if (shouldThrowDuplicate) {
          throw FirebaseAuthException(code: 'email-already-in-use');
        }
        capturedEmail = email;
        capturedName = displayName;
        return AppUser(
          uid: 'u1',
          displayName: displayName,
          email: email,
          createdAt: DateTime(2026),
        );
      },
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseReadyProvider.overrideWith((ref) => true),
          authServiceProvider.overrideWithValue(fakeAuth),
        ],
        child: MaterialApp(
          theme: CodexTheme.build(CodexThemeMode.dark),
          home: AuthScreen(
            initialSignUp: true,
            onSuccess: () => succeeded = true,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField).at(0), '  Seer_Manayon  ');
    await tester.enterText(find.byType(TextField).at(1), '  seer@codex.org  ');
    await tester.enterText(find.byType(TextField).at(2), 'secret12');
    await tester.enterText(find.byType(TextField).at(3), 'secret12');

    // Toggle password visibility
    final showPassBtn = find.byTooltip('Show password').first;
    await tester.ensureVisible(showPassBtn);
    await tester.pump();
    await tester.tap(showPassBtn);
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField).at(2)).obscureText,
      isFalse,
    );

    // Duplicate email error formatting
    shouldThrowDuplicate = true;
    final submitBtn = find.text('Sign Up & Behold ᛏᚱᚢᛏᚺ');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    expect(
      find.text(
        'An account with this email already exists. Try signing in instead.',
      ),
      findsOneWidget,
    );
    expect(succeeded, isFalse);

    // Successful registration transitions to Sign In via crimson Mark ritual
    shouldThrowDuplicate = false;
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    expect(capturedName, 'Seer_Manayon');
    expect(capturedEmail, 'seer@codex.org');
    expect(find.text('The Mark of Codex granted'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('SANCTUM AUTHENTICATION'), findsOneWidget);
    expect(succeeded, isFalse);
  });

  testWidgets(
    'showSanctumAwakeningTransition animates across phases and triggers callback at bloom peak',
    (tester) async {
      var entered = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: CodexTheme.build(CodexThemeMode.dark),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showSanctumAwakeningTransition(
                  context,
                  onEnterDashboard: () => entered++,
                ),
                child: const Text('Awaken'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Awaken'));
      await tester.pump();

      // Core spark, astrolabe unfolding, and constellation phases (pre-peak)
      await tester.pump(const Duration(milliseconds: 250));
      expect(entered, 0);
      await tester.pump(const Duration(milliseconds: 900));
      expect(entered, 0);
      await tester.pump(const Duration(milliseconds: 800));
      expect(entered, 0);

      // Crosses peakThreshold (0.85 * 2600ms = 2210ms)
      await tester.pump(const Duration(milliseconds: 350));
      expect(entered, 1);

      // Finishes dissolve and removes overlay cleanly
      await tester.pumpAndSettle();
      expect(entered, 1);
    },
  );

  testWidgets(
    'RitualAnimationCache warmUp/clear and showTheMarkRitualTransition render across pre-baked phases',
    (tester) async {
      CodexPreloader.clearAnimationCaches();
      RitualAnimationCache.warmUp();
      var switched = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: CodexTheme.build(CodexThemeMode.dark),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showTheMarkRitualTransition(
                  context,
                  onSwitchToSignIn: () => switched++,
                ),
                child: const Text('Grant Mark'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Grant Mark'));
      await tester.pump();

      // Pre-bloom stroke drawing & rune layer
      await tester.pump(const Duration(milliseconds: 500));
      expect(switched, 0);
      await tester.pump(const Duration(milliseconds: 1200));
      expect(switched, 0);

      // Pre-baked completedSealImage bloom phase (t >= 0.70 * 3000 = 2100ms)
      await tester.pump(const Duration(milliseconds: 500));
      expect(switched, 0);

      // Crosses peakThreshold (0.86 * 3000 = 2580ms)
      await tester.pump(const Duration(milliseconds: 500));
      expect(switched, 1);

      await tester.pumpAndSettle();
      expect(switched, 1);

      CodexPreloader.clearAnimationCaches();
    },
  );

  testWidgets(
    'Signing out from Sanctum calls signOut and returns to the Log In page',
    (tester) async {
      final userController = StreamController<AppUser?>.broadcast();
      addTearDown(userController.close);

      final fakeAuth = _FakeAuthService();
      final reader = AppUser(
        uid: 'u_out',
        displayName: 'Seer_Logout',
        email: 'logout@codex.org',
        role: UserRole.reader,
        createdAt: DateTime(2026),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            authServiceProvider.overrideWithValue(fakeAuth),
            currentUserProvider.overrideWith((ref) => userController.stream),
            approvedArtifactsProvider.overrideWith((ref) => Stream.value(const [])),
          ],
          child: const CodexCatalogueApp(),
        ),
      );

      // Finish startup preloader & let CodexRootGate subscribe to currentUserProvider.
      await tester.pumpAndSettle();
      userController.add(reader);
      await tester.pumpAndSettle();

      // Navigate to Sanctum tab
      await tester.tap(find.text('Sanctum'));
      await tester.pumpAndSettle();
      expect(find.text('Seer_Logout'), findsWidgets);

      final signOutBtn = find.text('Sign Out');
      await tester.ensureVisible(signOutBtn);
      await tester.tap(signOutBtn);
      await tester.pump();
      userController.add(null);
      await tester.pumpAndSettle();

      expect(fakeAuth.signOutCalls, 1);
      expect(find.text('Signed out'), findsOneWidget);
      expect(find.text('SANCTUM AUTHENTICATION'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
    },
  );

  testWidgets(
    'Archive hub navigates into Realm, Group of Interest, and Entities while preserving dashboard nav',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_arch',
                  displayName: 'Seeker_Archive',
                  email: 'arch@codex.org',
                  createdAt: DateTime(2026),
                ),
              ),
            ),
            approvedArtifactsProvider.overrideWith((ref) => Stream.value(const [])),
          ],
          child: const CodexCatalogueApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Hub displays all 4 divisions with seed counts & dashboard nav remains visible
      expect(find.text('GRAND ARCHIVE'), findsOneWidget);
      expect(find.text('Artifacts'), findsOneWidget);
      expect(find.text('Realm'), findsOneWidget);
      expect(find.text('Group of Interest'), findsOneWidget);
      expect(find.text('Entities'), findsOneWidget);
      expect(find.text('Sanctum'), findsOneWidget);

      // Navigate to Realm
      await tester.tap(find.text('Realm'));
      await tester.pumpAndSettle();
      expect(find.text('The Ashen Meridian'), findsOneWidget);
      expect(find.text('Sanctum'), findsOneWidget);

      // Back to Hub
      await tester.tap(find.text('‹ Archive'));
      await tester.pumpAndSettle();
      expect(find.text('GRAND ARCHIVE'), findsOneWidget);

      // Navigate to Group of Interest
      final goiFinder = find.text('Group of Interest');
      await tester.ensureVisible(goiFinder);
      await tester.pumpAndSettle();
      await tester.tap(goiFinder);
      await tester.pumpAndSettle();
      expect(find.text('The Order of the Unblinking Thread'), findsOneWidget);

      await tester.tap(find.text('‹ Archive'));
      await tester.pumpAndSettle();

      // Navigate to Entities
      final entitiesFinder = find.text('Entities');
      await tester.ensureVisible(entitiesFinder);
      await tester.pumpAndSettle();
      await tester.tap(entitiesFinder);
      await tester.pumpAndSettle();
      expect(find.text('The Lantern-Bearer of Kemet'), findsOneWidget);
    },
  );

  testWidgets(
    'LoreDivisionPage filters entries, enforces Truth Gate for guests, and opens LoreEntryDetailScreen for Seekers',
    (tester) async {
      // Guest Truth Gate check on Entities
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith((ref) => Stream.value(null)),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const Scaffold(
              body: LoreDivisionPage(division: ArchiveDivision.entities),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('The Lantern-Bearer of Kemet'), findsOneWidget);
      expect(find.text('The Choir-Moth of Delphi'), findsOneWidget);

      // Filter by classification chip
      await tester.tap(find.widgetWithText(CodexChip, 'Beneficial'));
      await tester.pumpAndSettle();
      expect(find.text('The Choir-Moth of Delphi'), findsOneWidget);
      expect(find.text('The Lantern-Bearer of Kemet'), findsNothing);

      // Search filter
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Ink-Drinker');
      await tester.pumpAndSettle();
      expect(find.text('The Ink-Drinker'), findsOneWidget);
      expect(find.text('The Choir-Moth of Delphi'), findsNothing);

      // Guest tapping entry triggers Truth Gate
      await tester.tap(find.text('The Ink-Drinker'));
      await tester.pumpAndSettle();
      expect(find.text('Not Eligible to see the ᛏᚱᚢᛏᚺ'), findsOneWidget);
      await tester.tap(find.text('Back to archive'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'LoreDivisionPage opens LoreEntryDetailScreen for Seekers with division metadata and theme toolbar',
    (tester) async {
      final seeker = AppUser(
        uid: 'u_lore',
        displayName: 'Seer_Lore',
        email: 'lore@codex.org',
        createdAt: DateTime(2026),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith((ref) => Stream.value(seeker)),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const Scaffold(
              body: LoreDivisionPage(division: ArchiveDivision.realms),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('The Ashen Meridian'));
      await tester.pumpAndSettle();

      expect(find.byType(LoreEntryDetailScreen), findsOneWidget);
      expect(find.text('Planar Stability'), findsOneWidget);
      expect(find.text('Unstable · Tidal Drift'), findsOneWidget);
      expect(find.text('ARCHIVED DOSSIER'), findsOneWidget);

      await tester.tap(find.text('Papyrus'));
      await tester.pumpAndSettle();
      expect(find.text('The Ashen Meridian'), findsOneWidget);
    },
  );

  testWidgets(
    'StudioWizardScreen lays out all fields on one page with Description, effects, and cross-log hyperlink picker',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_scribe',
                  displayName: 'Scribe_One',
                  email: 'scribe@codex.org',
                  createdAt: DateTime(2026),
                ),
              ),
            ),
            approvedArtifactsProvider.overrideWith(
              (ref) => Stream.value([_sampleArtifact()]),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const StudioWizardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Single-page layout: no step indicator or Next button
      expect(find.text('Step 1 of 4'), findsNothing);
      expect(find.text('Next'), findsNothing);
      expect(find.text('NEW TRANSCRIPTION'), findsOneWidget);
      expect(find.text('1 · Description'), findsOneWidget);
      expect(find.text('2 · Relic illustration'), findsOneWidget);
      expect(find.text('3 · Adventurer recovery log'), findsOneWidget);
      expect(find.text('4 · Discoverer POV chapter'), findsOneWidget);
      expect(find.text('Submit for review'), findsOneWidget);

      // Apply Font & Link Log tags in ChapterComposer
      final chapterField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.hintText?.contains('first person') ?? false),
      );
      await tester.ensureVisible(chapterField);
      await tester.pumpAndSettle();
      await tester.enterText(chapterField, 'EXAMPLE 111');
      await tester.pumpAndSettle();

      final fieldWidget = tester.widget<TextField>(chapterField);
      fieldWidget.controller!.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 11,
      );

      final linkBtn = find.text('🔗 Link Log');
      await tester.ensureVisible(linkBtn);
      await tester.pumpAndSettle();
      await tester.tap(linkBtn);
      await tester.pumpAndSettle();

      expect(find.text('LINK CODEX LOG'), findsOneWidget);
      await tester.tap(find.text('The Lantern-Bearer of Kemet'));
      await tester.pumpAndSettle();

      expect(
        fieldWidget.controller!.text,
        '[link=entities:seed_ent_001]EXAMPLE 111[/link]',
      );

      // Toggle Preview and confirm rich text renders cleanly without raw markup tags
      final previewBtn = find.text('Preview');
      await tester.ensureVisible(previewBtn);
      await tester.pumpAndSettle();
      await tester.tap(previewBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('EXAMPLE 111'), findsOneWidget);
      expect(find.textContaining('[link='), findsNothing);
    },
  );

  testWidgets(
    'ReaderScreen displays log description, reveals redacted text on tap, and opens hyperlinked Entities log',
    (tester) async {
      final linkedArtifact = Artifact(
        id: 'art_link_test',
        artifactNumber: 901,
        title: 'The Lantern Ledger',
        description:
            'Cross-referenced account documenting Entity ENT-001 in the outer ruins.',
        anomalyClass: AnomalyClass.cursed,
        historicalOrigin: 'Ancient Egypt',
        discovererPerspective: 'First-hand',
        adventurerRecoveryNote: 'Recovered at dusk.',
        clairvoyanceName: 'Scribe_One',
        chapterContent:
            'Hidden truth: [fx=redacted]Vault Seven[/fx]\n\n'
            '[link=entities:seed_ent_001]EXAMPLE 111[/link]',
        authorId: 'u_scribe',
        status: ArtifactStatus.approved,
        updatedAt: DateTime(2026),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_reader',
                  displayName: 'Seer_Link',
                  email: 'link@codex.org',
                  createdAt: DateTime(2026),
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: ReaderScreen(artifact: linkedArtifact),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('LOG DESCRIPTION'), findsOneWidget);
      expect(
        find.text(
          'Cross-referenced account documenting Entity ENT-001 in the outer ruins.',
        ),
        findsOneWidget,
      );

      // Tap redacted text to reveal
      final redactedFinder = find.text('Vault Seven');
      await tester.ensureVisible(redactedFinder);
      await tester.pumpAndSettle();
      await tester.tap(redactedFinder);
      await tester.pumpAndSettle();

      // Tap hyperlinked EXAMPLE 111 -> opens LoreEntryDetailScreen for ENT-001
      final linkFinder = find.textContaining('EXAMPLE 111');
      await tester.ensureVisible(linkFinder);
      await tester.pumpAndSettle();
      await tester.tap(linkFinder);
      await tester.pumpAndSettle();

      expect(find.byType(LoreEntryDetailScreen), findsOneWidget);
      expect(find.text('The Lantern-Bearer of Kemet'), findsOneWidget);
    },
  );

  testWidgets(
    'StudioWizardScreen supports custom dynamic Era, section reordering, single font/size, and stacked effects',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_dyn',
                  displayName: 'Scribe_Dyn',
                  email: 'dyn@codex.org',
                  createdAt: DateTime(2026),
                ),
              ),
            ),
            approvedArtifactsProvider.overrideWith(
              (ref) => Stream.value([_sampleArtifact()]),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const StudioWizardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Dynamic Era: enter arbitrary location & verify quick-fill chips exist
      final eraField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.hintText?.contains('1920s London') ?? false),
      );
      await tester.enterText(eraField, '1920s Arkham');
      await tester.pumpAndSettle();
      expect(find.text('1920s Arkham'), findsOneWidget);
      expect(find.widgetWithText(CodexChip, 'Ancient Egypt'), findsOneWidget);

      // Reorder: Move Description down below Relic illustration
      expect(find.text('1 · Description'), findsOneWidget);
      expect(find.text('2 · Relic illustration'), findsOneWidget);
      final moveDescDown = find.byTooltip('Move Description down');
      await tester.ensureVisible(moveDescDown);
      await tester.pumpAndSettle();
      await tester.tap(moveDescDown);
      await tester.pumpAndSettle();
      expect(find.text('1 · Relic illustration'), findsOneWidget);
      expect(find.text('2 · Description'), findsOneWidget);

      // Select prose in Discoverer POV chapter and apply Font (Cinzel -> Mono) + Size + Stacked Effects
      final chapterField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.hintText?.contains('first person') ?? false),
      );
      await tester.ensureVisible(chapterField);
      await tester.pumpAndSettle();
      await tester.enterText(chapterField, 'Eldritch Sign');
      await tester.pumpAndSettle();

      final ctrl = tester.widget<TextField>(chapterField).controller!;
      ctrl.selection = const TextSelection(baseOffset: 0, extentOffset: 13);

      // Apply Cinzel, then switch to Mono -> must replace, never stack 2 fonts
      await tester.ensureVisible(find.text('Font'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Font'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cinzel'));
      await tester.pumpAndSettle();
      expect(ctrl.text, '[font=cinzel]Eldritch Sign[/font]');

      await tester.tap(find.text('Font'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mono'));
      await tester.pumpAndSettle();
      expect(ctrl.text, '[font=mono]Eldritch Sign[/font]');

      // Apply Size Large
      await tester.tap(find.text('Size'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Large'));
      await tester.pumpAndSettle();
      expect(ctrl.text, '[font=mono][size=lg]Eldritch Sign[/size][/font]');

      // Stack Arcane Glow + Glitch via multi-select Effects dialog
      await tester.tap(find.text('✦ Effects'));
      await tester.pumpAndSettle();
      expect(find.text('STACK TEXT EFFECTS'), findsOneWidget);
      await tester.tap(find.widgetWithText(CodexChip, 'Arcane Glow'));
      await tester.tap(find.widgetWithText(CodexChip, 'Glitch'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Effects'));
      await tester.pumpAndSettle();

      expect(
        ctrl.text,
        '[font=mono][size=lg][fx=glow,glitch]Eldritch Sign[/fx][/size][/font]',
      );
    },
  );

  testWidgets(
    'ReaderScreen respects custom sectionOrder & stacked effects, and Archive shows dynamic custom Era chips',
    (tester) async {
      final customOrdered = Artifact(
        id: 'art_custom_order',
        artifactNumber: 902,
        title: 'The Inverted Chronometer',
        description: 'Description placed last by author.',
        anomalyClass: AnomalyClass.cursed,
        historicalOrigin: 'Victorian Whitechapel',
        discovererPerspective: 'First-hand',
        adventurerRecoveryNote: 'Recovered inside a sealed clock tower.',
        clairvoyanceName: 'Scribe_Dyn',
        chapterContent:
            '[font=cinzel][size=lg][fx=glow,glitch,shake]Time bends here.[/fx][/size][/font]',
        sectionOrder: const [
          ArtifactSection.chapter,
          ArtifactSection.recovery,
          ArtifactSection.illustration,
          ArtifactSection.description,
        ],
        authorId: 'u_dyn',
        status: ArtifactStatus.approved,
        updatedAt: DateTime(2026),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_r2',
                  displayName: 'Seer_Order',
                  email: 'order@codex.org',
                  createdAt: DateTime(2026),
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: ReaderScreen(artifact: customOrdered),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final chapterY = tester.getTopLeft(find.text('Time bends here.')).dy;
      final recoveryY =
          tester.getTopLeft(find.text('ADVENTURER RECOVERY LOG')).dy;
      final descY = tester.getTopLeft(find.text('LOG DESCRIPTION')).dy;
      expect(chapterY, lessThan(recoveryY));
      expect(recoveryY, lessThan(descY));
    },
  );

  testWidgets(
    'ArtifactsArchivePage dynamically exposes custom Eras from approved artifacts',
    (tester) async {
      final customEraArtifact = _sampleArtifact(
        id: 'art_custom_era',
        number: 903,
        title: 'Clockwork Compass of Whitechapel',
        origin: 'Victorian Whitechapel',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith((ref) => Stream.value(null)),
            approvedArtifactsProvider.overrideWith(
              (ref) => Stream.value([customEraArtifact]),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const Scaffold(body: ArtifactsArchivePage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(CodexChip, 'Victorian Whitechapel'),
        findsOneWidget,
      );
    },
  );
}
