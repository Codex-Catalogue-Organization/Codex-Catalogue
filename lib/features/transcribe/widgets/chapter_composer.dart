import 'package:material_ui/material_ui.dart';
import '../../../core/markup/codex_markup.dart';
import '../../../core/markup/codex_markup_controller.dart';
import '../../../core/theme/codex_theme.dart';
import '../../../core/theme/codex_tokens.dart';
import '../../../widgets/codex_ambient_shell.dart';
import '../../../widgets/codex_components.dart';
import '../../../widgets/codex_rich_text.dart';
import 'codex_log_picker_sheet.dart';

class ChapterComposer extends StatefulWidget {
  const ChapterComposer({
    super.key,
    required this.controller,
    this.baseFontSize = 17.0,
  });

  final CodexMarkupEditingController controller;
  final double baseFontSize;

  @override
  State<ChapterComposer> createState() => _ChapterComposerState();
}

class _ChapterComposerState extends State<ChapterComposer> {
  static const _defaultTagSentinel = '_default';
  bool _previewMode = false;

  Future<void> _pickColor() async {
    final val = widget.controller.value;
    final enclosingColor = CodexMarkup.findEnclosingTag(val, 'color');
    final initialColor = enclosingColor == null
        ? null
        : CodexMarkup.tryParseColor(enclosingColor.value);
    final enclosingFont = CodexMarkup.findEnclosingTag(val, 'font');
    final enclosingSize = CodexMarkup.findEnclosingTag(val, 'size');

    final result = await showDialog<({Color? color})>(
      context: context,
      builder: (_) => _ColorPickerDialog(
        initialColor: initialColor ?? context.codex.accent,
        previewFont: enclosingFont == null
            ? null
            : CodexFontFamily.fromTag(enclosingFont.value),
        previewScale: enclosingSize == null
            ? null
            : CodexTextScale.fromTag(enclosingSize.value),
        baseFontSize: widget.baseFontSize,
      ),
    );
    if (result == null || !mounted) return;

    final tagValue =
        result.color == null ? null : CodexMarkup.formatColorHex(result.color!);
    widget.controller.applyExclusiveTag(tagName: 'color', tagValue: tagValue);
  }

  Future<void> _pickEffects() async {
    final val = widget.controller.value;
    final initialEffects = CodexMarkup.activeEffectsAtSelection(val);
    final enclosingFont = CodexMarkup.findEnclosingTag(val, 'font');
    final enclosingSize = CodexMarkup.findEnclosingTag(val, 'size');
    final enclosingColor = CodexMarkup.findEnclosingTag(val, 'color');

    final picked = await showDialog<Set<CodexTextEffect>>(
      context: context,
      builder: (_) => _EffectsPickerDialog(
        initialEffects: initialEffects,
        previewFont: enclosingFont == null
            ? null
            : CodexFontFamily.fromTag(enclosingFont.value),
        previewScale: enclosingSize == null
            ? null
            : CodexTextScale.fromTag(enclosingSize.value),
        previewColor: enclosingColor == null
            ? null
            : CodexMarkup.tryParseColor(enclosingColor.value),
        baseFontSize: widget.baseFontSize,
      ),
    );
    if (picked == null || !mounted) return;

    final tagValue = picked.isEmpty
        ? null
        : picked.map((e) => e.tagValue).join(',');
    widget.controller.applyExclusiveTag(tagName: 'fx', tagValue: tagValue);
  }

