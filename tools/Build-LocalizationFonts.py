"""Build the bundled static fonts from upstream Noto TTFs and OFL notices."""

import csv
from pathlib import Path
import sys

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
    with Path("localization/additional-languages.tsv").open(encoding="utf-8", newline="") as stream:
        translations = list(csv.reader(stream, delimiter="\t"))[1:]
    with Path("localization/dynamic-messages.tsv").open(encoding="utf-8", newline="") as stream:
        translations.extend(row[:1] + row[6:] for row in list(csv.reader(stream, delimiter="\t"))[1:])
    keyed = {}
    for batch in ("shared-content.tsv", "warlock-area.tsv", "resource-tour.tsv"):
        with Path("localization", batch).open(encoding="utf-8", newline="") as stream:
            for row in csv.DictReader(stream, delimiter="\t"):
                for locale, message in row.items():
                    if locale not in {"ID", "English"}:
                        keyed.setdefault(locale, set()).update(ord(char) for char in message if not char.isspace())
    shared = set(range(32, 0x0250)) | set(range(0x0400, 0x0530)) | set(range(0x2000, 0x2070))
    shared.update({0x2713, 0x2717, 0x2190, 0x2192})
    for source, name, columns, native_name, extra in [
        ("notosanssc", "Chinese", (1,), "简体中文", set()),
        ("notosansjp", "Japanese", (6,), "日本語", set()),
        ("notosans", "Latin", (2,), "РусскийRomânășțȘȚItaliano", set()),
        ("notosansarabic", "Arabic", (7,), "العربية", set(range(0x0600, 0x0700)) | set(range(0xFB50, 0xFEFF))),
    ]:
        required = {ord(char) for row in translations for column in columns for char in row[column] if not char.isspace()}
        locale = {"Chinese": "zhcn", "Japanese": "ja", "Arabic": "ar", "Latin": "ru"}[name]
        required.update(keyed.get(locale, ()))
        required.update(map(ord, native_name))
        cmap = build_font(source_directory / (source + ".ttf"), output / (name + ".ttf"), name, shared | required | extra)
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
