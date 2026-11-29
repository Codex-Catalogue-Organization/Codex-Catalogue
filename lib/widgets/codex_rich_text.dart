import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import '../core/markup/codex_markup.dart';
import '../core/theme/codex_theme.dart';
import '../core/theme/codex_tokens.dart';

class CodexRichText extends StatefulWidget {
  const CodexRichText({
    super.key,
    required this.content,
    required this.baseFontSize,
    this.onLinkTap,
    this.paragraphSpacing = 12,
  });

  final String content;
  final double baseFontSize;
  final ValueChanged<CodexLogLink>? onLinkTap;
  final double paragraphSpacing;

  @override
  State<CodexRichText> createState() => _CodexRichTextState();
}

class _CodexRichTextState extends State<CodexRichText> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  TextStyle _resolveSegmentStyle(CodexStyledSegment seg, CodexPalette p) {
    final font = seg.font ?? CodexFontFamily.garamond;
    final scaledSize = widget.baseFontSize * (seg.scale?.factor ?? 1.0);
    final baseColor = seg.link != null ? p.accent : p.textPrimary;
    var style = font.toTextStyle(baseColor, fontSize: scaledSize);

    if (seg.effects.contains(CodexTextEffect.whisper)) {
      style = style.copyWith(
        color: baseColor.withValues(alpha: 0.56),
        fontStyle: FontStyle.italic,
      );
    }

    if (seg.effects.contains(CodexTextEffect.glow)) {
      final aura = seg.link != null ? p.accent : AnomalyClass.cursed.color;
      style = style.copyWith(
        color: Color.lerp(style.color ?? baseColor, aura, 0.25),
        shadows: [
          ...?style.shadows,
          Shadow(color: aura.withValues(alpha: 0.78), blurRadius: 10),
          Shadow(color: p.accent.withValues(alpha: 0.42), blurRadius: 20),
        ],
      );
    }

    if (seg.link != null) {
      style = style.copyWith(
        decoration: TextDecoration.underline,
        decorationColor: p.accent.withValues(alpha: 0.78),
        fontWeight: FontWeight.w600,
      );
    }
    return style;
  }

  InlineSpan _buildSpan(CodexStyledSegment seg, CodexPalette p) {
    final style = _resolveSegmentStyle(seg, p);
    final link = seg.link;
    final linkCallback = link != null && widget.onLinkTap != null
        ? () => widget.onLinkTap!(link)
        : null;

    final needsWidgetSpan =
        seg.effects.contains(CodexTextEffect.shake) ||
        seg.effects.contains(CodexTextEffect.glitch) ||
        seg.effects.contains(CodexTextEffect.redacted);

    if (needsWidgetSpan) {
      final displayText = link != null ? '${seg.text} ↗' : seg.text;
      return WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: _CompositeEffectSpanWidget(
          text: displayText,
          baseStyle: style,
          effects: seg.effects,
          onTap: linkCallback,
        ),
      );
    }

    TapGestureRecognizer? recognizer;
    if (linkCallback != null) {
      recognizer = TapGestureRecognizer()..onTap = linkCallback;
      _recognizers.add(recognizer);
    }

    if (link != null) {
      return TextSpan(
        children: [
          TextSpan(text: seg.text, style: style, recognizer: recognizer),
          TextSpan(
            text: ' ↗',
            style: style.copyWith(
              fontSize: (style.fontSize ?? widget.baseFontSize) * 0.78,
              decoration: TextDecoration.none,
            ),
            recognizer: recognizer,
          ),
        ],
      );
    }

    return TextSpan(text: seg.text, style: style);
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final p = context.codex;
    final paragraphs = widget.content
        .split(RegExp(r'\n\s*\n'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (paragraphs.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < paragraphs.length; i++) ...[
          Text.rich(
            TextSpan(
              children: [
                for (final seg in CodexMarkup.parse(paragraphs[i]))
                  _buildSpan(seg, p),
              ],
            ),
          ),
          if (i < paragraphs.length - 1)
            SizedBox(height: widget.paragraphSpacing),
        ],
      ],
    );
  }
}

