import 'package:material_ui/material_ui.dart';
import '../../../core/theme/codex_theme.dart';
import '../../../core/theme/codex_tokens.dart';
import '../../../widgets/codex_ambient_shell.dart';
import '../../../widgets/codex_components.dart';

/// Shared multi-box single plain-text Memorandum editor for Transcribe.
class MemorandumEditorSection extends StatelessWidget {
  const MemorandumEditorSection({
    super.key,
    required this.controllers,
    required this.onAdd,
    required this.onRemove,
  });

  final List<TextEditingController> controllers;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    return RepaintBoundary(
      child: CodexSectionCard(
        padding: const EdgeInsets.all(16),
        showGlow: false,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MEMORANDUMS',
                      style: CodexTypography.artifactId(p.accent),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Updates or extended scope from Agents, Interviews, The Sages research, or status — each box publishes separately.',
                      style: CodexTypography.metadata(p.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              CodexIconPillButton(
                label: '＋ Add Memorandum',
                active: true,
                onTap: onAdd,
              ),
            ],
          ),
          if (controllers.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (var i = 0; i < controllers.length; i++) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.surface.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'MEMORANDUM ${(i + 1).toString().padLeft(2, '0')}',
                          style: CodexTypography.chip(p.accent),
                        ),
                        IconButton(
                          tooltip: 'Remove memorandum ${i + 1}',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          iconSize: 16,
                          color: p.textMuted,
                          onPressed: () => onRemove(i),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: controllers[i],
                      maxLines: 4,
                      style: CodexTypography.body(p.textPrimary),
                      decoration: const InputDecoration(
                        hintText:
                            'Enter agent report, interview transcript, The Sages research update, or status note…',
                      ),
                    ),
                  ],
                ),
              ),
              if (i < controllers.length - 1) const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    ),
    );
  }
}
