# Original Classic artwork

The Classic backdrop and talent-tree art use the original sources listed below.

- `ClassicBackdrop.jpg`: Blizzard Entertainment's original coastal-cliff concept artwork, archived as `Vanilla/Vanilla-Wallpaper-03.bmp` in [ArchiveCraft's Vanilla wallpaper collection](https://archivecraft.com/download-house/). Cropped to the scenery to exclude the archive wallpaper bars. Original archive: https://archivecraft.com/wp-content/uploads/downloads/wallpapers/archivecraft_vanilla_wallpapers_20120307.zip . Artwork remains copyrighted by Blizzard Entertainment.
- `CLASS-INDEX.jpg`: original Classic talent-interface artwork, served by Wowhead's asset CDN: `https://wow.zamimg.com/images/wow/talents/backgrounds/classic/ID.jpg`. Tree order and IDs are listed below. Artwork remains copyrighted by Blizzard Entertainment.
- The `.jpg` originals live in `tools/talent-preview/media`; only the browser preview uses them.
- `.tga` files contain the same artwork resized to power-of-two dimensions and converted to uncompressed BGRA for the game client. `tools/Convert-ClassicTheme.ps1` reproduces the conversion. Fading is applied by the UI, not painted into the images.
- Native buttons reference the client's `Interface\Buttons\UI-Panel-Button-Up`, `Down`, and `Highlight` textures. Browser buttons approximate these controls with CSS bevels and red/gold colors.

## Jade mist journal

The built-in ImageGen tool generated the original backdrop for My Logs and Optimization. `JadeMistJournal.tga` is the 1024 × 512 BGRA game texture.

> Original atmospheric raster texture for a fantasy MMORPG dungeon journal interior, wide 3:2. East Asian ink-wash paper landscape, pale celadon wisps of mist curling around dark ink-green distant mountain silhouettes near the lower corners. Jade-black and green-black atmospheric negative space at the center and upper half for bright text on top. Restrained soft contrast, subdued emerald and desaturated celadon, no blue or orange, subtle paper tooth. No characters, architecture, borders, lettering, UI, logos, or identifiable franchise assets. Entire image is one continuous backdrop, attractive as a narrow vertical crop as well as a landscape pane. Full-bleed.

## Professions papyrus

- `ProfessionsPapyrus.tga` is an original texture generated with the built-in ImageGen tool and converted to 1024 × 512 BGRA with transparent tears.
- `CaesarDressing-Regular.ttf` is [Caesar Dressing by Open Window](https://fonts.google.com/specimen/Caesar+Dressing), bundled under the [SIL Open Font License](CaesarDressing-OFL.txt).

ImageGen prompt

> Create an original isolated torn ancient Egyptian papyrus manuscript sheet for an in-game UI background, landscape about 2:1, flat front-facing with near-orthographic edges. Blank light warm ochre writing area over the central 80%, with visible real crosswoven papyrus fibers, scattered dark dust speckles and dry silt caught in fibers, cracks and age spots concentrated near the edge. Strong organic ripped silhouette with layered fringed fibers, a few deep irregular missing edge notches, worn corners and small crumbled breaks; maximum tear depth 7% of width, leave wide clear center for readable overlay text. Faint faded Egyptian geometric ink border fragments along the edges only, resting flat. Fill frame with the sheet leaving a tiny transparent gutter. Transparent alpha outside sheet and inside missing tears. No scene, no objects, no rectangular background, no shadows outside sheet, no actual writing or modern text.

| Class | Tree 1 | Tree 2 | Tree 3 |
|---|---|---|---|
| Druid | 283 Balance | 281 Feral | 282 Restoration |
| Hunter | 361 Beast Mastery | 363 Marksmanship | 362 Survival |
| Mage | 81 Arcane | 41 Fire | 61 Frost |
| Paladin | 382 Holy | 383 Protection | 381 Retribution |
| Priest | 201 Discipline | 202 Holy | 203 Shadow |
| Rogue | 182 Assassination | 181 Combat | 183 Subtlety |
| Shaman | 261 Elemental | 263 Enhancement | 262 Restoration |
| Warlock | 302 Affliction | 303 Demonology | 301 Destruction |
| Warrior | 161 Arms | 164 Fury | 163 Protection |

These are Classic tree backgrounds, not newly drawn build-specific backgrounds or VFX-off borders. All files are local; no external image request is required while viewing the addon or its preview.
