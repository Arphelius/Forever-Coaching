# Learn effect translation coverage

The reading-page tests pass every nonempty reviewed spell and talent rank description through the Learn effect resolver and a test FontString. For a spell with no rank descriptions, the test counts its bundled description once. English is the canonical source. The non-English totals count distinct bundled translations and exclude English fallbacks, encounter advice, and live client text.

| Languages | Spell descriptions | Talent descriptions |
| --- | ---: | ---: |
| English | 1,624 / 1,624 | 1,298 / 1,298 |
| Romanian, Spanish, French, German, Portuguese, Italian, Simplified Chinese, Russian, Danish, Norwegian Bokmål, Swedish, Japanese, and Arabic, each | 13 / 1,624 (0.8%) | 5 / 1,298 (0.4%) |

The translated spell ranks are Earth Shock, Fire Nova, and the bundled Flame Shock description. The translated talent ranks are Cruelty. This inventory excludes hotfix overrides, lesson-only prose, and older alternate talent snapshots. The [general localization inventory](localization-coverage.md) tracks guidance separately.

The suite also exercises the Learn book pages for Flame Shock and Fire Nova and the French Earth Shock page with an English-client fixture. These tests do not establish live in-game rendering.
