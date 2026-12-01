import math
import os
from collections import deque
from PIL import Image

ART_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "public", "assets", "art"))
OUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "public", "assets", "game"))


def generate_normal_map(img: Image.Image, strength: float = 2.6) -> Image.Image:
    """Computes an RGB tangent-space Sobel normal map from an RGBA image's luminance."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    gray = [[0.0] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
            gray[y][x] = lum * (a / 255.0)

    out = Image.new("RGB", (w, h), (128, 128, 255))
    opx = out.load()
    for y in range(h):
        ym = (y - 1) % h
        yp = (y + 1) % h
        for x in range(w):
            xm = (x - 1) % w
            xp = (x + 1) % w
            tl = gray[ym][xm]
            tc = gray[ym][x]
            tr = gray[ym][xp]
            ml = gray[y][xm]
            mr = gray[y][xp]
            bl = gray[yp][xm]
            bc = gray[yp][x]
            br = gray[yp][xp]

            dx = (tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl)
            dy = (bl + 2.0 * bc + br) - (tl + 2.0 * tc + tr)

            nx = -dx * strength
            ny = -dy * strength
            nz = 1.0
            length = math.sqrt(nx * nx + ny * ny + nz * nz)
            nx /= length
            ny /= length
            nz /= length

            opx[x, y] = (
                max(0, min(255, int((nx * 0.5 + 0.5) * 255))),
                max(0, min(255, int((ny * 0.5 + 0.5) * 255))),
                max(0, min(255, int((nz * 0.5 + 0.5) * 255))),
            )
    return out


def remove_green_bg(img: Image.Image) -> Image.Image:
    """Flood-fill chroma-key removal from image borders with green-spill suppression."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()

    def is_bg(r: int, g: int, b: int) -> bool:
        return g > 75 and g > max(r, b) * 1.18 and (g - max(r, b)) > 24

    visited = [[False] * w for _ in range(h)]
    q: deque[tuple[int, int]] = deque()

    for x in range(w):
        for y in (0, h - 1):
            r, g, b, _ = px[x, y]
            if is_bg(r, g, b):
                visited[y][x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not visited[y][x]:
                r, g, b, _ = px[x, y]
                if is_bg(r, g, b):
                    visited[y][x] = True
                    q.append((x, y))

    while q:
        cx, cy = q.popleft()
        px[cx, cy] = (0, 0, 0, 0)
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nx, ny = cx + dx, cy + dy
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                r, g, b, _ = px[nx, ny]
                if is_bg(r, g, b):
                    visited[ny][nx] = True
                    q.append((nx, ny))

    # Secondary cleanup: remove isolated interior green holes + despill edges
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            max_rb = max(r, b)
            if g > 110 and g > max_rb * 1.38 and (g - max_rb) > 48:
                px[x, y] = (0, 0, 0, 0)
            elif g > max_rb + 12:
                # Feather edge alpha if adjacent to transparent pixel
                near_trans = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] == 0:
                        near_trans = True
                        break
                new_g = min(g, max_rb + 6)
                new_a = int(a * 0.65) if near_trans else a
                px[x, y] = (r, new_g, b, new_a)

    return rgba


def crop_and_fit(rgba: Image.Image, target_size: int, margin_ratio: float = 0.08) -> Image.Image:
    bbox = rgba.getbbox()
    if bbox is None:
        return rgba.resize((target_size, target_size), Image.Resampling.LANCZOS)
    cropped = rgba.crop(bbox)
    cw, ch = cropped.size
    inner = int(target_size * (1.0 - 2.0 * margin_ratio))
    scale = min(inner / max(1, cw), inner / max(1, ch))
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
    canvas.paste(resized, ((target_size - nw) // 2, (target_size - nh) // 2), resized)
    return canvas


def process_all():
    os.makedirs(OUT_DIR, exist_ok=True)

    # 1. Cathedral background (960x540 + normal map)
    bg_src = os.path.join(ART_DIR, "bg-cathedral.png")
    bg = Image.open(bg_src).convert("RGB").resize((960, 540), Image.Resampling.LANCZOS)
    bg.save(os.path.join(OUT_DIR, "bg-cathedral.png"))
    generate_normal_map(bg, strength=1.4).save(os.path.join(OUT_DIR, "bg-cathedral_n.png"))
    print("Processed bg-cathedral (960x540)")

    # 2. Seamless carved stone tile (128x128 + normal map)
    tile_src = os.path.join(ART_DIR, "tile-stone-raw.png")
    tile = Image.open(tile_src).convert("RGB").resize((128, 128), Image.Resampling.LANCZOS)
    tile.save(os.path.join(OUT_DIR, "tile-stone.png"))
    generate_normal_map(tile, strength=3.4).save(os.path.join(OUT_DIR, "tile-stone_n.png"))
    print("Processed tile-stone (128x128)")

    # 3. Character & enemy sprites (chroma-keyed RGBA + normal map)
    sprites = [
        ("hero-x-raw.png", "hero-x", 128, 2.2),
        ("boss-mirror-raw.png", "boss-mirror", 192, 2.6),
        ("enemy-mirror-raw.png", "enemy-mirror", 128, 2.4),
        ("enemy-sentinel-raw.png", "enemy-sentinel", 128, 2.6),
    ]
    for src_name, dst_base, size, norm_strength in sprites:
        src_path = os.path.join(ART_DIR, src_name)
        raw = Image.open(src_path)
        keyed = remove_green_bg(raw)
        fitted = crop_and_fit(keyed, size)
        fitted.save(os.path.join(OUT_DIR, f"{dst_base}.png"))
        generate_normal_map(fitted, strength=norm_strength).save(
            os.path.join(OUT_DIR, f"{dst_base}_n.png")
        )
        print(f"Processed {dst_base} ({size}x{size})")


if __name__ == "__main__":
    process_all()