bool get _isWidgetTestBinding =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

class _CompositeEffectSpanWidget extends StatefulWidget {
  const _CompositeEffectSpanWidget({
    required this.text,
    required this.baseStyle,
    required this.effects,
    this.onTap,
  });

  final String text;
  final TextStyle baseStyle;
  final Set<CodexTextEffect> effects;
  final VoidCallback? onTap;

  @override
  State<_CompositeEffectSpanWidget> createState() =>
      _CompositeEffectSpanWidgetState();
}

class _CompositeEffectSpanWidgetState extends State<_CompositeEffectSpanWidget>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrl;
  bool _revealed = false;

  bool get _hasShake => widget.effects.contains(CodexTextEffect.shake);
  bool get _hasGlitch => widget.effects.contains(CodexTextEffect.glitch);
  bool get _hasRedacted => widget.effects.contains(CodexTextEffect.redacted);
  bool get _needsAnimation => _hasShake || _hasGlitch;

  @override
  void initState() {
    super.initState();
    if (_needsAnimation) {
      _ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2000),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant _CompositeEffectSpanWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_needsAnimation && _ctrl == null) {
      _ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2000),
      );
    } else if (!_needsAnimation && _ctrl != null) {
      _ctrl!.dispose();
      _ctrl = null;
    }
    _syncTicker();
  }

  void _syncTicker() {
    final ctrl = _ctrl;
    if (ctrl == null) return;
    final disabled =
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        _isWidgetTestBinding;
    if (disabled) {
      ctrl.stop();
    } else if (!ctrl.isAnimating) {
      ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  Widget _buildAnimatedText(CodexPalette p) {
    final ctrl = _ctrl;
    if (ctrl == null) {
      return _buildStyledText(p, burst: false, offset: Offset.zero);
    }
    return AnimatedBuilder(
      animation: ctrl,
      builder: (_, _) {
        final v = ctrl.value;
        var dx = 0.0;
        var dy = 0.0;
        var burst = false;

        if (_hasShake && ctrl.isAnimating) {
          final t = v * math.pi * 2;
          dx += math.sin(t * 9) * 1.1;
          dy += math.cos(t * 7) * 0.9;
        }
        if (_hasGlitch) {
          burst =
              ctrl.isAnimating &&
              ((v > 0.72 && v < 0.79) || (v > 0.34 && v < 0.38));
          if (burst) dx += 1.2;
        }

        return _buildStyledText(p, burst: burst, offset: Offset(dx, dy));
      },
    );
  }

  Widget _buildStyledText(
    CodexPalette p, {
    required bool burst,
    required Offset offset,
  }) {
    var style = widget.baseStyle;
    if (_hasGlitch) {
      final violet = AnomalyClass.cursed.color;
      final shift = burst ? 1.8 : 0.7;
      style = style.copyWith(
        shadows: [
          ...?style.shadows,
          Shadow(
            color: p.danger.withValues(alpha: burst ? 0.85 : 0.45),
            offset: Offset(-shift, 0),
          ),
          Shadow(
            color: violet.withValues(alpha: burst ? 0.85 : 0.45),
            offset: Offset(shift, 0),
          ),
        ],
      );
    }

    if (_hasRedacted && !_revealed) {
      style = style.copyWith(color: Colors.transparent, shadows: const []);
    }

    final textWidget = Text(widget.text, style: style);
    if (offset == Offset.zero) return textWidget;
    return Transform.translate(offset: offset, child: textWidget);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.codex;
    var content = _buildAnimatedText(p);

    if (_hasRedacted) {
      content = AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(
          color: _revealed
              ? p.pillSurface.withValues(alpha: 0.45)
              : p.textPrimary.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: _revealed ? p.danger.withValues(alpha: 0.45) : p.border,
          ),
        ),
        child: content,
      );
    }

    final interactive = _hasRedacted || widget.onTap != null;
    if (!interactive) return content;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          if (_hasRedacted && !_revealed) {
            setState(() => _revealed = true);
          } else {
            widget.onTap?.call();
          }
        },
        child: content,
      ),
    );
  }
}
