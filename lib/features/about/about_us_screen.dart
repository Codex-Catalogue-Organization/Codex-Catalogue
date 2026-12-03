import 'package:material_ui/material_ui.dart';

import '../../core/theme/codex_theme.dart';
import '../../core/theme/codex_tokens.dart';
import 'about_role_data.dart';
import 'about_role_detail_screen.dart';
import 'widgets/about_tarot_card.dart';

/// Editorial lore overview and interactive tarot role hierarchy screen
/// implementing Figma frame `48 / Dashboard — About Us` (node `125:909`).
class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    final mutedCopy = p.mode == CodexThemeMode.dark
        ? const Color(0xFFB8AB8C)
        : p.textMuted;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: p.surface,
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            child: Text(
              'DASHBOARD  /  ABOUT US',
              style: CodexTypography.badge(p.accent).copyWith(
                fontSize: 10,
                height: 1.55,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _AboutIntroduction(p: p),
                const SizedBox(height: 20),
                _OurHistoryBlock(p: p),
                const SizedBox(height: 20),
                _OurGoalCard(p: p),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HierarchyIntroduction(p: p, mutedCopy: mutedCopy),
                for (final tier in kAboutHierarchyTiers) ...[
                  SizedBox(height: tier.centeredHeading ? 38 : 26),
                  _HierarchyTierSection(
                    tier: tier,
                    mutedCopy: mutedCopy,
                    onSelectRole: (role) => openAboutRoleDetail(context, role),
                  ),
                ],
              ],
            ),
          ),
          Container(
            color: p.surface,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              children: [
                Text(
                  'Codex Catalogue',
                  textAlign: TextAlign.center,
                  style: CodexTypography.dossierTitle(p.accent).copyWith(
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'The archive remembers.',
                  textAlign: TextAlign.center,
                  style: CodexTypography.metadata(mutedCopy).copyWith(
                    fontSize: 11,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutIntroduction extends StatelessWidget {
  const _AboutIntroduction({required this.p});

  final CodexPalette p;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'THE LIVING ARCHIVE',
          style: CodexTypography.badge(p.accent).copyWith(
            fontSize: 10,
            height: 1.55,
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'About Us',
          style: CodexTypography.screenTitle(p.textPrimary).copyWith(
            fontSize: 27,
            height: 1.55,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Codex Catalogue',
          style: CodexTypography.dossierTitle(p.accent).copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w400,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Every artifact has a story.\nEvery keeper has a purpose.',
          style: CodexTypography.body(p.textPrimary).copyWith(
            fontSize: 14,
            height: 1.55,
          ),
        ),
      ],
    );
  }
}

class _OurHistoryBlock extends StatelessWidget {
  const _OurHistoryBlock({required this.p});

  final CodexPalette p;

  @override
  Widget build(BuildContext context) {
    final bodyStyle = CodexTypography.body(p.textPrimary).copyWith(
      fontSize: 13,
      height: 1.55,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '01  /  Our history',
          style: CodexTypography.dossierTitle(p.textPrimary).copyWith(
            fontSize: 17,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Codex Catalogue began with a question: what should be remembered when an artifact’s story is almost lost? It grew into a shared archive of relics, discoveries, and the worlds they came from.',
          style: bodyStyle,
        ),
        const SizedBox(height: 8),
        Text(
          'From a seeker’s first discovery to the Council’s careful review, each entry adds another thread to a living record of the extraordinary.',
          style: bodyStyle,
        ),
      ],
    );
  }
}

class _OurGoalCard extends StatelessWidget {
  const _OurGoalCard({required this.p});

  final CodexPalette p;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Our goal',
            style: CodexTypography.dossierTitle(p.accent).copyWith(
              fontSize: 16,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Discover the unknown. Preserve its story. Share knowledge responsibly so that no relic, warning, or wonder is forgotten.',
            style: CodexTypography.body(p.textPrimary).copyWith(
              fontSize: 13,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

class _HierarchyIntroduction extends StatelessWidget {
  const _HierarchyIntroduction({required this.p, required this.mutedCopy});

  final CodexPalette p;
  final Color mutedCopy;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '02  /  Category',
          style: CodexTypography.dossierTitle(p.textPrimary).copyWith(
            fontSize: 17,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Hierarchy Role',
          style: CodexTypography.screenTitle(p.textPrimary).copyWith(
            fontSize: 23,
            height: 1.45,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Five levels. Many callings. One shared duty to the archive.',
          style: CodexTypography.body(mutedCopy).copyWith(
            fontSize: 13,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _HierarchyTierSection extends StatelessWidget {
  const _HierarchyTierSection({
    required this.tier,
    required this.mutedCopy,
    required this.onSelectRole,
  });

  final AboutHierarchyTier tier;
  final Color mutedCopy;
  final ValueChanged<AboutTarotRoleSpec> onSelectRole;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;

    return Column(
      crossAxisAlignment: tier.centeredHeading
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          tier.heading,
          textAlign: tier.centeredHeading ? TextAlign.center : TextAlign.start,
          style: CodexTypography.dossierTitle(p.accent).copyWith(
            fontSize: 11,
            height: 1.45,
          ),
        ),
        if (tier.subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            tier.subtitle!,
            style: CodexTypography.metadata(mutedCopy).copyWith(
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Center(
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              for (final role in tier.roles)
                AboutTarotCard(
                  role: role,
                  onTap: () => onSelectRole(role),
                ),
            ],
          ),
        ),
        if (tier.footerCaption != null) ...[
          const SizedBox(height: 12),
          Text(
            tier.footerCaption!,
            textAlign: TextAlign.center,
            style: CodexTypography.metadata(mutedCopy).copyWith(
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }
}
