"""Sunnyside insan kaynaÄŸÄ±ndan oyun karakterleri Ã¼retir.

Kaynak: assets/sunnyside/Sunnyside_Human_4-6-8way_BETA.zip
        (aslÄ±nda .aseprite dosyasÄ±: 96x64 tuval, 310 kare, 4 yÃ¶n)

Ãœretilen:
    art/characters/<id>_walk.png   4 yÃ¶n x 4 kare, 24x24
    art/characters/<id>_idle.png   4 yÃ¶n x 4 kare, 24x24
    art/characters/<id>_frames.tres  Godot SpriteFrames

KullanÄ±m:
    python tools/build_character_sheets.py

Gereksinim: aseprite-reader, Pillow  (krita-mcp venv'inde kurulu)
"""

from __future__ import annotations

import colorsys
import sys
from pathlib import Path

from PIL import Image
from aseprite_reader import AsepriteFile

sys.path.insert(0, str(Path(__file__).parent))
from aseprite_export import cel_image  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "sunnyside" / "Sunnyside_Human_4-6-8way_BETA.zip"
OUT = ROOT / "art" / "characters"

FRAME = 24
# Karakterin tuval Ã¼zerindeki yeri: x 42..55, y 20..39
CROP = (36, 16, 36 + FRAME, 16 + FRAME)

# yÃ¶n -> (yÃ¼rÃ¼me etiketi, dinlenme etiketi)
DIRECTIONS = [
    ("down", "walk-s", "idle-s"),
    ("right", "walk-se", "idle-se"),
    ("up", "walk-n", "idle-n"),
    ("left", "walk-ne", "idle-ne"),
]

WALK_PICK = [0, 2, 4, 6]
IDLE_PICK = [0, 1, 2, 3]

# id, gÃ¶rÃ¼nen saÃ§ katmanÄ±, ten, gÃ¶mlek, saÃ§
CHARACTERS = [
    ("player",  "bowl hair", (0.86, 0.66, 0.50), (0.21, 0.27, 0.42), (0.25, 0.17, 0.14)),
    ("npc_01",  "bowl hair",   (0.70, 0.51, 0.38), (0.35, 0.30, 0.22), (0.55, 0.55, 0.58)),
    ("npc_02",  "bowl hair", (0.88, 0.70, 0.55), (0.85, 0.35, 0.32), (0.85, 0.70, 0.35)),
    ("npc_03",  "bowl hair",  (0.75, 0.55, 0.40), (0.90, 0.55, 0.20), (0.15, 0.11, 0.10)),
    ("npc_04",  "bowl hair", (0.90, 0.72, 0.58), (0.30, 0.65, 0.40), (0.45, 0.28, 0.15)),
    ("npc_05",  "bowl hair",  (0.92, 0.75, 0.62), (0.20, 0.60, 0.65), (0.90, 0.78, 0.45)),
    ("npc_06",  "bowl hair", (0.68, 0.48, 0.36), (0.45, 0.50, 0.30), (0.90, 0.90, 0.90)),
    ("npc_07",  "bowl hair",   (0.80, 0.60, 0.45), (0.90, 0.90, 0.88), (0.20, 0.14, 0.12)),
    ("npc_08",  "bowl hair", (0.72, 0.52, 0.40), (0.20, 0.25, 0.38), (0.10, 0.10, 0.12)),
    ("npc_09",  "bowl hair",  (0.82, 0.62, 0.46), (0.32, 0.50, 0.28), (0.40, 0.28, 0.16)),
    ("npc_10",  "bowl hair", (0.88, 0.68, 0.52), (0.50, 0.30, 0.60), (0.65, 0.30, 0.20)),
    ("npc_11",  "bowl hair",  (0.78, 0.58, 0.45), (0.85, 0.75, 0.30), (0.45, 0.30, 0.55)),
    ("npc_12",  "bowl hair",   (0.75, 0.56, 0.42), (0.28, 0.28, 0.30), (0.12, 0.10, 0.10)),
    # Telsiz ekibi (hayvanat bahcesi personeli). Kaynakta 4 yonlu yuruyuste yalniz
    # "bowl hair" cizili; digerleri bos kalir. Ayrim sac rengi + is kiyafetiyle.
    ("team_T1", "bowl hair", (0.80, 0.60, 0.46), (0.25, 0.38, 0.22), (0.42, 0.40, 0.40)),  # Eyyup, Sef
    ("team_T2", "bowl hair", (0.72, 0.52, 0.38), (0.62, 0.55, 0.35), (0.38, 0.24, 0.14)),  # Mehemmed, Izci
    ("team_T3", "bowl hair", (0.90, 0.72, 0.58), (0.92, 0.93, 0.95), (0.28, 0.17, 0.12)),  # Aysel, Veteriner
    ("team_T4", "bowl hair", (0.68, 0.48, 0.36), (0.16, 0.20, 0.32), (0.08, 0.08, 0.10)),  # Kenan, Guvenlik
    ("team_T5", "bowl hair", (0.86, 0.66, 0.50), (0.35, 0.55, 0.30), (0.72, 0.38, 0.18)),  # Halit, Bakici
    ("team_T6", "bowl hair", (0.76, 0.56, 0.42), (0.95, 0.55, 0.15), (0.12, 0.10, 0.10)),  # Bilal, Stajyer
]