  Future<void> _insertLogLink() async {
    final picked = await showCodexLogPickerSheet(context);
    if (picked == null || !mounted) return;
    final divKey = picked.division.firestoreCollection ?? 'artifacts';
    widget.controller.wrapSelection(
      openTag: '[link=$divKey:${picked.id}]',
      closeTag: '[/link]',
      placeholder: picked.title,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.codex;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Discoverer POV chapter',
                style: CodexTypography.chip(p.textMuted),
              ),
            ),
            CodexIconPillButton(
              label: 'Write',
              active: !_previewMode,
              onTap: () => setState(() => _previewMode = false),
            ),
            const SizedBox(width: 6),
            CodexIconPillButton(
              label: 'Preview',
              active: _previewMode,
              onTap: () => setState(() => _previewMode = true),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (!_previewMode) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _ToolbarMenuPill<String>(
                  label: 'Font',
                  items: [
                    PopupMenuItem(
                      value: _defaultTagSentinel,
                      child: Text(
                        'Default (Reset)',
                        style: CodexTypography.body(p.textMuted),
                      ),
                    ),
                    for (final f in CodexFontFamily.values)
                      PopupMenuItem(
                        value: f.tagValue,
                        child: Text(
                          f.label,
                          style: f.toTextStyle(p.textPrimary, fontSize: 15),
                        ),
                      ),
                  ],
                  onSelected: (v) => widget.controller.applyExclusiveTag(
                    tagName: 'font',
                    tagValue: v == _defaultTagSentinel ? null : v,
                  ),
                ),
                const SizedBox(width: 6),
                _ToolbarMenuPill<String>(
                  label: 'Size',
                  items: [
                    PopupMenuItem(
                      value: _defaultTagSentinel,
                      child: Text(
                        'Default (Reset)',
                        style: CodexTypography.body(p.textMuted),
                      ),
                    ),
                    for (final s in CodexTextScale.values)
                      PopupMenuItem(
                        value: s.tagValue,
                        child: Text(
                          s.label,
                          style: CodexTypography.body(p.textPrimary),
                        ),
                      ),
                  ],
                  onSelected: (v) => widget.controller.applyExclusiveTag(
                    tagName: 'size',
                    tagValue: v == _defaultTagSentinel ? null : v,
                  ),
                ),
                const SizedBox(width: 6),
                CodexIconPillButton(
                  label: '🎨 Color',
                  onTap: _pickColor,
                ),
                const SizedBox(width: 6),
                CodexIconPillButton(
                  label: '✦ Effects',
                  onTap: _pickEffects,
                ),
                const SizedBox(width: 6),
                CodexIconPillButton(
                  label: '🔗 Link Log',
                  onTap: _insertLogLink,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: widget.controller,
            maxLines: 10,
            style: CodexTypography.textArea(p.textPrimary),
            decoration: const InputDecoration(
              hintText:
                  'Write in the first person, as the discoverer… Highlight any phrase to apply Font, Size, stacked Effects, or Link Log.',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tip: One Font and Size apply per phrase; multiple Effects can stack together on any Font or Size.',
            style: CodexTypography.metadata(p.textMuted),
          ),
        ] else
          CodexSectionCard(
            padding: const EdgeInsets.all(14),
            child: widget.controller.text.trim().isEmpty
                ? Text(
                    'Nothing transcribed yet. Switch to Write to compose your chapter.',
                    style: CodexTypography.body(p.textMuted),
                  )
                : CodexRichText(
                    content: widget.controller.text,
                    baseFontSize: widget.baseFontSize,
                    onLinkTap: (link) => showCodexToast(
                      context,
                      'Links to ${link.division.label} (${link.entryId})',
                    ),
                  ),
          ),
      ],
    );
  }
}

class _ColorPickerDialog extends StatefulWidget {
  const _ColorPickerDialog({
    required this.initialColor,
    required this.previewFont,
    required this.previewScale,
    required this.baseFontSize,
  });

  final Color initialColor;
  final CodexFontFamily? previewFont;
  final CodexTextScale? previewScale;
  final double baseFontSize;

