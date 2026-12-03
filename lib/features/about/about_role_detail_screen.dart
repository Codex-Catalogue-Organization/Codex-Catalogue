import 'package:material_ui/material_ui.dart';

import '../../core/theme/codex_theme.dart';
import '../../core/theme/codex_tokens.dart';
import '../../widgets/codex_ambient_shell.dart';
import '../../widgets/codex_components.dart';
import 'about_role_data.dart';
import 'widgets/about_tarot_card.dart';

bool get _isWidgetTestBinding =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

/// Navigates to [AboutRoleDetailScreen] with a slow zoom-and-fade route
/// transition so the tarot card's SVG illustration expands seamlessly via Hero.
Future<void> openAboutRoleDetail(
  BuildContext context,
  AboutTarotRoleSpec role,
) {
  final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      transitionDuration: disableAnim
          ? Duration.zero
          : const Duration(milliseconds: 520),
      reverseTransitionDuration: disableAnim
          ? Duration.zero
          : const Duration(milliseconds: 400),
      pageBuilder: (_, _, _) => AboutRoleDetailScreen(role: role),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (disableAnim) return child;
        final fade = CurvedAnimation(
          parent: animation,
          curve: const Interval(0.15, 1.0, curve: Curves.easeOutCubic),
        );
        return FadeTransition(opacity: fade, child: child);
      },
    ),
  );
}

class AboutRoleDetailScreen extends StatefulWidget {
  const AboutRoleDetailScreen({super.key, required this.role});

  final AboutTarotRoleSpec role;

  @override
  State<AboutRoleDetailScreen> createState() => _AboutRoleDetailScreenState();
}

class _AboutRoleDetailScreenState extends State<AboutRoleDetailScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _auraCtrl;
  bool _animStarted = false;

  @override
  void initState() {
    super.initState();
    _auraCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_animStarted) return;
    _animStarted = true;
    final disableAnim =
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        _isWidgetTestBinding;
    if (disableAnim) {
      _auraCtrl.value = 0.65;
    } else {
      _auraCtrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _auraCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    final role = widget.role;
    final isDark = p.mode == CodexThemeMode.dark;
    final frameBorder = isDark
        ? const Color(0xFF5E4A26)
        : Color.lerp(p.border, p.accent, 0.4)!;

    return Scaffold(
      backgroundColor: p.background,
      body: CodexAmbientBackground(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        CodexIconPillButton(
                          label: '‹ About Us',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: p.pillSurface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: p.accent.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            'ARCANA ${role.numeral}',
                            style: CodexTypography.badge(p.accent).copyWith(
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Center(
                      child: AnimatedBuilder(
                        animation: _auraCtrl,
                        builder: (context, child) {
                          final wave = Curves.easeInOutSine.transform(
                            _auraCtrl.value,
                          );
                          final breatheScale = 1.0 + (wave * 0.025);
                          return Transform.scale(
                            scale: breatheScale,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                14,
                                16,
                                18,
                              ),
                              decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Color.lerp(
                                    frameBorder,
                                    p.accent,
                                    0.35 + (wave * 0.4),
                                  )!,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: p.accent.withValues(
                                      alpha: 0.14 + (wave * 0.12),
                                    ),
                                    blurRadius: 24 + (wave * 10),
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    role.numeral,
                                    style: CodexTypography.dossierTitle(
                                      p.accent,
                                    ).copyWith(fontSize: 13),
                                  ),
                                  const SizedBox(height: 10),
                                  Hero(
                                    tag: 'about_tarot_${role.id}',
                                    child: Material(
                                      type: MaterialType.transparency,
                                      child: AboutTarotIllustration(
                                        role: role,
                                        size: 240,
                                        motionProgress: 0.45 + (wave * 0.55),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    role.title,
                                    style: CodexTypography.screenTitle(
                                      p.textPrimary,
                                    ).copyWith(fontSize: 18),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      role.levelLabel,
                      textAlign: TextAlign.center,
                      style: CodexTypography.badge(p.accent).copyWith(
                        fontSize: 11,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      role.title,
                      textAlign: TextAlign.center,
                      style: CodexTypography.screenTitle(
                        p.textPrimary,
                      ).copyWith(fontSize: 26),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      role.tierSubtitle,
                      textAlign: TextAlign.center,
                      style: CodexTypography.body(p.textMuted),
                    ),
                    const SizedBox(height: 14),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: p.border),
                        ),
                        child: Text(
                          role.standingSummary,
                          style: CodexTypography.chip(p.accent),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    CodexSectionCard(
                      padding: const EdgeInsets.all(16),
                      glowColor: p.accent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Archival Calling',
                            style: CodexTypography.dossierTitle(p.accent),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            role.loreDescription,
                            style: CodexTypography.body(
                              p.textPrimary,
                            ).copyWith(height: 1.55),
                          ),
                          const SizedBox(height: 14),
                          Divider(color: p.border, height: 1),
                          const SizedBox(height: 12),
                          Text(
                            'THRESHOLD & AUTHORITY',
                            style: CodexTypography.badge(
                              p.accent,
                            ).copyWith(letterSpacing: 1.1),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            role.unlockRequirement,
                            style: CodexTypography.body(p.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    CodexSectionCard(
                      padding: const EdgeInsets.all(16),
                      showGlow: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Duties & Privileges',
                            style: CodexTypography.dossierTitle(p.textPrimary),
                          ),
                          const SizedBox(height: 10),
                          for (var i = 0; i < role.duties.length; i++) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '✦',
                                  style: CodexTypography.badge(p.accent),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    role.duties[i],
                                    style: CodexTypography.body(
                                      p.textPrimary,
                                    ).copyWith(height: 1.5),
                                  ),
                                ),
                              ],
                            ),
                            if (i < role.duties.length - 1)
                              const SizedBox(height: 8),
                          ],
                        ],
                      ),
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
