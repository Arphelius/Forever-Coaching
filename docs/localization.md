# Addon languages

English is the default, independently of the game client's locale. The addon
offers Romanian, Spanish, French, German, Portuguese, Simplified Chinese, Russian,
Danish, Norwegian Bokmål, Swedish, Japanese and Arabic through **Language** at
the right of the dashboard's tab row. `/fclanguage` opens the same menu. Use it with
`en`, `ro`, `es`, `fr`, `de`, `pt`, `zhcn`, `ru`, `da`, `nb`, `sv`, `ja` or `ar`
to switch directly. The choice is saved in
`ForeverCoachingDB.settings.language` and applies without reloading.

The browser preview has its own Language selector and saves its preference in
local storage. This does not alter the installed addon's preference.

Only addon-owned displayed text is translated. Class, specialization, spell and
talent names are protected using the spell catalogue and talent layouts. User
input, exported data, URLs, IDs and native game tooltips remain unchanged.
Translations do not change spell logic, build identities, API calls or saved
combat data. Missing translation entries retain their English source text.

The original languages use `localization/messages.tsv` and
`localization/recent-messages.tsv`. The seven new languages start with navigation,
common controls, and selected current tutorial and review text in
`localization/additional-languages.tsv`. The header of each tab-separated table
specifies the column order. Preserve named game terms and format placeholders.
Run `node tools/Build-Localization.cjs` to validate the table and generate the
addon's Lua dictionaries and the browser's JavaScript dictionaries together.
Run `node tests/Localization.Tests.cjs` after editing translations.

The addon ships static Noto font subsets and their OFL notices in `Media/Fonts`.
When adding Chinese, Japanese, or Arabic characters to the tables, regenerate
those fonts with `python tools/Build-LocalizationFonts.py <font-source-directory>`
using Python with fontTools installed. The source directory needs the upstream
Noto Sans SC, Noto Sans JP and Noto Sans Arabic TTFs and license files named
`notosanssc.ttf`, `notosansjp.ttf`, `notosansarabic.ttf`, and the corresponding
`-OFL.txt` notices. Arabic labels are shaped locally for display in the addon.
