import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import '../../models/lore_entry.dart';

enum CodexFontFamily {
  garamond('garamond', 'Garamond'),
  cinzel('cinzel', 'Cinzel'),
  figtree('figtree', 'Figtree'),
  mono('mono', 'Mono'),
  script('script', 'Script');

  const CodexFontFamily(this.tagValue, this.label);

  final String tagValue;
  final String label;

  static CodexFontFamily? fromTag(String raw) {
    final key = raw.trim().toLowerCase();
    for (final f in values) {
      if (f.tagValue == key) return f;
    }
    return null;
  }

  TextStyle toTextStyle(Color color, {required double fontSize}) =>
      switch (this) {
        CodexFontFamily.garamond => GoogleFonts.cormorantGaramond(
          fontSize: fontSize,
          fontWeight: FontWeight.w400,
          height: 1.55,
          color: color,
        ),
        CodexFontFamily.cinzel => GoogleFonts.cinzel(
          fontSize: fontSize * 0.90,
          fontWeight: FontWeight.w600,
          height: 1.50,
          letterSpacing: 0.6,
          color: color,
        ),
        CodexFontFamily.figtree => GoogleFonts.figtree(
          fontSize: fontSize * 0.86,
          fontWeight: FontWeight.w400,
          height: 1.52,
          color: color,
        ),
        CodexFontFamily.mono => GoogleFonts.jetBrainsMono(
          fontSize: fontSize * 0.80,
          fontWeight: FontWeight.w400,
          height: 1.52,
          color: color,
        ),
        CodexFontFamily.script => GoogleFonts.caveat(
          fontSize: fontSize * 1.15,
          fontWeight: FontWeight.w500,
          height: 1.42,
          color: color,
        ),
      };
}

enum CodexTextScale {
  sm('sm', 'Small', 0.82),
  md('md', 'Normal', 1.00),
  lg('lg', 'Large', 1.24),
  xl('xl', 'Display', 1.52);

  const CodexTextScale(this.tagValue, this.label, this.factor);

  final String tagValue;
  final String label;
  final double factor;

  static CodexTextScale? fromTag(String raw) {
    final key = raw.trim().toLowerCase();
    for (final s in values) {
      if (s.tagValue == key) return s;
    }
    return null;
  }
}

enum CodexTextEffect {
  glow('glow', 'Arcane Glow'),
  shake('shake', 'Tremor'),
  glitch('glitch', 'Glitch'),
  whisper('whisper', 'Whisper'),
  redacted('redacted', 'Redacted');

  const CodexTextEffect(this.tagValue, this.label);

  final String tagValue;
  final String label;

  static CodexTextEffect? fromTag(String raw) {
    final key = raw.trim().toLowerCase();
    for (final e in values) {
      if (e.tagValue == key) return e;
    }
    return null;
  }

  static Set<CodexTextEffect>? parseList(String raw) {
    final parts = raw.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty);
    final result = <CodexTextEffect>{};
    for (final part in parts) {
      final parsed = fromTag(part);
      if (parsed == null) return null;
      result.add(parsed);
    }
    return result.isEmpty ? null : result;
  }
}

@immutable
class CodexLogLink {
  const CodexLogLink({required this.division, required this.entryId});

  final ArchiveDivision division;
  final String entryId;

  String get divisionKey => division.firestoreCollection ?? 'artifacts';

  String get tagValue => '$divisionKey:$entryId';

  static CodexLogLink? tryParse(String raw) {
    final idx = raw.indexOf(':');
    if (idx <= 0 || idx >= raw.length - 1) return null;
    final divRaw = raw.substring(0, idx).trim().toLowerCase();
    final id = raw.substring(idx + 1).trim();
    if (id.isEmpty) return null;

    final division = switch (divRaw) {
      'artifacts' || 'artifact' => ArchiveDivision.artifacts,
      'realms' || 'realm' => ArchiveDivision.realms,
      'groups_of_interest' || 'group_of_interest' || 'goi' =>
        ArchiveDivision.groupsOfInterest,
      'entities' || 'entity' => ArchiveDivision.entities,
      _ => null,
    };
    if (division == null) return null;
    return CodexLogLink(division: division, entryId: id);
  }

  @override
  bool operator ==(Object other) =>
      other is CodexLogLink &&
      other.division == division &&
      other.entryId == entryId;

  @override
  int get hashCode => Object.hash(division, entryId);
}

@immutable
class CodexStyledSegment {
  const CodexStyledSegment({
    required this.text,
    this.font,
    this.scale,
    this.effects = const {},
    this.link,
  });

  final String text;
  final CodexFontFamily? font;
  final CodexTextScale? scale;
  final Set<CodexTextEffect> effects;
  final CodexLogLink? link;
}

enum _TagKind { font, size, fx, link }

class _OpenTag {
  const _OpenTag({
    required this.kind,
    this.font,
    this.scale,
    this.effects = const {},
    this.link,
  });

