import 'package:codex_catalouge/core/markup/codex_markup.dart';
import 'package:codex_catalouge/core/theme/codex_tokens.dart';
import 'package:codex_catalouge/models/artifact.dart';
import 'package:codex_catalouge/models/lore_entry.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CodexMarkup parser & utilities', () {
    test('parses font, size, stacked effects, and hyperlink tags', () {
      const input =
          'Before [fx=glow,glitch][fx=shake][font=cinzel][size=lg][link=entities:seed_ent_001]EXAMPLE 111[/link][/size][/font][/fx][/fx] after';
      final segments = CodexMarkup.parse(input);

      expect(segments.length, 3);
      expect(segments[0].text, 'Before ');
      expect(segments[0].effects, isEmpty);

      final linked = segments[1];
      expect(linked.text, 'EXAMPLE 111');
      expect(
        linked.effects,
        const {
          CodexTextEffect.glow,
          CodexTextEffect.glitch,
          CodexTextEffect.shake,
        },
      );
      expect(linked.font, CodexFontFamily.cinzel);
      expect(linked.scale, CodexTextScale.lg);
      expect(
        linked.link,
        const CodexLogLink(
          division: ArchiveDivision.entities,
          entryId: 'seed_ent_001',
        ),
      );

      expect(segments[2].text, ' after');
      expect(segments[2].link, isNull);
    });

    test('parses new jumbled, drift, pulse, crossed, and crimson effects', () {
      const input =
          '[font=mono][fx=scramble,drift,pulse,crossed,crimson]Forbidden Name[/fx][/font]';
      final segments = CodexMarkup.parse(input);
      expect(segments.length, 1);
      expect(segments.first.font, CodexFontFamily.mono);
      expect(
        segments.first.effects,
        const {
          CodexTextEffect.scramble,
          CodexTextEffect.drift,
          CodexTextEffect.pulse,
          CodexTextEffect.crossed,
          CodexTextEffect.crimson,
        },
      );
    });

    test('parses color tag and all 6 static effects, replacing colors without stacking', () {
      const input =
          '[color=#6FAE7A][fx=bold,underline,highlight,shadow,spaced,smudge]Emerald Seal[/fx][/color]';
      final segments = CodexMarkup.parse(input);
      expect(segments.length, 1);
      expect(segments.first.color, const Color(0xFF6FAE7A));
      expect(
        segments.first.effects,
        const {
          CodexTextEffect.bold,
          CodexTextEffect.underline,
          CodexTextEffect.highlight,
          CodexTextEffect.shadow,
          CodexTextEffect.spaced,
          CodexTextEffect.smudge,
        },
      );

      // Switching color replaces enclosing [color=...] instead of stacking two colors
      const initial = TextEditingValue(
        text: 'Painted Text',
        selection: TextSelection(baseOffset: 0, extentOffset: 12),
      );
      final gold = CodexMarkup.applySingleOrReplaceTag(
        initial,
        tagName: 'color',
        tagValue: '#D2A94C',
      );
      expect(gold.text, '[color=#D2A94C]Painted Text[/color]');

      final sage = CodexMarkup.applySingleOrReplaceTag(
        gold,
        tagName: 'color',
        tagValue: '#6FAE7A',
      );
      expect(sage.text, '[color=#6FAE7A]Painted Text[/color]');

      final reset = CodexMarkup.applySingleOrReplaceTag(
        sage,
        tagName: 'color',
        tagValue: null,
      );
      expect(reset.text, 'Painted Text');
    });

    test('parses expanded dynamic & cipher effects and transforms via CodexCipher', () {
      const input =
          '[fx=wave,flicker,breathe,prismatic,runic,caesar,morse]Key[/fx]';
      final segments = CodexMarkup.parse(input);
      expect(segments.length, 1);
      expect(
        segments.first.effects,
        const {
          CodexTextEffect.wave,
          CodexTextEffect.flicker,
          CodexTextEffect.breathe,
          CodexTextEffect.prismatic,
          CodexTextEffect.runic,
          CodexTextEffect.caesar,
          CodexTextEffect.morse,
        },
      );

      expect(CodexCipher.toCaesar('Abc Z!', 3), 'Def C!');
      expect(CodexCipher.toMorse('SOS'), '··· −−− ···');
      expect(CodexCipher.toRunes('Hi World').length, 'Hi World'.length);
      expect(CodexCipher.toRunes('Hi World')[2], ' ');
      expect(CodexCipher.toJumbled('A B', 1)[1], ' ');
      expect(CodexCipher.toJumbled('ABC', 1), isNot('ABC'));
    });

    test('single-font and single-size replacement never stacks two fonts or two sizes', () {
      // Apply Cinzel, then switch to Mono on the still-selected prose
      const initial = TextEditingValue(
        text: 'Arcane script',
        selection: TextSelection(baseOffset: 0, extentOffset: 13),
      );
      final withCinzel = CodexMarkup.applySingleOrReplaceTag(
        initial,
        tagName: 'font',
        tagValue: 'cinzel',
      );
      expect(withCinzel.text, '[font=cinzel]Arcane script[/font]');

      final switchedToMono = CodexMarkup.applySingleOrReplaceTag(
        withCinzel,
        tagName: 'font',
        tagValue: 'mono',
      );
      expect(switchedToMono.text, '[font=mono]Arcane script[/font]');

      // Reset font with tagValue: null
      final clearedFont = CodexMarkup.applySingleOrReplaceTag(
        switchedToMono,
        tagName: 'font',
        tagValue: null,
      );
      expect(clearedFont.text, 'Arcane script');

      // Apply size while stacked effects wrap the same selection
      final withEffects = CodexMarkup.applySingleOrReplaceTag(
        clearedFont,
        tagName: 'fx',
        tagValue: 'glow,glitch',
      );
      final withLg = CodexMarkup.applySingleOrReplaceTag(
        withEffects,
        tagName: 'size',
        tagValue: 'lg',
      );
      final switchedSm = CodexMarkup.applySingleOrReplaceTag(
        withLg,
        tagName: 'size',
        tagValue: 'sm',
      );
      expect(
        switchedSm.text,
        '[fx=glow,glitch][size=sm]Arcane script[/size][/fx]',
      );
    });

    test('degrades gracefully on unknown or unmatched tags and strips valid tags', () {
      const raw = 'Stay [fx=unknown]calm[/fx] and [fx=whisper]listen[/fx]';
      final stripped = CodexMarkup.stripTags(raw);
      expect(stripped, 'Stay [fx=unknown]calm[/fx] and listen');

      final unmatched = CodexMarkup.parse('Hello [/fx] world');
      expect(unmatched.map((s) => s.text).join(), 'Hello [/fx] world');
    });

    test('applyTagToSelection wraps selected prose or inserts placeholder', () {
      const initial = TextEditingValue(
        text: 'Witnessed EXAMPLE 111 yesterday.',
        selection: TextSelection(baseOffset: 10, extentOffset: 21),
      );
      final wrapped = CodexMarkup.applyTagToSelection(
        initial,
        openTag: '[link=entities:seed_ent_001]',
        closeTag: '[/link]',
      );
      expect(
        wrapped.text,
        'Witnessed [link=entities:seed_ent_001]EXAMPLE 111[/link] yesterday.',
      );
      expect(wrapped.selection.textInside(wrapped.text), 'EXAMPLE 111');
    });
  });

  group('Artifact description & sectionOrder serialization', () {
    test('round-trips description and custom sectionOrder via toMap / fromMap', () {
      final art = Artifact(
        id: 'art_desc',
        artifactNumber: 777,
        title: 'Whispering Bell',
        description: 'Records the third vault incident and links to Entity 001.',
        anomalyClass: AnomalyClass.cursed,
        historicalOrigin: '1920s London',
        discovererPerspective: 'Scribe',
        adventurerRecoveryNote: 'Recovered intact.',
        clairvoyanceName: 'Seer',
        chapterContent: 'Body',
        sectionOrder: const [
          ArtifactSection.chapter,
          ArtifactSection.recovery,
          ArtifactSection.illustration,
          ArtifactSection.description,
        ],
        authorId: 'u1',
        updatedAt: DateTime(2026),
      );

      final decoded = Artifact.fromMap('art_desc', art.toMap());
      expect(
        decoded.description,
        'Records the third vault incident and links to Entity 001.',
      );
      expect(decoded.historicalOrigin, '1920s London');
      expect(decoded.sectionOrder, const [
        ArtifactSection.chapter,
        ArtifactSection.recovery,
        ArtifactSection.illustration,
        ArtifactSection.description,
      ]);

      final legacyDecoded = Artifact.fromMap('art_old', {'title': 'Old Relic'});
      expect(legacyDecoded.description, '');
      expect(legacyDecoded.sectionOrder, kDefaultArtifactSectionOrder);
    });

    test('splitParagraphsWithSpacing preserves exact count of blank lines between text', () {
      const sample = 'Line 1\nLine 2\n\nOne blank\n\n\nTwo blanks\n  \n\n\n\nFour blanks';
      final blocks = CodexMarkup.splitParagraphsWithSpacing(sample);

      expect(blocks, hasLength(4));
      expect(blocks[0].text, 'Line 1\nLine 2');
      expect(blocks[0].blankLinesAfter, 1);
      expect(blocks[1].text, 'One blank');
      expect(blocks[1].blankLinesAfter, 2);
      expect(blocks[2].text, 'Two blanks');
      expect(blocks[2].blankLinesAfter, 4);
      expect(blocks[3].text, 'Four blanks');
      expect(blocks[3].blankLinesAfter, 0);
    });

    test('splitParagraphLayout preserves leading/trailing blank lines and horizontal space indentation', () {
      const indented = '\n\n          [fx=whisper,bold]help[/fx]\n    second     gap\n';
      final layout = CodexMarkup.splitParagraphLayout(indented);

      expect(layout.leadingBlankLines, 2);
      expect(layout.trailingBlankLines, 1);
      expect(layout.blocks, hasLength(1));
      expect(
        layout.blocks.single.text,
        '          [fx=whisper,bold]help[/fx]\n    second     gap',
      );
    });
  });
}
