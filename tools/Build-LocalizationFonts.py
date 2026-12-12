"""Build the bundled static fonts from upstream Noto TTFs and OFL notices."""

import csv
from pathlib import Path
import sys
import unicodedata

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont


def build_font(source, output, name, characters):
    with TTFont(source) as font:
        weights = {axis.axisTag: axis.defaultValue for axis in font["fvar"].axes}
        weights["wght"] = 400
        instantiateVariableFont(font, weights, inplace=True)
        options = subset.Options()
        options.name_IDs = ["*"]
        if name == "Latin":
            # Keep the outline-only build free of TrueType rasterizer instructions.
            options.hinting = False
        subsetter = subset.Subsetter(options=options)
        subsetter.populate(unicodes=characters)
        subsetter.subset(font)
        names = {
            1: "Forever Coaching " + name,
            2: "Regular",
            4: "Forever Coaching " + name,
            6: "ForeverCoaching" + name,
            16: "Forever Coaching " + name,
            17: "Regular",
        }
        for record in font["name"].names:
            if record.nameID in names:
                record.string = names[record.nameID].encode(record.getEncoding())
        font.save(output)
        return font.getBestCmap()


def main(source_directory, fonts_only=False):
    output = Path("addons/ForeverCoaching/Media/Fonts")
    output.mkdir(parents=True, exist_ok=True)
    scripts = {"Simplified Chinese": "Chinese", "zhcn": "Chinese", "Japanese": "Japanese", "ja": "Japanese",
               "Arabic": "Arabic", "ar": "Arabic"}
    characters = {name: set() for name in ("Latin", "Chinese", "Japanese", "Arabic")}
    for batch in Path("localization").glob("*.tsv"):
        with batch.open(encoding="utf-8", newline="") as stream:
            for row in csv.DictReader(stream, delimiter="\t"):
                for locale, message in row.items():
                    if locale not in {"ID", "English"}:
                        characters[scripts.get(locale, "Latin")].update(
                            ord(char) for char in unicodedata.normalize("NFC", message) if not char.isspace()
                        )
    shared = set(range(32, 0x0250)) | set(range(0x0400, 0x0530)) | set(range(0x2000, 0x2070))
    shared.update({0x2713, 0x2717, 0x2190, 0x2192})
    for source, name, native_names, extra in [
        ("notosanssc", "Chinese", "简体中文", set()),
        ("notosansjp", "Japanese", "日本語", set()),
        ("notosans", "Latin", "EnglishRomânăEspañolFrançaisDeutschPortuguêsItalianoРусскийDanskNorsk bokmålSvenskaĂÂÎȘȚăâîșțéèêñüöäßçãõåøæ", set()),
        ("notosansarabic", "Arabic", "العربية", set(range(0x0600, 0x0700)) | set(range(0xFB50, 0xFEFF))),
    ]:
        required = characters[name] | set(map(ord, native_names))
        filename = "LatinStatic.ttf" if name == "Latin" else name + ".ttf"
        cmap = build_font(source_directory / (source + ".ttf"), output / filename, name, shared | required | extra)
        missing = required - set(cmap)
        if missing:
            raise ValueError(f"{name} font is missing {''.join(map(chr, sorted(missing)))}")
        if name == "Arabic" and not set(range(0xFE80, 0xFEF5)).issubset(cmap):
            raise ValueError("Arabic font is missing contextual presentation forms")
        if not fonts_only or not (output / (name + "-OFL.txt")).exists():
            license_text = (source_directory / (source + "-OFL.txt")).read_text(encoding="utf-8")
            (output / (name + "-OFL.txt")).write_text(
                "\n".join(line.rstrip() for line in license_text.splitlines()) + "\n", encoding="utf-8"
            )


if __name__ == "__main__":
    main(Path(sys.argv[1]), fonts_only="--fonts-only" in sys.argv[2:])