  final _TagKind kind;
  final CodexFontFamily? font;
  final CodexTextScale? scale;
  final Set<CodexTextEffect> effects;
  final CodexLogLink? link;
}

abstract final class CodexMarkup {
  static final _tagPattern = RegExp(
    r'\[(/?)(font|size|fx|link)(?:=([^\]]+))?\]',
    caseSensitive: false,
  );

  static final _trailingOpenTag = RegExp(r'\[(font|size|fx|link)=([^\]]+)\]$');
  static final _leadingCloseTag = RegExp(r'^\[/(font|size|fx|link)\]');

  static List<CodexStyledSegment> parse(String input) {
    if (input.isEmpty) return const [];

    final segments = <CodexStyledSegment>[];
    final stack = <_OpenTag>[];
    var cursor = 0;

    void emitText(String text) {
      if (text.isEmpty) return;
      CodexFontFamily? font;
      CodexTextScale? scale;
      final effects = <CodexTextEffect>{};
      CodexLogLink? link;
      for (final tag in stack) {
        if (tag.font != null) font = tag.font;
        if (tag.scale != null) scale = tag.scale;
        if (tag.effects.isNotEmpty) effects.addAll(tag.effects);
        if (tag.link != null) link = tag.link;
      }
      segments.add(
        CodexStyledSegment(
          text: text,
          font: font,
          scale: scale,
          effects: Set.unmodifiable(effects),
          link: link,
        ),
      );
    }

    for (final match in _tagPattern.allMatches(input)) {
      final isClosing = match.group(1) == '/';
      final tagName = match.group(2)!.toLowerCase();
      final tagValue = match.group(3);

      final kind = switch (tagName) {
        'font' => _TagKind.font,
        'size' => _TagKind.size,
        'fx' => _TagKind.fx,
        'link' => _TagKind.link,
        _ => null,
      };
      if (kind == null) continue;

      if (isClosing) {
        if (tagValue != null) continue;
        final closeIdx = stack.lastIndexWhere((t) => t.kind == kind);
        if (closeIdx == -1) continue;
        emitText(input.substring(cursor, match.start));
        stack.removeAt(closeIdx);
        cursor = match.end;
      } else {
        if (tagValue == null) continue;
        final openTag = _parseOpenTag(kind, tagValue);
        if (openTag == null) continue;
        emitText(input.substring(cursor, match.start));
        stack.add(openTag);
        cursor = match.end;
      }
    }

    if (cursor < input.length) {
      emitText(input.substring(cursor));
    }

    return segments;
  }

  static _OpenTag? _parseOpenTag(_TagKind kind, String rawValue) =>
      switch (kind) {
        _TagKind.font => () {
          final font = CodexFontFamily.fromTag(rawValue);
          return font == null ? null : _OpenTag(kind: kind, font: font);
        }(),
        _TagKind.size => () {
          final scale = CodexTextScale.fromTag(rawValue);
          return scale == null ? null : _OpenTag(kind: kind, scale: scale);
        }(),
        _TagKind.fx => () {
          final parsed = CodexTextEffect.parseList(rawValue);
          return parsed == null ? null : _OpenTag(kind: kind, effects: parsed);
        }(),
        _TagKind.link => () {
          final link = CodexLogLink.tryParse(rawValue);
          return link == null ? null : _OpenTag(kind: kind, link: link);
        }(),
      };

  static String stripTags(String input) {
    final buffer = StringBuffer();
    for (final seg in parse(input)) {
      buffer.write(seg.text);
    }
    return buffer.toString();
  }

  /// Finds any immediately enclosing `[tagName=value]...[/tagName]` pair around
  /// the current selection (even when interleaved with other adjacent tags).
  static ({int openStart, int openEnd, int closeStart, int closeEnd, String value})?
  findEnclosingTag(TextEditingValue value, String tagName) {
    final text = value.text;
    final sel = value.selection;
    if (!sel.isValid || sel.start < 0 || sel.end > text.length) return null;

    final target = tagName.toLowerCase();
    var scanLeft = sel.start;
    var scanRight = sel.end;

    // Include adjacent enclosing tags if the user selected inside them.
    ({int openStart, int openEnd, String value})? foundOpen;
    while (scanLeft > 0) {
      final m = _trailingOpenTag.firstMatch(text.substring(0, scanLeft));
      if (m == null) break;
      final name = m.group(1)!.toLowerCase();
      if (name == target) {
        foundOpen = (
          openStart: m.start,
          openEnd: m.end,
          value: m.group(2)!,
        );
        break;
      }
      scanLeft = m.start;
    }
    if (foundOpen == null) return null;

    ({int closeStart, int closeEnd})? foundClose;
    while (scanRight < text.length) {
      final m = _leadingCloseTag.firstMatch(text.substring(scanRight));
      if (m == null) break;
      final name = m.group(1)!.toLowerCase();
      if (name == target) {
        foundClose = (
          closeStart: scanRight + m.start,
          closeEnd: scanRight + m.end,
        );
        break;
      }
      scanRight += m.end;
    }
    if (foundClose == null) return null;

    return (
      openStart: foundOpen.openStart,
      openEnd: foundOpen.openEnd,
      closeStart: foundClose.closeStart,
      closeEnd: foundClose.closeEnd,
      value: foundOpen.value,
    );
  }