HAIR_LAYERS = {"bowl hair", "short hair", "mop hair", "spikey hair", "curly hair", "long hair"}

# Kaynak referans parlaklÄ±klarÄ± (gÃ¶lgeleme oranÄ±nÄ± korumak iÃ§in)
SKIN_REF_V = 0.91    # (232,173,125)
SHIRT_REF_V = 0.39   # (55,68,100)
HAIR_REF_V = 0.46    # (117,61,58)


def hsv(rgb):
    return colorsys.rgb_to_hsv(rgb[0] / 255.0, rgb[1] / 255.0, rgb[2] / 255.0)


def retint(px, target, ref_v):
    """Kaynak parlaklÄ±k oranÄ±nÄ± koruyarak hedef renge boyar."""
    h, s, v = hsv(px)
    th, ts, tv = colorsys.rgb_to_hsv(target[0], target[1], target[2])
    nv = max(0.0, min(1.0, tv * (v / ref_v)))
    r, g, b = colorsys.hsv_to_rgb(th, ts, nv)
    return (int(r * 255), int(g * 255), int(b * 255), px[3])


def recolor_base(img, skin, shirt):
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            p = px[x, y]
            if p[3] == 0:
                continue
            h, s, v = hsv(p)
            if v < 0.18:
                continue  # kontur
            if 0.02 <= h <= 0.125 and s >= 0.18 and v >= 0.55:
                px[x, y] = retint(p, skin, SKIN_REF_V)
            elif 0.45 <= h <= 0.78 and s >= 0.12 and v < 0.60:
                px[x, y] = retint(p, shirt, SHIRT_REF_V)
    return out


def recolor_hair(img, hair):
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            p = px[x, y]
            if p[3] == 0:
                continue
            h, s, v = hsv(p)
            if v < 0.18:
                continue  # kontur
            if h <= 0.10 or h >= 0.90:
                px[x, y] = retint(p, hair, HAIR_REF_V)
    return out


def frame_image(af, frame_index, hair_layer, skin, shirt, hair):
    canvas = Image.new("RGBA", (af.header.width, af.header.height), (0, 0, 0, 0))
    for layer in af.layers:
        name = layer.layer_name
        if layer.layer_type != 0:
            continue
        # Sac katmanlari kaynakta gizli olabilir: secilen sac her zaman cizilir.
        if not layer.visible and not (name in HAIR_LAYERS and name == hair_layer):
            continue
        if name in ("bg", "guide"):
            continue
        if name in HAIR_LAYERS and name != hair_layer:
            continue
        got = cel_image(af, af.frames[frame_index], layer)
        if got is None:
            continue
        img, ox, oy = got
        if name == "base":
            img = recolor_base(img, skin, shirt)
        elif name in HAIR_LAYERS:
            img = recolor_hair(img, hair)
        canvas.alpha_composite(img, (ox, oy))
    return canvas.crop(CROP)


