# Addon languages

On first launch the addon uses the client language if supported and falls back
to English otherwise. The addon
offers Romanian, Spanish, French, German, Portuguese, Simplified Chinese, Russian,
Danish, Norwegian Bokmål, Swedish, Japanese, Arabic and Italian through **Language** at
the right of the dashboard's tab row. `/fclanguage` opens the same menu. Use it with
`en`, `ro`, `es`, `fr`, `de`, `pt`, `zhcn`, `ru`, `da`, `nb`, `sv`, `ja`, `ar` or `it`
to switch directly. The choice is saved in
`ForeverCoachingDB.settings.language` and applies without reloading.

The browser preview has its own Language selector and saves its preference in
local storage. This does not alter the installed addon's preference.

Only addon-owned displayed text is translated. Class, specialization, spell and
talent names are protected using the spell catalogue and talent layouts. User
input, exported data, URLs, IDs and native game tooltips remain unchanged.
Translations do not change spell logic, build identities, API calls or saved
combat data. Missing translation entries retain their English source text.
Spellbook headings use names read by stable spell ID when the game and addon
languages agree. Other language combinations use the canonical name. Native
tooltips still use the game client’s language.

The original languages use `localization/messages.tsv` and
`localization/recent-messages.tsv`. The seven new languages start with navigation,
common controls, and selected current tutorial and review text in
`localization/additional-languages.tsv`. Italian uses `localization/italian.tsv`.
Shared dynamic messages are in `localization/dynamic-messages.tsv`. Use named
placeholders such as `{current}` and `{total}` with `SetMessage` so translators can
change the sentence order and open widgets can refresh without losing their values.
The header of each tab-separated table
specifies the column order. Preserve named game terms and format placeholders.
Run `node tools/Build-Localization.cjs` to validate the table and generate the
addon's Lua dictionaries and the browser's JavaScript dictionaries together.
The build produces the [coverage report](localization-coverage.md). Its
inventory includes registered translations and direct UI text calls. Authored
guidance and computed text beyond that inventory still need individual review.
Run `node tests/Localization.Tests.cjs` after editing translations.

The addon ships static Noto font subsets and their OFL notices in `Media/Fonts`.
When adding Chinese, Japanese, or Arabic characters to the tables, regenerate
those fonts with `python tools/Build-LocalizationFonts.py <font-source-directory>`
using Python with fontTools installed. The source directory needs the upstream
Noto Sans, Noto Sans SC, Noto Sans JP and Noto Sans Arabic TTFs and license files
named `notosans.ttf`, `notosanssc.ttf`, `notosansjp.ttf`, `notosansarabic.ttf`,
and the corresponding `-OFL.txt` notices. The Noto Sans subset covers Romanian
diacritics and Cyrillic. Arabic labels use local shaping and direction handling.
Mixed-direction paragraphs and links still need live-client visual checks.
