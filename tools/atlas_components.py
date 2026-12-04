from PIL import Image
import sys
from collections import deque

SRC = r"C:\Users\eypal\KayipPiton\assets\sunnyside\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_ASSET_PACK_V2.1\Sunnyside_World_Assets\Tileset\spr_tileset_sunnysideworld_16px.png"
im = Image.open(SRC).convert("RGBA")
W, H = im.size
px = im.load()

# alpha mask
mask = bytearray(W * H)
for y in range(H):
    for x in range(W):
        if px[x, y][3] > 20:
            mask[y * W + x] = 1

seen = bytearray(W * H)
comps = []
for y in range(H):
    for x in range(W):
        i = y * W + x
        if not mask[i] or seen[i]:
            continue
        q = deque([(x, y)])
        seen[i] = 1
        minx = maxx = x
        miny = maxy = y
        n = 0
        rs = gs = bs = 0
        while q:
            cx, cy = q.popleft()
            n += 1
            if cx < minx: minx = cx
            if cx > maxx: maxx = cx
            if cy < miny: miny = cy
            if cy > maxy: maxy = cy
            r, g, b, _a = px[cx, cy]
            rs += r; gs += g; bs += b
            for dx, dy in ((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)):
                nx, ny = cx + dx, cy + dy
                if 0 <= nx < W and 0 <= ny < H:
                    j = ny * W + nx
                    if mask[j] and not seen[j]:
                        seen[j] = 1
                        q.append((nx, ny))
        bw = maxx - minx + 1
        bh = maxy - miny + 1
        comps.append((n, minx, miny, maxx, maxy, bw, bh, rs // n, gs // n, bs // n))

comps.sort(key=lambda c: (c[2] // 16, c[1] // 16, -c[0]))
print(f"total comps {len(comps)}")
for c in comps:
    n, x0, y0, x1, y1, w, h, r, g, b = c
    if n < 120:
        continue
    # skip pure-white/black icons noise
    print(f"{n:6d}  px=({x0:4d},{y0:4d}) size={w:3d}x{h:3d}  tile=({x0//16},{y0//16})  avg=({r:3d},{g:3d},{b:3d})")
