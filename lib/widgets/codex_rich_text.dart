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
  String? _cachedContent;
  int _leadingBlankLines = 0;
  int _trailingBlankLines = 0;
  List<({List<CodexStyledSegment> segments, int blankLinesAfter})>
  _cachedParagraphs = const [];

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _ensureParsed() {
    if (_cachedContent == widget.content) return;
    _cachedContent = widget.content;
    final layout = CodexMarkup.splitParagraphLayout(widget.content);
    _leadingBlankLines = layout.leadingBlankLines;
    _trailingBlankLines = layout.trailingBlankLines;
    _cachedParagraphs = [
      for (final b in layout.blocks)
        (
          segments: CodexMarkup.parse(b.text),
          blankLinesAfter: b.blankLinesAfter,
        ),
    ];
  }

  static String _preserveInlineWhitespace(String raw) {
    final expandedTabs = raw.replaceAll('\t', '\u00A0\u00A0\u00A0\u00A0');
    return expandedTabs
        .replaceAllMapped(
          RegExp(r'(^|\n)( +)'),
          (m) => '${m[1]}${'\u00A0' * m[2]!.length}',
        )
        .replaceAllMapped(
          RegExp(r' {2,}'),
          (m) => '\u00A0' * m[0]!.length,
        );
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
    final baseColor = seg.color ?? (seg.link != null ? p.accent : p.textPrimary);
    var style = font.toTextStyle(baseColor, fontSize: scaledSize);

    if (seg.effects.contains(CodexTextEffect.bold)) {
      style = style.copyWith(fontWeight: FontWeight.w700);
    }

    if (seg.effects.contains(CodexTextEffect.spaced)) {
      style = style.copyWith(
        letterSpacing: (style.letterSpacing ?? 0.0) + 2.4,
      );
    }

    if (seg.effects.contains(CodexTextEffect.crimson)) {
      style = style.copyWith(
        color: Color.lerp(style.color ?? baseColor, p.danger, 0.80),
        shadows: [
          ...?style.shadows,
          Shadow(color: p.danger.withValues(alpha: 0.48), blurRadius: 8),
        ],
      );
    }

    if (seg.effects.contains(CodexTextEffect.whisper)) {
      style = style.copyWith(
        color: (style.color ?? baseColor).withValues(alpha: 0.56),
        fontStyle: FontStyle.italic,
      );
    }

    if (seg.effects.contains(CodexTextEffect.highlight)) {
      final markColor = seg.color ?? p.accent;
      style = style.copyWith(
        backgroundColor: markColor.withValues(alpha: 0.22),
      );
    }

    if (seg.effects.contains(CodexTextEffect.shadow)) {
      style = style.copyWith(
        shadows: [
          ...?style.shadows,
          Shadow(
            color: Colors.black.withValues(alpha: 0.65),
            offset: const Offset(1.5, 1.8),
            blurRadius: 2.5,
          ),
        ],
      );
    }

    if (seg.effects.contains(CodexTextEffect.smudge)) {
      final ink = style.color ?? baseColor;
      style = style.copyWith(
        color: ink.withValues(alpha: 0.82),
        shadows: [
          ...?style.shadows,
          Shadow(color: ink.withValues(alpha: 0.45), blurRadius: 5.5),
          Shadow(
            color: ink.withValues(alpha: 0.28),
            offset: const Offset(-0.7, 0.5),
            blurRadius: 3.0,
          ),
          Shadow(
            color: ink.withValues(alpha: 0.28),
            offset: const Offset(0.7, -0.5),
            blurRadius: 3.0,
          ),
        ],
      );
    }

    if (seg.effects.contains(CodexTextEffect.glow)) {
      final aura =
          seg.color ?? (seg.link != null ? p.accent : AnomalyClass.cursed.color);
      style = style.copyWith(
        color: Color.lerp(style.color ?? baseColor, aura, 0.25),
        shadows: [
          ...?style.shadows,
          Shadow(color: aura.withValues(alpha: 0.78), blurRadius: 10),
          Shadow(color: p.accent.withValues(alpha: 0.42), blurRadius: 20),
        ],
      );
    }

    final decorations = <TextDecoration>[
      if (seg.link != null || seg.effects.contains(CodexTextEffect.underline))
        TextDecoration.underline,
      if (seg.effects.contains(CodexTextEffect.crossed))
        TextDecoration.lineThrough,
    ];
    if (decorations.isNotEmpty) {
      style = style.copyWith(
        decoration: TextDecoration.combine(decorations),
        decorationColor: seg.link != null
            ? p.accent.withValues(alpha: 0.82)
            : (style.color ?? baseColor).withValues(alpha: 0.85),
        fontWeight: seg.link != null && !seg.effects.contains(CodexTextEffect.bold)
            ? FontWeight.w600
            : style.fontWeight,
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

    final needsWidgetSpan = seg.effects.any(
      (e) => const {
        CodexTextEffect.shake,
        CodexTextEffect.glitch,
        CodexTextEffect.drift,
        CodexTextEffect.wave,
        CodexTextEffect.pulse,
        CodexTextEffect.flicker,
        CodexTextEffect.breathe,
        CodexTextEffect.prismatic,
        CodexTextEffect.scramble,
        CodexTextEffect.runic,
        CodexTextEffect.caesar,
        CodexTextEffect.morse,
        CodexTextEffect.redacted,
      }.contains(e),
    );

    final renderedText = _preserveInlineWhitespace(seg.text);
    if (needsWidgetSpan) {
      final displayText = link != null ? '$renderedText ↗' : renderedText;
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
          TextSpan(text: renderedText, style: style, recognizer: recognizer),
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

    return TextSpan(text: renderedText, style: style);
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    _ensureParsed();
    final p = context.codex;
    if (_cachedParagraphs.isEmpty) return const SizedBox.shrink();

    final blankLineHeight = math.max(
      widget.paragraphSpacing,
      widget.baseFontSize * 1.55,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_leadingBlankLines > 0)
          SizedBox(height: blankLineHeight * _leadingBlankLines),
        for (var i = 0; i < _cachedParagraphs.length; i++) ...[
          Text.rich(
            TextSpan(
              children: [
                for (final seg in _cachedParagraphs[i].segments)
                  _buildSpan(seg, p),
              ],
            ),
          ),
          if (i < _cachedParagraphs.length - 1 &&
              _cachedParagraphs[i].blankLinesAfter > 0)
            SizedBox(
              height: blankLineHeight * _cachedParagraphs[i].blankLinesAfter,
            ),
        ],
        if (_trailingBlankLines > 0)
          SizedBox(height: blankLineHeight * _trailingBlankLines),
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
  bool get _hasDrift => widget.effects.contains(CodexTextEffect.drift);
  bool get _hasWave => widget.effects.contains(CodexTextEffect.wave);
  bool get _hasPulse => widget.effects.contains(CodexTextEffect.pulse);
  bool get _hasFlicker => widget.effects.contains(CodexTextEffect.flicker);
  bool get _hasBreathe => widget.effects.contains(CodexTextEffect.breathe);
  bool get _hasPrismatic => widget.effects.contains(CodexTextEffect.prismatic);
  bool get _hasScramble => widget.effects.contains(CodexTextEffect.scramble);
  bool get _hasRunic => widget.effects.contains(CodexTextEffect.runic);
  bool get _hasCaesar => widget.effects.contains(CodexTextEffect.caesar);
  bool get _hasMorse => widget.effects.contains(CodexTextEffect.morse);
  bool get _hasRedacted => widget.effects.contains(CodexTextEffect.redacted);
  bool get _hasTapReveal => _hasRedacted || _hasRunic || _hasMorse;
  bool get _needsAnimation =>
      _hasShake ||
      _hasGlitch ||
      _hasDrift ||
      _hasWave ||
      _hasPulse ||
      _hasFlicker ||
      _hasBreathe ||
      _hasPrismatic ||
      _hasScramble ||
      _hasCaesar;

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

  String _resolveDisplayText(int tick, int caesarShift) {
    if (_hasScramble) return CodexCipher.toJumbled(widget.text, tick);
    if (_hasCaesar) return CodexCipher.toCaesar(widget.text, caesarShift);
    if (_hasRunic && !_revealed) return CodexCipher.toRunes(widget.text);
    if (_hasMorse && !_revealed) return CodexCipher.toMorse(widget.text);
    return widget.text;
  }

  Widget _buildAnimatedText(CodexPalette p) {
    final ctrl = _ctrl;
    if (ctrl == null) {
      return _buildStyledText(
        p,
        text: _resolveDisplayText(0, 7),
        phase: 0.0,
        burst: false,
        offset: Offset.zero,
        opacity: 1.0,
        scale: 1.0,
        prismaticColor: null,
      );
    }
    return AnimatedBuilder(
      animation: ctrl,
      builder: (_, _) {
        final v = ctrl.value;
        final t = v * math.pi * 2;
        var dx = 0.0;
        var dy = 0.0;
        var burst = false;
        var opacity = 1.0;
        var scale = 1.0;
        Color? prismaticColor;

        if (_hasShake && ctrl.isAnimating) {
          dx += math.sin(t * 9) * 1.1;
          dy += math.cos(t * 7) * 0.9;
        }
        if (_hasDrift && ctrl.isAnimating) {
          dy += math.sin(t * 1.5) * 2.3;
        }
        if (_hasGlitch) {
          burst =
              ctrl.isAnimating &&
              ((v > 0.72 && v < 0.79) || (v > 0.34 && v < 0.38));
          if (burst) dx += 1.2;
        }
        if (_hasPulse && ctrl.isAnimating) {
          opacity *= 0.50 + 0.50 * (0.5 + 0.5 * math.sin(t * 2));
        }
        if (_hasFlicker && ctrl.isAnimating) {
          final dip =
              (v > 0.14 && v < 0.18) ||
              (v > 0.51 && v < 0.54) ||
              (v > 0.83 && v < 0.88);
          opacity *= dip ? 0.36 : (0.82 + 0.18 * math.sin(t * 11));
        }
        if (_hasBreathe && ctrl.isAnimating) {
          scale = 1.0 + math.sin(t * 2) * 0.045;
        }
        if (_hasPrismatic && ctrl.isAnimating) {
          prismaticColor = HSLColor.fromAHSL(
            1.0,
            (v * 360) % 360,
            0.74,
            0.66,
          ).toColor();
        }

        final tick = ctrl.isAnimating ? (v * 12).floor() : 0;
        final caesarShift = ctrl.isAnimating ? 5 + (v * 4).floor() * 3 : 7;

        return _buildStyledText(
          p,
          text: _resolveDisplayText(tick, caesarShift),
          phase: ctrl.isAnimating ? t : 0.0,
          burst: burst,
          offset: Offset(dx, dy),
          opacity: opacity.clamp(0.15, 1.0),
          scale: scale,
          prismaticColor: prismaticColor,
        );
      },
    );
  }

  Widget _buildStyledText(
    CodexPalette p, {
    required String text,
    required double phase,
    required bool burst,
    required Offset offset,
    required double opacity,
    required double scale,
    required Color? prismaticColor,
  }) {
    var style = widget.baseStyle;
    if (prismaticColor != null) {
      style = style.copyWith(color: prismaticColor);
    }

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

    Widget result = _hasWave && !(_hasRedacted && !_revealed)
        ? _WaveText(text: text, style: style, phase: phase)
        : Text(text, style: style);
    if (opacity < 0.999) {
      result = Opacity(opacity: opacity, child: result);
    }
    if ((scale - 1.0).abs() > 0.001) {
      result = Transform.scale(scale: scale, child: result);
    }
    if (offset != Offset.zero) {
      result = Transform.translate(offset: offset, child: result);
    }
    return result;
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

    final interactive = _hasTapReveal || widget.onTap != null;
    if (!interactive) return content;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          if (_hasTapReveal && !_revealed) {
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

class _WaveText extends StatelessWidget {
  const _WaveText({
    required this.text,
    required this.style,
    required this.phase,
  });

  final String text;
  final TextStyle style;
  final double phase;

  @override
  Widget build(BuildContext context) {
    final tokens = text.split(' ');
    var charIndex = 0;

    return Wrap(
      children: [
        for (var w = 0; w < tokens.length; w++) ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final rune in tokens[w].runes)
                () {
                  final idx = charIndex++;
                  final dy = phase == 0.0
                      ? 0.0
                      : math.sin(phase * 2 + idx * 0.55) * 2.4;
                  return Transform.translate(
                    offset: Offset(0, dy),
                    child: Text(String.fromCharCode(rune), style: style),
                  );
                }(),
            ],
          ),
          if (w < tokens.length - 1)
            () {
              charIndex++;
              return Text(' ', style: style);
            }(),
        ],
      ],
    );
  }
}