  /// Inspects any enclosing `[fx=...]` tags around the current selection so the
  /// UI can pre-select active effects.
  static Set<CodexTextEffect> activeEffectsAtSelection(TextEditingValue value) {
    final enclosing = findEnclosingTag(value, 'fx');
    if (enclosing == null) return const {};
    return CodexTextEffect.parseList(enclosing.value) ?? const {};
  }

  /// Applies `[tagName=tagValue]...[/tagName]` cleanly:
  /// - If an enclosing `[tagName=...]` already wraps the selection, replaces its
  ///   value in-place (or removes it when [tagValue] is null) so two tags of
  ///   the same kind (e.g. two fonts or two sizes) never stack.
  /// - Also strips redundant inner `[tagName=...]`/`[/tagName]` tags inside the
  ///   selection before wrapping.
  static TextEditingValue applySingleOrReplaceTag(
    TextEditingValue value, {
    required String tagName,
    String? tagValue,
    String placeholder = 'text',
  }) {
    final normalizedName = tagName.toLowerCase();
    final enclosing = findEnclosingTag(value, normalizedName);

    if (enclosing != null) {
      final text = value.text;
      final sel = value.selection;
      if (tagValue == null) {
        final withoutClose = text.replaceRange(
          enclosing.closeStart,
          enclosing.closeEnd,
          '',
        );
        final nextText = withoutClose.replaceRange(
          enclosing.openStart,
          enclosing.openEnd,
          '',
        );
        final delta = enclosing.openEnd - enclosing.openStart;
        return value.copyWith(
          text: nextText,
          selection: TextSelection(
            baseOffset: (sel.start - delta).clamp(0, nextText.length),
            extentOffset: (sel.end - delta).clamp(0, nextText.length),
          ),
          composing: TextRange.empty,
        );
      }

      final newOpen = '[$normalizedName=$tagValue]';
      final nextText = text.replaceRange(
        enclosing.openStart,
        enclosing.openEnd,
        newOpen,
      );
      final delta =
          newOpen.length - (enclosing.openEnd - enclosing.openStart);
      return value.copyWith(
        text: nextText,
        selection: TextSelection(
          baseOffset: (sel.start + delta).clamp(0, nextText.length),
          extentOffset: (sel.end + delta).clamp(0, nextText.length),
        ),
        composing: TextRange.empty,
      );
    }

    if (tagValue == null) {
      return _stripKindInsideSelection(value, normalizedName);
    }

    final cleaned = _stripKindInsideSelection(value, normalizedName);
    return applyTagToSelection(
      cleaned,
      openTag: '[$normalizedName=$tagValue]',
      closeTag: '[/$normalizedName]',
      placeholder: placeholder,
    );
  }

  static TextEditingValue _stripKindInsideSelection(
    TextEditingValue value,
    String tagName,
  ) {
    final sel = value.selection;
    if (!sel.isValid || sel.isCollapsed) return value;
    final start = sel.start.clamp(0, value.text.length);
    final end = sel.end.clamp(0, value.text.length);
    final inner = value.text.substring(start, end);
    final kindPattern = RegExp(
      '\\[/?$tagName(?:=[^\\]]+)?\\]',
      caseSensitive: false,
    );
    final strippedInner = inner.replaceAll(kindPattern, '');
    if (strippedInner == inner) return value;
    final nextText = value.text.replaceRange(start, end, strippedInner);
    return value.copyWith(
      text: nextText,
      selection: TextSelection(
        baseOffset: start,
        extentOffset: start + strippedInner.length,
      ),
      composing: TextRange.empty,
    );
  }

  /// Wraps the current selection in [value] with [openTag] / [closeTag], or
  /// inserts [placeholder] wrapped in the tags at a collapsed cursor.
  static TextEditingValue applyTagToSelection(
    TextEditingValue value, {
    required String openTag,
    required String closeTag,
    String placeholder = 'text',
  }) {
    final text = value.text;
    final sel = value.selection;
    final hasValidSel = sel.isValid && sel.start >= 0 && sel.end <= text.length;
    final start = hasValidSel ? sel.start : text.length;
    final end = hasValidSel ? sel.end : text.length;

    final inner = start < end ? text.substring(start, end) : placeholder;
    final replacement = '$openTag$inner$closeTag';
    final nextText = text.replaceRange(start, end, replacement);

    final innerStart = start + openTag.length;
    final innerEnd = innerStart + inner.length;
    return value.copyWith(
      text: nextText,
      selection: TextSelection(baseOffset: innerStart, extentOffset: innerEnd),
      composing: TextRange.empty,
    );
  }
}
