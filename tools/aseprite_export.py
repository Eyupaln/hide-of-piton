"""Sunnyside .aseprite dosyasından kareleri PNG olarak çıkarır.

aseprite-reader bağlantılı cel (linked cel) ve grup katmanlarını
desteklemediği için küçük bir birleştirici içeriyor.

Kullanım:
    python tools/aseprite_export.py <girdi.aseprite> <cikti_klasoru>
"""

import sys
from pathlib import Path

from PIL import Image
from aseprite_reader import AsepriteFile
from aseprite_reader import utils


def cel_image(af, frame, layer):
    cel = af.cel(frame, layer)
    if cel is None:
        return None

    if cel.cel_type == 1:
        target = af.frames[cel.linked_frame_position]
        cel = af.cel(target, layer)
        if cel is None:
            return None

    if cel.cel_type != 2:
        return None

    data = utils.decompress_image_data(cel.compressed_image_data)
    pixels = utils.image_data_to_pixels(af, data)
    img = Image.new("RGBA", (cel.width, cel.height))
    img.putdata(pixels)
    return img, cel.x_position, cel.y_position


def render_frame(af, frame):
    canvas = Image.new("RGBA", (af.header.width, af.header.height), (0, 0, 0, 0))
    for layer in af.layers:
        if not layer.visible or layer.layer_type != 0:
            continue
        if layer.layer_name in ("bg", "guide"):
            continue
        got = cel_image(af, frame, layer)
        if got is None:
            continue
        img, x, y = got
        canvas.alpha_composite(img, (x, y))
    return canvas


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 1

    src = Path(sys.argv[1])
    out = Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)

    af = AsepriteFile(src)
    print(f"{len(af.frames)} kare, tuval {af.header.width}x{af.header.height}")

    for tag in af.tags:
        for i in range(tag.from_frame, tag.to_frame + 1):
            img = render_frame(af, af.frames[i])
            img.save(out / f"{tag.name}_{i - tag.from_frame:02d}.png")

    print(f"yazıldı -> {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
