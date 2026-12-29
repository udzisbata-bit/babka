#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
walk_cycle.py — нарезка ЛИСТА АНИМАЦИИ (8 кадров ходьбы) в готовые спрайты с ровной подстановкой.

В отличие от extract_assets.py (одиночные иконки в плотном обтёсе) здесь важно,
чтобы ВСЕ кадры имели один размер холста и общую линию опоры (ступни), иначе
анимация в игре «прыгает». Скрипт: вырезает фон в альфу (chroma key), склеивает
разорванные части одного существа, а потом раскладывает каждый кадр на квадратный
холст --size с привязкой низа силуэта к нижней кромке (+ отступ --foot).

Примеры:
  python3 tools/walk_cycle.py sheet.jpg assets/sprites --prefix leshiy_walk \
      --rows 2 --cols 4 --size 200 --stand leshiy.png --gif /tmp/preview.gif

  --stand NAME   дополнительно сохранить плотный обтес одного «стендового» спрайта
                 (первый кадр) в том же стиле, что upyr.png/chert.png;
  --gif PATH     собрать зацикленный превью-GIF (для проверки тайминга, в игру не кладётся);
  --only N,M     взять только кадры с указанными номерами (0-базированные, по порядку чтения).

Зависимости: python3-pil, python3-numpy, python3-scipy.
"""

import argparse
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from extract_assets import (  # noqa: E402
    border_key, cluster_objects, despill, load_rgb, make_alpha, order_objects,
)


def tight_bbox(alpha_slice: np.ndarray):
    ys, xs = np.where(alpha_slice > 0.0)
    if len(xs) == 0:
        return None
    return int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())


def tile_rgba(rgb, alpha, labels, obj, pad):
    """Плотный обтёс одного тайла (RGBA, float alpha 0..1)."""
    sel = (labels == obj["labels"]) & (alpha > 0.0)
    bb = tight_bbox(sel)
    if bb is None:
        return None
    x0, y0, x1, y1 = bb
    x0 = max(0, x0 - pad); y0 = max(0, y0 - pad)
    x1 = min(alpha.shape[1] - 1, x1 + pad); y1 = min(alpha.shape[0] - 1, y1 + pad)
    a = alpha[y0:y1 + 1, x0:x1 + 1][..., None]
    return np.dstack([rgb[y0:y1 + 1, x0:x1 + 1], a])


def resize_rgba(tile: np.ndarray, new_h: int, new_w: int) -> np.ndarray:
    """Resize RGBA с учётом альфы (иначе на прозрачных краях появляются тёмные ореолы)."""
    h, w = tile.shape[:2]
    if new_h == h and new_w == w:
        return tile
    a = tile[..., 3]
    a_new = ndimage.zoom(a, (new_h / float(h), new_w / float(w)), order=1, mode="nearest")
    a_new = np.clip(a_new, 0.0, 1.0)
    out = np.zeros((a_new.shape[0], a_new.shape[1], 4), np.float32)
    denom = np.maximum(a_new, 1e-4)
    for c in range(3):
        num = ndimage.zoom(tile[..., c] * a, (new_h / float(h), new_w / float(w)), order=1, mode="nearest")
        out[..., c] = np.clip(num / denom, 0, 255)
    out[..., 3] = a_new
    return out


def to_pil(tile: np.ndarray) -> Image.Image:
    return Image.fromarray(np.dstack([np.clip(tile[..., :3], 0, 255), tile[..., 3] * 255.0]).astype(np.uint8), "RGBA")


def mount(tiles, size: int, foot: int):
    """Все кадры на общий квадратный холст: низ силуэта на одну линию, центр по X."""
    max_h = max(t.shape[0] for t in tiles)
    max_w = max(t.shape[1] for t in tiles)
    scale = float(size - 2 * foot) / float(max(max_h, max_w))
    frames = []
    for t in tiles:
        rt = resize_rgba(t, max(1, int(round(t.shape[0] * scale))), max(1, int(round(t.shape[1] * scale))))
        im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        a = np.asarray(rt)[..., 3]
        bb = tight_bbox(a)
        x0, y0, x1, y1 = bb
        crop = rt[y0:y1 + 1]
        cx = int(round((size - crop.shape[1]) / 2.0))
        cy = size - foot - crop.shape[0]
        rgba = np.dstack([np.clip(crop[..., :3], 0, 255), crop[..., 3] * 255.0]).astype(np.uint8)
        im.alpha_composite(Image.fromarray(rgba, "RGBA"), (cx, max(0, cy)))
        frames.append(im)
    return frames


def main():
    p = argparse.ArgumentParser()
    p.add_argument("sheet")
    p.add_argument("out_dir")
    p.add_argument("--prefix", required=True, help="имена кадров: <prefix>_0.png, <prefix>_1.png, ...")
    p.add_argument("--key", default="auto", help="auto или r,g,b")
    p.add_argument("--rows", type=int, default=2)
    p.add_argument("--cols", type=int, default=4)
    p.add_argument("--size", type=int, default=200, help="сторона квадратного холста кадра, px")
    p.add_argument("--foot", type=int, default=6, help="отступ ступней от нижней кромки холста, px")
    p.add_argument("--stand", default="", help="доп. файл плотного обтёса первого кадра (стендовый спрайт)")
    p.add_argument("--stand-h", dest="stand_h", type=int, default=512, help="высота стендового спрайта, px")
    p.add_argument("--gif", default="", help="path для превью-GIF")
    p.add_argument("--fps", type=float, default=10.0, help="кадров/сек в превью-GIF")
    p.add_argument("--only", default="", help="номера кадров через запятую (0-базированные)")
    p.add_argument("--lo", type=float, default=22.0)
    p.add_argument("--hi", type=float, default=70.0)
    p.add_argument("--min-area", type=int, default=1200)
    p.add_argument("--link", type=int, default=26)
    p.add_argument("--pad", type=int, default=3)
    p.add_argument("--erode", type=int, default=1)
    p.add_argument("--feather", type=float, default=0.9)
    p.add_argument("--holes", type=float, default=42.0, help="убивать белый ключ в замкнутых просветах между лапами")
    args = p.parse_args()

    rgb = load_rgb(args.sheet)
    key = np.array([float(v) for v in args.key.split(",")], np.float32) if args.key != "auto" else border_key(rgb)
    alpha, dist, _bg = make_alpha(rgb, key, args.lo, args.hi, True, args.erode, args.feather, args.holes)
    opaque = alpha >= 0.5
    rgb = despill(rgb, key, opaque, dist, args.hi)

    expect = args.rows * args.cols
    labels, objs = cluster_objects(opaque, args.min_area, args.link)
    if len(objs) != expect:
        for link in (args.link // 2, args.link // 4, 2):
            if link < 1:
                break
            labels, objs = cluster_objects(opaque, args.min_area, link)
            if len(objs) == expect:
                break
    objs = order_objects(objs, args.rows, args.cols)
    print("key=%s found=%d (ожидалось %d)" % (np.round(key).astype(int).tolist(), len(objs), expect))
    if len(objs) != expect:
        print("КАДРОВ НАЙДЕНО ДРУГОЕ ЧИСЛО — подбери --link / --min-area / --rows/--cols", file=sys.stderr)
        for i, o in enumerate(objs):
            print("  #%d area=%d bbox=%s" % (i, o["area"], o["bbox"]))
        sys.exit(1)

    want = [int(v) for v in args.only.split(",") if v.strip() != ""] if args.only else list(range(len(objs)))
    tiles = []
    for i in want:
        t = tile_rgba(rgb, alpha, labels, objs[i], args.pad)
        if t is None:
            sys.exit("кадр #%d пустой" % i)
        tiles.append(t)
        print("  #%d tight %dx%d" % (i, t.shape[1], t.shape[0]))

    frames = mount(tiles, args.size, args.foot)
    os.makedirs(args.out_dir, exist_ok=True)
    for n, im in enumerate(frames):
        out = os.path.join(args.out_dir, "%s_%d.png" % (args.prefix, n))
        im.save(out, optimize=True)
        print("  -> %s %dx%d" % (out, im.width, im.height))

    if args.stand:
        t = tiles[0]
        scale = float(args.stand_h) / float(t.shape[0])
        im = resize_rgba(t, args.stand_h, max(1, int(round(t.shape[1] * scale))))
        im = to_pil(im)
        out = os.path.join(args.out_dir, args.stand)
        im.save(out, optimize=True)
        print("  -> %s %dx%d (стендовый)" % (out, im.width, im.height))

    if args.gif:
        dur = int(round(1000.0 / max(args.fps, 1.0)))
        canvas = []
        for im in frames:
            bg = Image.new("RGBA", im.size, (28, 24, 34, 255))
            bg.alpha_composite(im)
            canvas.append(bg.convert("P", palette=Image.ADAPTIVE))
        if args.gif.lower().endswith(".webp"):
            frames[0].save(args.gif, save_all=True, append_images=frames[1:], duration=dur, loop=0)
        else:
            canvas[0].save(args.gif, save_all=True, append_images=canvas[1:], duration=dur, loop=0, optimize=True)
        print("  -> %s (%d кадров, %.1f fps)" % (args.gif, len(frames), args.fps))


if __name__ == "__main__":
    main()