  @override
  State<_ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<_ColorPickerDialog> {
  late Color _color = widget.initialColor;
  late final TextEditingController _hexCtrl = TextEditingController(
    text: CodexMarkup.formatColorHex(widget.initialColor),
  );

  @override
  void dispose() {
    _hexCtrl.dispose();
    super.dispose();
  }

  void _setColor(Color next, {bool updateHex = true}) {
    setState(() {
      _color = next;
      if (updateHex) _hexCtrl.text = CodexMarkup.formatColorHex(next);
    });
  }

  int _chan(double unit) => (unit * 255).round().clamp(0, 255);

  String _buildPreviewMarkup() {
    var inner = 'Painted arcane ink';
    if (widget.previewScale != null) {
      inner = '[size=${widget.previewScale!.tagValue}]$inner[/size]';
    }
    if (widget.previewFont != null) {
      inner = '[font=${widget.previewFont!.tagValue}]$inner[/font]';
    }
    final hex = CodexMarkup.formatColorHex(_color);
    return '[color=$hex]$inner[/color]';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    final r = _chan(_color.r);
    final g = _chan(_color.g);
    final b = _chan(_color.b);
    final activeHex = CodexMarkup.formatColorHex(_color);

    return Dialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'PAINT TEXT COLOR',
                style: CodexTypography.dossierTitle(p.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                'Pick a Codex swatch or tune custom RGB / Hex ink.',
                style: CodexTypography.metadata(p.textMuted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in CodexMarkup.namedColors)
                    _ColorSwatchChip(
                      label: entry.name,
                      color: entry.color,
                      selected:
                          CodexMarkup.formatColorHex(entry.color) == activeHex,
                      onTap: () => _setColor(entry.color),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _RgbSliderRow(
                label: 'R',
                value: r,
                activeColor: const Color(0xFFD0604A),
                onChanged: (v) => _setColor(Color.fromARGB(255, v, g, b)),
              ),
              _RgbSliderRow(
                label: 'G',
                value: g,
                activeColor: const Color(0xFF6FAE7A),
                onChanged: (v) => _setColor(Color.fromARGB(255, r, v, b)),
              ),
              _RgbSliderRow(
                label: 'B',
                value: b,
                activeColor: const Color(0xFF7FA3C7),
                onChanged: (v) => _setColor(Color.fromARGB(255, r, g, v)),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _color,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: p.border),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _hexCtrl,
                      style: CodexTypography.body(p.textPrimary),
                      decoration: const InputDecoration(hintText: '#RRGGBB'),
                      onChanged: (raw) {
                        final parsed = CodexMarkup.tryParseColor(raw);
                        if (parsed != null) _setColor(parsed, updateHex: false);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              CodexSectionCard(
                padding: const EdgeInsets.all(12),
                child: CodexRichText(
                  content: _buildPreviewMarkup(),
                  baseFontSize: widget.baseFontSize,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: CodexButton(
                      label: 'Reset',
                      filled: false,
                      mutedOutline: true,
                      onTap: () => Navigator.of(context).pop((color: null)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: CodexButton(
                      label: 'Apply Color',
                      onTap: () => Navigator.of(context).pop((color: _color)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorSwatchChip extends StatelessWidget {
  const _ColorSwatchChip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CodexChip(
      label: label,
      selected: selected,
      dotColor: color,
      onTap: onTap,
    );
  }
}

class _RgbSliderRow extends StatelessWidget {
  const _RgbSliderRow({
    required this.label,
    required this.value,
    required this.activeColor,
    required this.onChanged,
  });

  final String label;
  final int value;
  final Color activeColor;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    return Row(
      children: [
        SizedBox(
          width: 18,
          child: Text(label, style: CodexTypography.chip(p.textMuted)),
        ),
        Expanded(
          child: Slider(
            value: value.toDouble(),
            min: 0,
            max: 255,
            activeColor: activeColor,
            onChanged: (d) => onChanged(d.round()),
          ),
        ),
        SizedBox(
          width: 30,
          child: Text(
            '$value',
            textAlign: TextAlign.right,
            style: CodexTypography.metadata(p.textMuted),
          ),
        ),
      ],
    );
  }
}

class _EffectsPickerDialog extends StatefulWidget {
  const _EffectsPickerDialog({
    required this.initialEffects,
    required this.previewFont,
    required this.previewScale,
    required this.previewColor,
    required this.baseFontSize,
  });

  final Set<CodexTextEffect> initialEffects;
  final CodexFontFamily? previewFont;
  final CodexTextScale? previewScale;
  final Color? previewColor;
  final double baseFontSize;

  @override
  State<_EffectsPickerDialog> createState() => _EffectsPickerDialogState();
}

class _EffectsPickerDialogState extends State<_EffectsPickerDialog> {
  late final Set<CodexTextEffect> _selected = Set.of(widget.initialEffects);

  String _buildPreviewMarkup() {
    var inner = 'Sample arcane prose';
    if (widget.previewScale != null) {
      inner = '[size=${widget.previewScale!.tagValue}]$inner[/size]';
    }
    if (widget.previewFont != null) {
      inner = '[font=${widget.previewFont!.tagValue}]$inner[/font]';
    }
    if (widget.previewColor != null) {
      inner =
          '[color=${CodexMarkup.formatColorHex(widget.previewColor!)}]$inner[/color]';
    }
    if (_selected.isNotEmpty) {
      final fx = _selected.map((e) => e.tagValue).join(',');
      inner = '[fx=$fx]$inner[/fx]';
    }
    return inner;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    final staticEffects = CodexTextEffect.values.where((e) => e.isStatic);
    final dynamicEffects = CodexTextEffect.values.where((e) => !e.isStatic);

    return Dialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'STACK TEXT EFFECTS',
                style: CodexTypography.dossierTitle(p.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                'Combine static & dynamic effects on the selected phrase.',
                style: CodexTypography.metadata(p.textMuted),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'STATIC EFFECTS',
                        style: CodexTypography.artifactId(p.accent),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final fx in staticEffects)
                            CodexChip(
                              label: fx.label,
                              selected: _selected.contains(fx),
                              onTap: () => setState(() {
                                if (!_selected.remove(fx)) _selected.add(fx);
                              }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'DYNAMIC & CIPHER EFFECTS',
                        style: CodexTypography.artifactId(p.accent),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final fx in dynamicEffects)
                            CodexChip(
                              label: fx.label,
                              selected: _selected.contains(fx),
                              onTap: () => setState(() {
                                if (!_selected.remove(fx)) _selected.add(fx);
                              }),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              CodexSectionCard(
                padding: const EdgeInsets.all(12),
                child: CodexRichText(
                  content: _buildPreviewMarkup(),
                  baseFontSize: widget.baseFontSize,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: CodexButton(
                      label: 'Clear',
                      filled: false,
                      mutedOutline: true,
                      onTap: () => Navigator.of(context).pop(<CodexTextEffect>{}),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: CodexButton(
                      label: 'Apply Effects',
                      onTap: () => Navigator.of(context).pop(_selected),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolbarMenuPill<T> extends StatelessWidget {
  const _ToolbarMenuPill({
    required this.label,
    required this.items,
    required this.onSelected,
  });

  final String label;
  final List<PopupMenuEntry<T>> items;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    return PopupMenuButton<T>(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: p.border),
      ),
      onSelected: onSelected,
      itemBuilder: (_) => items,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: CodexTypography.body(p.textPrimary)),
            const SizedBox(width: 4),
            Icon(Icons.arrow_drop_down, size: 16, color: p.textMuted),
          ],
        ),
      ),
    );
  }
}