def build_sheet(af, kind, hair_layer, skin, shirt, hair):
    picks = WALK_PICK if kind == "walk" else IDLE_PICK
    sheet = Image.new("RGBA", (FRAME * 4, FRAME * 4), (0, 0, 0, 0))
    for row, (_dir, walk_tag, idle_tag) in enumerate(DIRECTIONS):
        tag = walk_tag if kind == "walk" else idle_tag
        t = next(x for x in af.tags if x.name == tag)
        for col, pick in enumerate(picks):
            idx = t.from_frame + pick
            sheet.alpha_composite(
                frame_image(af, idx, hair_layer, skin, shirt, hair),
                (col * FRAME, row * FRAME),
            )
    return sheet


def sprite_frames(char_id: str) -> str:
    """walk + idle sheet'lerinden Godot SpriteFrames kaynaÄŸÄ± Ã¼retir."""
    lines = [
        '[gd_resource type="SpriteFrames" load_steps=35 format=3]',
        "",
        f'[ext_resource type="Texture2D" path="res://art/characters/{char_id}_walk.png" id="1_walk"]',
        f'[ext_resource type="Texture2D" path="res://art/characters/{char_id}_idle.png" id="2_idle"]',
        "",
    ]

    dirs = [d[0] for d in DIRECTIONS]
    rid = 0
    atlas_ids = {}
    for kind, res in (("walk", "1_walk"), ("idle", "2_idle")):
        for row, d in enumerate(dirs):
            for col in range(4):
                rid += 1
                aid = f"atlas_{kind}_{d}_{col}"
                atlas_ids[(kind, d, col)] = aid
                lines += [
                    f'[sub_resource type="AtlasTexture" id="{aid}"]',
                    f'atlas = ExtResource("{res}")',
                    f"region = Rect2({col * FRAME}, {row * FRAME}, {FRAME}, {FRAME})",
                    "",
                ]

    anims = []
    for kind in ("walk", "idle"):
        for d in dirs:
            frames = ", ".join(
                '{ "duration": 1.0, "texture": SubResource("%s") }' % atlas_ids[(kind, d, c)]
                for c in range(4)
            )
            anims.append(
                '{\n"frames": [%s],\n"loop": true,\n"name": &"%s_%s",\n"speed": %.1f\n}'
                % (frames, kind, d, 10.0 if kind == "walk" else 5.0)
            )

    lines.append("[resource]")
    lines.append("animations = [" + ",\n".join(anims) + "]")
    lines.append("")
    return "\n".join(lines)


def main():
    if not SRC.exists():
        print(f"Kaynak yok: {SRC}")
        return 1

    OUT.mkdir(parents=True, exist_ok=True)
    af = AsepriteFile(SRC)

    only = set(sys.argv[1:])  # ornek: python tools/build_character_sheets.py team_T1 team_T2
    for char_id, hair_layer, skin, shirt, hair in CHARACTERS:
        if only and char_id not in only:
            continue
        walk = build_sheet(af, "walk", hair_layer, skin, shirt, hair)
        idle = build_sheet(af, "idle", hair_layer, skin, shirt, hair)
        walk.save(OUT / f"{char_id}_walk.png")
        idle.save(OUT / f"{char_id}_idle.png")
        (OUT / f"{char_id}_frames.tres").write_text(sprite_frames(char_id), encoding="utf-8")
        print(f"  {char_id}")

    print(f"{len(CHARACTERS)} karakter -> {OUT}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

