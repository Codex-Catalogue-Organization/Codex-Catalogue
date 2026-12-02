import 'dart:async';

import 'package:codex_catalouge/core/startup/codex_preloader.dart';
import 'package:codex_catalouge/core/theme/codex_theme.dart';
import 'package:codex_catalouge/core/theme/codex_tokens.dart';
import 'package:codex_catalouge/features/archive/archive_screen.dart';
import 'package:codex_catalouge/features/archive/artifacts_archive_page.dart';
import 'package:codex_catalouge/features/archive/lore_division_page.dart';
import 'package:codex_catalouge/features/council/council_screen.dart';
import 'package:codex_catalouge/features/archive/lore_entry_detail_screen.dart';
import 'package:codex_catalouge/features/auth/auth_screen.dart';
import 'package:codex_catalouge/features/auth/the_mark_ritual_overlay.dart';
import 'package:codex_catalouge/features/landing/arcane_backdrop.dart';
import 'package:codex_catalouge/features/landing/landing_placeholders.dart';
import 'package:codex_catalouge/features/landing/landing_screen.dart';
import 'package:codex_catalouge/features/reader/reader_screen.dart';
import 'package:codex_catalouge/features/sanctum/sanctum_screen.dart';
import 'package:codex_catalouge/features/sanctum/sanctum_settings_screen.dart';
import 'package:codex_catalouge/features/transcribe/transcribe_screen.dart';
import 'package:codex_catalouge/features/transcribe/widgets/chapter_composer.dart';
import 'package:codex_catalouge/main.dart';
import 'package:codex_catalouge/models/app_user.dart';
import 'package:codex_catalouge/models/artifact.dart';
import 'package:codex_catalouge/models/lore_entry.dart';
import 'package:codex_catalouge/providers/codex_providers.dart';
import 'package:codex_catalouge/services/auth_service.dart';
import 'package:codex_catalouge/services/firestore_service.dart';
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
  Future<void> updateDisplayName(String displayName) async {}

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

      // Verify Sanctum Settings houses Archive Appearance and switches all 3 theme modes.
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

      // Archive Appearance is inside Settings, not directly on Profile
      expect(find.text('Archive Appearance'), findsNothing);
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.byType(SanctumSettingsScreen), findsOneWidget);
      expect(find.text('Archive Appearance'), findsOneWidget);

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
      for (final chipName in const ['Arcane Glow', 'Glitch']) {
        final chip = find.widgetWithText(CodexChip, chipName);
        await tester.ensureVisible(chip);
        await tester.pumpAndSettle();
        await tester.tap(chip);
      }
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

  testWidgets(
    'Transcribe Effects picker stacks Jumbled + Crimson Stain + Ethereal Drift and Reader obscures scrambled words permanently',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_jumb',
                  displayName: 'Scribe_Jumb',
                  email: 'jumb@codex.org',
                  createdAt: DateTime(2026),
                ),
              ),
            ),
            approvedArtifactsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const StudioWizardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final chapterField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.hintText?.contains('first person') ?? false),
      );
      await tester.ensureVisible(chapterField);
      await tester.pumpAndSettle();
      await tester.enterText(chapterField, 'Secret Name');
      await tester.pumpAndSettle();

      final ctrl = tester.widget<TextField>(chapterField).controller!;
      ctrl.selection = const TextSelection(baseOffset: 0, extentOffset: 11);

      await tester.ensureVisible(find.text('✦ Effects'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('✦ Effects'));
      await tester.pumpAndSettle();

      for (final chipName in const ['Jumbled', 'Ethereal Drift', 'Crimson Stain']) {
        final chip = find.widgetWithText(CodexChip, chipName);
        await tester.ensureVisible(chip);
        await tester.pumpAndSettle();
        await tester.tap(chip);
      }
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Effects'));
      await tester.pumpAndSettle();

      expect(
        ctrl.text,
        '[fx=scramble,drift,crimson]Secret Name[/fx]',
      );

      // ReaderScreen renders scrambled glyphs permanently (original plaintext never shown)
      final scrambledArt = Artifact(
        id: 'art_jumbled',
        artifactNumber: 904,
        title: 'The Cipher Tablet',
        description: 'Contains obscured script.',
        anomalyClass: AnomalyClass.cursed,
        historicalOrigin: 'Mesopotamia',
        discovererPerspective: 'First-hand',
        adventurerRecoveryNote: 'Recovered.',
        clairvoyanceName: 'Scribe_Jumb',
        chapterContent:
            '[font=cinzel][fx=scramble,drift,pulse,crossed,crimson]Secret Name[/fx][/font]',
        authorId: 'u_jumb',
        status: ArtifactStatus.approved,
        updatedAt: DateTime(2026),
      );

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_r3',
                  displayName: 'Seer_Cipher',
                  email: 'cipher@codex.org',
                  createdAt: DateTime(2026),
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: ReaderScreen(artifact: scrambledArt),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Secret Name'), findsNothing);
    },
  );

  testWidgets(
    'ChapterComposer Color painter and static effects stack cleanly and render in ReaderScreen',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_paint',
                  displayName: 'Scribe_Paint',
                  email: 'paint@codex.org',
                  createdAt: DateTime(2026),
                ),
              ),
            ),
            approvedArtifactsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const StudioWizardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final chapterField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.hintText?.contains('first person') ?? false),
      );
      await tester.ensureVisible(chapterField);
      await tester.pumpAndSettle();
      await tester.enterText(chapterField, 'Painted Ink');
      await tester.pumpAndSettle();

      final ctrl = tester.widget<TextField>(chapterField).controller!;
      ctrl.selection = const TextSelection(baseOffset: 0, extentOffset: 11);

      // Paint Sage (#6FAE7A), then switch to Violet (#A679CF) without stacking
      await tester.ensureVisible(find.text('🎨 Color'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('🎨 Color'));
      await tester.pumpAndSettle();
      expect(find.text('PAINT TEXT COLOR'), findsOneWidget);
      await tester.tap(find.widgetWithText(CodexChip, 'Sage'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Color'));
      await tester.pumpAndSettle();
      expect(ctrl.text, '[color=#6FAE7A]Painted Ink[/color]');

      await tester.tap(find.text('🎨 Color'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CodexChip, 'Violet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Color'));
      await tester.pumpAndSettle();
      expect(ctrl.text, '[color=#A679CF]Painted Ink[/color]');

      // Stack static effects (Bold Ink + Gilded Highlight + Wide Spacing)
      await tester.tap(find.text('✦ Effects'));
      await tester.pumpAndSettle();
      expect(find.text('STATIC EFFECTS'), findsOneWidget);
      expect(find.text('DYNAMIC & CIPHER EFFECTS'), findsOneWidget);
      await tester.tap(find.widgetWithText(CodexChip, 'Bold Ink'));
      await tester.tap(find.widgetWithText(CodexChip, 'Gilded Highlight'));
      await tester.tap(find.widgetWithText(CodexChip, 'Wide Spacing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Effects'));
      await tester.pumpAndSettle();

      expect(
        ctrl.text,
        '[color=#A679CF][fx=bold,highlight,spaced]Painted Ink[/fx][/color]',
      );

      // Verify ReaderScreen renders painted color and static effects
      final paintedArtifact = Artifact(
        id: 'art_painted',
        artifactNumber: 905,
        title: 'The Gilded Palette',
        description: 'Demonstrates painted ink and static effects.',
        anomalyClass: AnomalyClass.beneficial,
        historicalOrigin: 'Athens',
        discovererPerspective: 'First-hand',
        adventurerRecoveryNote: 'Recovered.',
        clairvoyanceName: 'Scribe_Paint',
        chapterContent: ctrl.text,
        authorId: 'u_paint',
        status: ArtifactStatus.approved,
        updatedAt: DateTime(2026),
      );

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_r4',
                  displayName: 'Seer_Paint',
                  email: 'rpaint@codex.org',
                  createdAt: DateTime(2026),
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: ReaderScreen(artifact: paintedArtifact),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Painted Ink'), findsOneWidget);
      expect(find.textContaining('[color='), findsNothing);
    },
  );

  testWidgets(
    'ChapterComposer stacks new dynamic/cipher effects and Reader deciphers Runic & Morse on tap',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_ciph',
                  displayName: 'Scribe_Ciph',
                  email: 'ciph@codex.org',
                  createdAt: DateTime(2026),
                ),
              ),
            ),
            approvedArtifactsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const StudioWizardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final chapterField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.hintText?.contains('first person') ?? false),
      );
      await tester.ensureVisible(chapterField);
      await tester.pumpAndSettle();
      await tester.enterText(chapterField, 'Gate Key');
      await tester.pumpAndSettle();

      final ctrl = tester.widget<TextField>(chapterField).controller!;
      ctrl.selection = const TextSelection(baseOffset: 0, extentOffset: 8);

      await tester.ensureVisible(find.text('✦ Effects'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('✦ Effects'));
      await tester.pumpAndSettle();

      for (final chipName in const ['Ripple Wave', 'Prismatic Veil', 'Runic Cipher']) {
        final chip = find.widgetWithText(CodexChip, chipName);
        await tester.ensureVisible(chip);
        await tester.pumpAndSettle();
        await tester.tap(chip);
      }
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Effects'));
      await tester.pumpAndSettle();

      expect(ctrl.text, '[fx=wave,prismatic,runic]Gate Key[/fx]');

      // Verify ReaderScreen shows Runic & Signal ciphers obscured first, then reveals on tap
      final cipherArt = Artifact(
        id: 'art_ciphers',
        artifactNumber: 906,
        title: 'The Cipher Vault',
        description: 'Contains runic and morse seals.',
        anomalyClass: AnomalyClass.cursed,
        historicalOrigin: 'Rome',
        discovererPerspective: 'First-hand',
        adventurerRecoveryNote: 'Recovered.',
        clairvoyanceName: 'Scribe_Ciph',
        chapterContent:
            '[fx=runic]Gate Key[/fx]\n\n[fx=morse]SOS[/fx]\n\n[fx=caesar,wave,flicker,breathe,prismatic]Echo[/fx]',
        authorId: 'u_ciph',
        status: ArtifactStatus.approved,
        updatedAt: DateTime(2026),
      );

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_r5',
                  displayName: 'Seer_Ciph',
                  email: 'rciph@codex.org',
                  createdAt: DateTime(2026),
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: ReaderScreen(artifact: cipherArt),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Runic and Morse start obscured until tapped
      expect(find.text('Gate Key'), findsNothing);
      expect(find.text('SOS'), findsNothing);
      expect(find.text('··· −−− ···'), findsOneWidget);

      await tester.tap(find.text('··· −−− ···'));
      await tester.pumpAndSettle();
      expect(find.text('SOS'), findsOneWidget);
    },
  );

  testWidgets(
    'Sanctum renders Seeker Profile without View Codex Introduction, opens Settings for Archive Appearance, and edits display name',
    (tester) async {
      final overseer = AppUser(
        uid: 'u_overseer',
        displayName: 'Archivist_Kael',
        email: 'kael@codex.org',
        role: UserRole.admin,
        inUniverseRole: 'The Seeker', // stale sign-up title should resolve to The Overseer
        truthPoints: 42,
        createdAt: DateTime(2026, 3, 10),
      );

      final pendingTwo = [
        _sampleArtifact(id: 'p1', title: 'Pending One'),
        _sampleArtifact(id: 'p2', title: 'Pending Two'),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith((ref) => Stream.value(overseer)),
            authorSubmissionsProvider.overrideWith(
              (ref) => Stream.value([_sampleArtifact()]),
            ),
            pendingArtifactsProvider.overrideWith(
              (ref) => Stream.value(pendingTwo),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: Scaffold(body: SanctumScreen(onShowLanding: () {})),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Profile hero, dynamic Level 5 title, stats strip, Council pending badge, and Settings row
      expect(find.text('Archivist_Kael'), findsOneWidget);
      expect(find.text('The Overseer · Level 5'), findsOneWidget);
      expect(find.text('Truth Points'), findsOneWidget);
      expect(find.text('✦ 42'), findsOneWidget);
      expect(find.text('Vault Saves'), findsOneWidget);
      expect(find.text('Transcriptions'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text("Open Puppeteer's Council"), findsOneWidget);
      expect(find.text('2 pending'), findsOneWidget);
      expect(
        find.text('2 pending submissions awaiting review'),
        findsOneWidget,
      );

      // Removed View Codex Introduction & inline Archive Appearance
      expect(find.text('View Codex Introduction'), findsNothing);
      expect(find.text('Archive Appearance'), findsNothing);

      // Edit display name dialog
      await tester.tap(find.byTooltip('Edit display name'));
      await tester.pumpAndSettle();
      expect(find.text('EDIT SEEKER NAME'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Kael_Prime');
      await tester.tap(find.text('Save Name'));
      await tester.pumpAndSettle();
      expect(find.text('Display name updated to Kael_Prime'), findsOneWidget);

      // Navigate into Settings and verify Archive Appearance + Council GitHub Config
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SanctumSettingsScreen), findsOneWidget);
      expect(find.text('Archive Appearance'), findsOneWidget);
      expect(find.text('Reader Typography'), findsOneWidget);
      expect(find.text('GitHub Relic Repository Config'), findsOneWidget);

      await tester.tap(find.text('‹ Sanctum'));
      await tester.pumpAndSettle();
      expect(find.byType(SanctumSettingsScreen), findsNothing);
    },
  );

  testWidgets(
    'CouncilScreen opens full ReaderScreen when pressing a pending story and toggles Review controls',
    (tester) async {
      final pendingStory = Artifact(
        id: 'pending_rich',
        title: 'The Crimson Pendulum',
        description: 'Submitted anomaly awaiting Council review.',
        anomalyClass: AnomalyClass.cursed,
        historicalOrigin: '1920s Vienna',
        discovererPerspective: 'First-hand',
        adventurerRecoveryNote: 'Recovered from clockmaker cellar.',
        clairvoyanceName: 'Scribe_Pendulum',
        chapterContent:
            '[color=#D2A94C][fx=glow]Swinging above the floor.[/fx][/color]',
        sectionOrder: const [
          ArtifactSection.chapter,
          ArtifactSection.description,
          ArtifactSection.recovery,
          ArtifactSection.illustration,
        ],
        authorId: 'u_scribe',
        status: ArtifactStatus.pending,
        updatedAt: DateTime(2026),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_admin',
                  displayName: 'Overseer',
                  email: 'overseer@codex.org',
                  role: UserRole.admin,
                  createdAt: DateTime(2026),
                ),
              ),
            ),
            pendingArtifactsProvider.overrideWith(
              (ref) => Stream.value([pendingStory]),
            ),
            approvedArtifactsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const CouncilScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tapping Review expands moderation controls
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      expect(find.text('Official artifact number'), findsOneWidget);
      expect(find.text('Approve'), findsOneWidget);

      // Tapping the story opens ReaderScreen so Admin can experience the full submission
      await tester.tap(find.text('The Crimson Pendulum'));
      await tester.pumpAndSettle();

      expect(find.byType(ReaderScreen), findsOneWidget);
      expect(find.text('‹ Council'), findsOneWidget);
      expect(find.text('Pending review'), findsOneWidget);
      expect(find.text('Swinging above the floor.'), findsOneWidget);
      expect(find.text('LOG DESCRIPTION'), findsOneWidget);
      expect(find.text('ADVENTURER RECOVERY LOG'), findsOneWidget);
      expect(find.text('Rate this chapter'), findsNothing);

      await tester.tap(find.text('‹ Council'));
      await tester.pumpAndSettle();
      expect(find.byType(ReaderScreen), findsNothing);
      expect(find.text("PUPPETEER'S COUNCIL"), findsOneWidget);
    },
  );

  testWidgets(
    'CouncilScreen surfaces pending stream errors with Retry instead of showing Pending (0)',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_admin',
                  displayName: 'Overseer',
                  email: 'overseer@codex.org',
                  role: UserRole.admin,
                  createdAt: DateTime(2026),
                ),
              ),
            ),
            pendingArtifactsProvider.overrideWith(
              (ref) => Stream.error(StateError('permission-denied')),
            ),
            approvedArtifactsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const CouncilScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Unable to load Council queue:'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('↻ Refresh'), findsOneWidget);
      expect(find.text('No pending submissions.'), findsNothing);
    },
  );

  testWidgets(
    'CouncilScreen allows Admin to retract, reject, or permanently delete published approved artifacts',
    (tester) async {
      final fakeFirestore = _FakeCouncilFirestoreService();
      final approvedStory = Artifact(
        id: 'approved_test',
        artifactNumber: 1111,
        title: 'Published Test Log',
        anomalyClass: AnomalyClass.harmless,
        historicalOrigin: 'First Age',
        discovererPerspective: 'Witness',
        adventurerRecoveryNote: 'Catalogued.',
        clairvoyanceName: 'Scribe_One',
        chapterContent: 'Approved chronicle body.',
        authorId: 'u_scribe',
        status: ArtifactStatus.approved,
        isOfficialCanon: true,
        updatedAt: DateTime(2026),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            firestoreServiceProvider.overrideWith((ref) => fakeFirestore),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_admin',
                  displayName: 'Overseer',
                  email: 'overseer@codex.org',
                  role: UserRole.admin,
                  createdAt: DateTime(2026),
                ),
              ),
            ),
            pendingArtifactsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
            approvedArtifactsProvider.overrideWith(
              (ref) => Stream.value([approvedStory]),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const CouncilScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Published (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Published Test Log'), findsOneWidget);

      await tester.tap(find.text('Retract'));
      await tester.pumpAndSettle();
      expect(find.text('Return to Pending'), findsOneWidget);
      expect(find.text('Reject'), findsOneWidget);
      expect(find.text('Delete permanently'), findsOneWidget);

      await tester.tap(find.text('Return to Pending'));
      await tester.pumpAndSettle();
      expect(fakeFirestore.retractedIds, ['approved_test']);
      expect(find.text('Retracted to pending queue'), findsOneWidget);

      await tester.tap(find.text('Retract'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();
      expect(fakeFirestore.rejectedIds, ['approved_test']);

      await tester.tap(find.text('Retract'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete permanently'));
      await tester.pumpAndSettle();
      expect(find.text('Delete published artifact?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(fakeFirestore.deletedIds, ['approved_test']);
    },
  );

  testWidgets(
    'CouncilScreen auto-increments official artifact numbers from 0001 and reserves 0000 for important lore',
    (tester) async {
      final fakeFirestore = _FakeCouncilFirestoreService();
      final existingPublished = Artifact(
        id: 'pub_1',
        artifactNumber: 1,
        title: 'First Published Log',
        anomalyClass: AnomalyClass.harmless,
        historicalOrigin: 'First Age',
        discovererPerspective: 'Witness',
        adventurerRecoveryNote: 'Catalogued.',
        clairvoyanceName: 'Scribe_One',
        chapterContent: 'Approved body.',
        authorId: 'u_scribe',
        status: ArtifactStatus.approved,
        updatedAt: DateTime(2026),
      );
      final pendingLog = Artifact(
        id: 'pend_2',
        title: 'Dracula Tome',
        anomalyClass: AnomalyClass.beneficial,
        historicalOrigin: 'Modern Era',
        discovererPerspective: 'Witness',
        adventurerRecoveryNote: 'Recovered.',
        clairvoyanceName: 'Scribe_Two',
        chapterContent: 'Nightmare entry.',
        authorId: 'u_scribe',
        status: ArtifactStatus.pending,
        updatedAt: DateTime(2026),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            firestoreServiceProvider.overrideWith((ref) => fakeFirestore),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_admin',
                  displayName: 'Overseer',
                  email: 'overseer@codex.org',
                  role: UserRole.admin,
                  createdAt: DateTime(2026),
                ),
              ),
            ),
            pendingArtifactsProvider.overrideWith(
              (ref) => Stream.value([pendingLog]),
            ),
            approvedArtifactsProvider.overrideWith(
              (ref) => Stream.value([existingPublished]),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const CouncilScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();

      // Next incremental number skips already-published [0001] -> pre-fills 0002
      final numberField = tester.widget<TextField>(find.byType(TextField));
      expect(numberField.controller!.text, '0002');

      // Typing 0000 without Reserve toggle blocks accidental use
      await tester.enterText(find.byType(TextField), '0000');
      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('0000 is reserved for important lore logs'),
        findsOneWidget,
      );
      expect(fakeFirestore.approvedNumbers, isEmpty);

      // Tapping Reserve 0000 (Lore) assigns 0000 and approves cleanly
      await tester.tap(find.text('Reserve 0000 (Lore)'));
      await tester.pumpAndSettle();
      expect(find.text('Important Lore [0000] ✓'), findsOneWidget);
      expect(numberField.controller!.text, '0000');

      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      expect(fakeFirestore.approvedNumbers, [0]);
      expect(fakeFirestore.approvedCanonFlags, [true]);
    },
  );

  testWidgets(
    'CouncilScreen & StudioWizardScreen support Realm, Group of Interest, and Entities with 0001 increment, 0000 reserve, and retraction',
    (tester) async {
      final fakeFirestore = _FakeCouncilFirestoreService();
      final pendingRealm = LoreEntry(
        id: 'pend_rlm',
        division: ArchiveDivision.realms,
        entryCode: 'PENDING',
        title: 'The Whispering Steppe',
        classification: 'Fractured',
        originOrDomain: 'Outer Rim',
        summary: 'A windswept threshold.',
        dossierContent: 'Full realm dossier.',
        status: ArtifactStatus.pending,
        updatedAt: DateTime(2026),
      );
      final publishedRealm = LoreEntry(
        id: 'pub_rlm_1',
        division: ArchiveDivision.realms,
        entryNumber: 1,
        entryCode: 'RLM-0001',
        title: 'Ashen Horizon',
        classification: 'Stable',
        originOrDomain: 'Core Layer',
        summary: 'Stabilized meridian.',
        dossierContent: 'Published realm body.',
        status: ArtifactStatus.approved,
        updatedAt: DateTime(2026),
      );
      final pendingGoi = LoreEntry(
        id: 'pend_goi',
        division: ArchiveDivision.groupsOfInterest,
        entryCode: 'PENDING',
        title: 'The Salt Archivists',
        classification: 'Allied',
        originOrDomain: 'Mediterranean',
        summary: 'Allied beacon order.',
        dossierContent: 'GOI dossier body.',
        status: ArtifactStatus.pending,
        updatedAt: DateTime(2026),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            firestoreServiceProvider.overrideWith((ref) => fakeFirestore),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_admin',
                  displayName: 'Overseer',
                  email: 'overseer@codex.org',
                  role: UserRole.admin,
                  createdAt: DateTime(2026),
                ),
              ),
            ),
            pendingArtifactsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
            approvedArtifactsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
            pendingLoreEntriesProvider(ArchiveDivision.realms).overrideWith(
              (ref) => Stream.value([pendingRealm]),
            ),
            liveApprovedLoreEntriesProvider(ArchiveDivision.realms)
                .overrideWith((ref) => Stream.value([publishedRealm])),
            pendingLoreEntriesProvider(ArchiveDivision.groupsOfInterest)
                .overrideWith((ref) => Stream.value([pendingGoi])),
            liveApprovedLoreEntriesProvider(ArchiveDivision.groupsOfInterest)
                .overrideWith((ref) => Stream.value(const [])),
            pendingLoreEntriesProvider(ArchiveDivision.entities).overrideWith(
              (ref) => Stream.value(const []),
            ),
            liveApprovedLoreEntriesProvider(ArchiveDivision.entities)
                .overrideWith((ref) => Stream.value(const [])),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const CouncilScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Realm division -> pre-fills next incremental number 0002 (RLM-0002)
      await tester.tap(find.textContaining('❖ Realm'));
      await tester.pumpAndSettle();
      expect(find.text('The Whispering Steppe'), findsOneWidget);

      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      final realmField = tester.widget<TextField>(find.byType(TextField));
      expect(realmField.controller!.text, '0002');

      // Reserve 0000 for important Realm lore log and approve as RLM-0000
      await tester.tap(find.text('Reserve 0000 (Lore)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      expect(fakeFirestore.approvedLoreCodes, ['RLM-0000']);

      // Published tab supports retracting approved Realm back to Pending
      await tester.tap(find.text('Published (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retract'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Return to Pending'));
      await tester.pumpAndSettle();
      expect(fakeFirestore.retractedLoreIds, [(ArchiveDivision.realms, 'pub_rlm_1')]);

      // Group of Interest with 0 published starts increment at 0001
      await tester.tap(find.textContaining('⚐ Group of Interest'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      final goiField = tester.widget<TextField>(find.byType(TextField));
      expect(goiField.controller!.text, '0001');
      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      expect(fakeFirestore.approvedLoreCodes, ['RLM-0000', 'GOI-0001']);
    },
  );

  testWidgets(
    'StudioWizardScreen switches to Entities division and submits a LoreEntry for Council review',
    (tester) async {
      final fakeFirestore = _FakeCouncilFirestoreService();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            firestoreServiceProvider.overrideWith((ref) => fakeFirestore),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_scribe',
                  displayName: 'Archivist_Scribe',
                  email: 'scribe@codex.org',
                  role: UserRole.author,
                  createdAt: DateTime(2026),
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const StudioWizardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('◈ Entities'));
      await tester.pumpAndSettle();

      expect(find.text('Entities title'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter entities name...'),
        'The Veil-Walker',
      );
      final elChip = find.text('Elusive');
      await tester.ensureVisible(elChip);
      await tester.pumpAndSettle();
      await tester.tap(elChip);
      await tester.pumpAndSettle();
      final originField = find.widgetWithText(
        TextField,
        'Enter observed domain...',
      );
      await tester.ensureVisible(originField);
      await tester.enterText(originField, 'Ash Corridors');
      final summaryField = find.widgetWithText(
        TextField,
        'Concise summary shown in the Archive index…',
      );
      await tester.ensureVisible(summaryField);
      await tester.enterText(summaryField, 'Silent silhouette seen near vaults.');

      final composerField = find.descendant(
        of: find.byType(ChapterComposer),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(composerField);
      await tester.enterText(composerField, 'Witnessed walking past Layer IV.');

      final submitBtn = find.text('Submit for review');
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(fakeFirestore.savedLoreSubmissions, hasLength(1));
      final saved = fakeFirestore.savedLoreSubmissions.single;
      expect(saved.division, ArchiveDivision.entities);
      expect(saved.title, 'The Veil-Walker');
      expect(saved.classification, 'Elusive');
      expect(saved.originOrDomain, 'Ash Corridors');
      expect(saved.status, ArtifactStatus.pending);
    },
  );

  testWidgets(
    'Authors can edit published logs with separate plain-text Memorandum boxes routed through Council and shown as distinct boxes to readers',
    (tester) async {
      final fakeFirestore = _FakeCouncilFirestoreService();
      final publishedArtifact = Artifact(
        id: 'pub_art_memo',
        artifactNumber: 1,
        title: 'Clockwork Compendium',
        description: 'Initial brass gear manual.',
        anomalyClass: AnomalyClass.beneficial,
        historicalOrigin: 'Athens',
        discovererPerspective: 'Witness',
        adventurerRecoveryNote: 'Recovered dry.',
        clairvoyanceName: 'Scribe_Author',
        chapterContent: 'Original chronicle.',
        authorId: 'u_author',
        status: ArtifactStatus.approved,
        isOfficialCanon: true,
        updatedAt: DateTime(2026),
      );
      final publishedRealm = LoreEntry(
        id: 'pub_rlm_memo',
        division: ArchiveDivision.realms,
        entryNumber: 1,
        entryCode: 'RLM-0001',
        title: 'Veiled Steppe',
        classification: 'Stable',
        originOrDomain: 'Layer II',
        summary: 'Open plateau.',
        dossierContent: 'Base survey.',
        memorandums: const [
          'Agent Vesper Interview: Witnesses observed dawn mirages.',
          'The Sages Research Update: Containment perimeter expanded.',
        ],
        authorId: 'u_author',
        status: ArtifactStatus.approved,
        updatedAt: DateTime(2026),
      );

      // 1. TranscribeScreen allows editing published logs & stages pending revision
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('scope_transcribe_rev'),
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            firestoreServiceProvider.overrideWith((ref) => fakeFirestore),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_author',
                  displayName: 'Scribe_Author',
                  email: 'author@codex.org',
                  role: UserRole.author,
                  createdAt: DateTime(2026),
                ),
              ),
            ),
            authorSubmissionsProvider.overrideWith(
              (ref) => Stream.value([publishedArtifact]),
            ),
            authorLoreSubmissionsProvider(ArchiveDivision.realms).overrideWith(
              (ref) => Stream.value([publishedRealm]),
            ),
            authorLoreSubmissionsProvider(ArchiveDivision.groupsOfInterest)
                .overrideWith((ref) => Stream.value(const [])),
            authorLoreSubmissionsProvider(ArchiveDivision.entities).overrideWith(
              (ref) => Stream.value(const []),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const Scaffold(body: TranscribeScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Edit button visible for both Published Artifact and Published Realm
      expect(find.text('Edit'), findsNWidgets(2));
      await tester.tap(find.text('Edit').first);
      await tester.pumpAndSettle();

      expect(find.text('SUBMIT REVISION'), findsOneWidget);
      expect(find.text('Save draft'), findsNothing);

      // Add two separate plain-text Memorandum boxes
      final addMemoBtn = find.text('＋ Add Memorandum');
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(addMemoBtn);
      await tester.pumpAndSettle();
      await tester.tap(addMemoBtn);
      await tester.pumpAndSettle();
      await tester.tap(addMemoBtn);
      await tester.pumpAndSettle();

      expect(find.text('MEMORANDUM 01'), findsOneWidget);
      expect(find.text('MEMORANDUM 02'), findsOneWidget);

      final memoHint =
          'Enter agent report, interview transcript, The Sages research update, or status note…';
      final memoFields = find.widgetWithText(TextField, memoHint);
      await tester.ensureVisible(memoFields.at(0));
      await tester.enterText(
        memoFields.at(0),
        'Agent Interview: Keeper heard ticking at midnight.',
      );
      await tester.ensureVisible(memoFields.at(1));
      await tester.enterText(
        memoFields.at(1),
        'The Sages Research: Extended scope to surrounding ruins.',
      );

      final submitRevBtn = find.text('Submit revision for review');
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(submitRevBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitRevBtn);
      await tester.pumpAndSettle();

      expect(fakeFirestore.submittedArtifactRevisions, hasLength(1));
      final revArt = fakeFirestore.submittedArtifactRevisions.single;
      expect(revArt.status, ArtifactStatus.approved);
      expect(revArt.memorandums, [
        'Agent Interview: Keeper heard ticking at midnight.',
        'The Sages Research: Extended scope to surrounding ruins.',
      ]);

      // 2. CouncilScreen previews and rejects/approves the staged revision,
      // and ReaderScreen / LoreEntryDetailScreen render each memorandum in its own box.
      final stagedArtifact = publishedArtifact.copyWith(
        hasPendingRevision: true,
        pendingRevision: revArt.toRevisionPayload(),
      );
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('scope_council_rev'),
          overrides: [
            firebaseReadyProvider.overrideWith((ref) => false),
            firestoreServiceProvider.overrideWith((ref) => fakeFirestore),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(
                AppUser(
                  uid: 'u_admin',
                  displayName: 'Overseer',
                  email: 'overseer@codex.org',
                  role: UserRole.admin,
                  createdAt: DateTime(2026),
                ),
              ),
            ),
            pendingArtifactsProvider.overrideWith(
              (ref) => Stream.value([stagedArtifact]),
            ),
            approvedArtifactsProvider.overrideWith(
              (ref) => Stream.value([publishedArtifact]),
            ),
          ],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: const CouncilScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Revision · [0001]'), findsOneWidget);
      await tester.tap(find.text('Clockwork Compendium'));
      await tester.pumpAndSettle();

      expect(find.byType(ReaderScreen), findsOneWidget);
      expect(find.text('MEMORANDUMS'), findsOneWidget);
      expect(find.text('MEMORANDUM 01'), findsOneWidget);
      expect(find.text('MEMORANDUM 02'), findsOneWidget);
      expect(
        find.text('Agent Interview: Keeper heard ticking at midnight.'),
        findsOneWidget,
      );
      expect(
        find.text('The Sages Research: Extended scope to surrounding ruins.'),
        findsOneWidget,
      );

      await tester.tap(find.text('‹ Council'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      final rejectBtn = find.text('Reject');
      await tester.ensureVisible(rejectBtn);
      await tester.pumpAndSettle();
      await tester.tap(rejectBtn);
      await tester.pumpAndSettle();
      expect(fakeFirestore.rejectedArtifactRevisionIds, ['pub_art_memo']);

      // 3. LoreEntryDetailScreen also renders Memorandums as distinct boxes
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('scope_lore_memo_detail'),
          overrides: [firebaseReadyProvider.overrideWith((ref) => false)],
          child: MaterialApp(
            theme: CodexTheme.build(CodexThemeMode.dark),
            home: LoreEntryDetailScreen(entry: publishedRealm),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('MEMORANDUMS'), findsOneWidget);
      expect(find.text('MEMORANDUM 01'), findsOneWidget);
      expect(find.text('MEMORANDUM 02'), findsOneWidget);
    },
  );
}

class _FakeCouncilFirestoreService implements FirestoreService {
  final List<String> retractedIds = [];
  final List<String> rejectedIds = [];
  final List<String> deletedIds = [];
  final List<int> approvedNumbers = [];
  final List<bool> approvedCanonFlags = [];
  final List<String> approvedLoreCodes = [];
  final List<(ArchiveDivision, String)> retractedLoreIds = [];
  final List<LoreEntry> savedLoreSubmissions = [];
  final List<Artifact> submittedArtifactRevisions = [];
  final List<String> rejectedArtifactRevisionIds = [];

  @override
  Future<void> submitPublishedArtifactRevision(Artifact revised) async {
    submittedArtifactRevisions.add(revised);
  }

  @override
  Future<void> rejectArtifactRevision(String artifactId) async {
    rejectedArtifactRevisionIds.add(artifactId);
  }

  @override
  Future<String> saveLoreSubmission(LoreEntry entry) async {
    savedLoreSubmissions.add(entry);
    return 'saved_lore_1';
  }

  @override
  Future<void> approveArtifact({
    required Artifact artifact,
    required int artifactNumber,
    required bool isOfficialCanon,
    String? committedRawUrl,
  }) async {
    approvedNumbers.add(artifactNumber);
    approvedCanonFlags.add(isOfficialCanon);
  }

  @override
  Future<void> approveLoreEntry({
    required LoreEntry entry,
    required int entryNumber,
    required bool isOfficialCanon,
  }) async {
    approvedLoreCodes.add(entry.division.formatNumberCode(entryNumber));
  }

  @override
  Future<void> retractLoreEntry(ArchiveDivision division, String entryId) async {
    retractedLoreIds.add((division, entryId));
  }

  @override
  Future<void> retractArtifact(String artifactId) async {
    retractedIds.add(artifactId);
  }

  @override
  Future<void> rejectArtifact(String artifactId) async {
    rejectedIds.add(artifactId);
  }

  @override
  Future<void> deleteArtifact(String artifactId) async {
    deletedIds.add(artifactId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
