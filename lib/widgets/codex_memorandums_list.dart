import 'package:material_ui/material_ui.dart';
import '../core/theme/codex_theme.dart';
import '../core/theme/codex_tokens.dart';
import 'codex_ambient_shell.dart';

/// Displays published plain-text memorandums as individual bordered boxes.
class CodexMemorandumsList extends StatelessWidget {
  const CodexMemorandumsList({
    super.key,
    required this.memorandums,
    required this.accentColor,
  });

  final List<String> memorandums;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final nonEmpty = memorandums
        .map((m) => m.trim())
        .where((m) => m.isNotEmpty)
        .toList();
    if (nonEmpty.isEmpty) return const SizedBox.shrink();

    final p = context.codex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(
          'MEMORANDUMS',
          style: CodexTypography.artifactId(p.accent),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < nonEmpty.length; i++) ...[
          CodexSectionCard(
            padding: const EdgeInsets.all(14),
            glowColor: accentColor,
            borderColor: accentColor.withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MEMORANDUM ${(i + 1).toString().padLeft(2, '0')}',
                  style: CodexTypography.badge(p.accent),
                ),
                const SizedBox(height: 6),
                Text(
                  nonEmpty[i],
                  style: CodexTypography.body(p.textPrimary),
                ),
              ],
            ),
          ),
          if (i < nonEmpty.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}
