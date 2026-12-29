#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
walk_cycle.py — нарезка ЛИСТА АНИМАЦИИ (ходы/удары, 1 или несколько серий) в готовые
спрайты с ровной подстановкой: общий квадратный холст + общая линия опоры (ступни).

В отличие от extract_assets.py (одиночные иконки в плотном обтёсе) здесь важно,
чтобы ВСЕ кадры имели один размер холста и общую линию опоры (ступни), иначе
анимация в игре «прыгает». Скрипт: вырезает фон в альфу (chroma key), склеивает
разорванные части одного существа, а потом раскладывает каждый кадр на квадратный
холст --size с привязкой низа силуэта к нижней кромке (+ отступ --foot).

Примеры:
  python3 tools/walk_cycle.py sheet.jpg assets/sprites --prefix leshiy_walk \
      --rows 2 --cols 4 --size 200 --stand leshiy.png --gif /tmp/preview.gif

  python3 tools/walk_cycle.py babka.jpg assets/sprites --sets "babka_walk_:8,babka_attack_:6" \
      --size 224 --foot 8 --gif /tmp/babka.gif --fps 11,30

  --sets "prefix:count,..."  несколько СЕРИЙ в одном листе (по рядам сверху вниз); все серии
                 получают общий холст и общую линию опоры, поэтому переход «ходьба -> удар»
                 идёт без скачка масштаба; --fps тогда списком через запятую (по серии);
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


def frame_name(prefix, n):
    """Имя файла ровно в том формате, который ждёт SpriteCache.get_frames(prefix, count)."""
    return "%s%d.png" % (prefix, n) if prefix.endswith("_") else "%s_%d.png" % (prefix, n)


def parse_sets(args):
    """Набор серий в одном листе: --sets "babka_walk_:8,babka_attack_:6" (порядок = ряды сверху вниз)."""
    if args.sets:
        out = []
        for chunk in args.sets.split(","):
            chunk = chunk.strip()
            if not chunk:
                continue
            prefix, _, cnt = chunk.rpartition(":")
            out.append((prefix.strip(), int(cnt)))
        return out
    if not args.prefix:
        sys.exit("нужно --prefix NAME или --sets \"name:count,name:count\"")
    return [(args.prefix, max(args.rows, 1) * max(args.cols, 1))]


def main():
    p = argparse.ArgumentParser()
    p.add_argument("sheet")
    p.add_argument("out_dir")
    p.add_argument("--prefix", default="", help="имена кадров: <prefix>_0.png, <prefix>_1.png, ...")
    p.add_argument("--sets", default="", help="несколько серий в листе по рядам: \"babka_walk_:8,babka_attack_:6\"")
    p.add_argument("--key", default="auto", help="auto или r,g,b")
    p.add_argument("--rows", type=int, default=2)
    p.add_argument("--cols", type=int, default=4)
    p.add_argument("--size", type=int, default=200, help="сторона квадратного холста кадра, px")
    p.add_argument("--foot", type=int, default=6, help="отступ ступней от нижней кромки холста, px")
    p.add_argument("--stand", default="", help="доп. файл плотного обтёса первого кадра (стендовый спрайт)")
    p.add_argument("--stand-h", dest="stand_h", type=int, default=512, help="высота стендового спрайта, px")
    p.add_argument("--gif", default="", help="path для превью-GIF")
    p.add_argument("--fps", default="10.0", help="кадров/сек в превью-GIF; для --sets список через запятую")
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

    sets = parse_sets(args)
    expect = sum(c for _, c in sets)
    labels, objs = cluster_objects(opaque, args.min_area, args.link)
    if len(objs) != expect:
        for link in (args.link // 2, args.link // 4, 2):
            if link < 1:
                break
            labels, objs = cluster_objects(opaque, args.min_area, link)
            if len(objs) == expect:
                break
    objs = order_objects(objs, max(len(sets), 1), max(c for _, c in sets))
    print("key=%s found=%d (ожидалось %d)" % (np.round(key).astype(int).tolist(), len(objs), expect))
    if len(objs) != expect:
        print("КАДРОВ НАЙДЕНО ДРУГОЕ ЧИСЛО — подбери --link / --min-area / --rows/--cols", file=sys.stderr)
        for i, o in enumerate(objs):
            print("  #%d area=%d bbox=%s row=%s" % (i, o["area"], o["bbox"], o.get("row")))
        sys.exit(1)

    by_row = {}
    for i, o in enumerate(objs):
        by_row.setdefault(int(o.get("row", 0)), []).append(i)
    groups = []
    for ri, (prefix, count) in enumerate(sets):
        idxs = sorted(by_row.get(ri, []), key=lambda i: objs[i]["bbox"][0])
        if len(idxs) != count:
            print("ряд %d (%s): найдено %d кадров, ожидалось %d — подбери --link/--min-area/порядки рядов"
                  % (ri, prefix, len(idxs), count), file=sys.stderr)
            sys.exit(1)
        groups.append((prefix, idxs))
    if args.only and len(groups) == 1:
        groups = [(groups[0][0], [int(v) for v in args.only.split(",") if v.strip() != ""])]

    tiles, owner = [], []
    for gi, (prefix, idxs) in enumerate(groups):
        for i in idxs:
            t = tile_rgba(rgb, alpha, labels, objs[i], args.pad)
            if t is None:
                sys.exit("кадр #%d пустой" % i)
            tiles.append(t)
            owner.append(gi)
            print("  %s #%d tight %dx%d" % (prefix, i, t.shape[1], t.shape[0]))

    # общий холст и общая линия опоры для ВСЕХ серий листа: переход «ходьба -> удар» без скачка масштаба
    frames = mount(tiles, args.size, args.foot)
    os.makedirs(args.out_dir, exist_ok=True)
    counters, per_set = {}, {}
    for gi, im in enumerate(frames):
        prefix = groups[owner[gi]][0]
        n = counters.get(prefix, 0)
        counters[prefix] = n + 1
        out = os.path.join(args.out_dir, frame_name(prefix, n))
        im.save(out, optimize=True)
        per_set.setdefault(prefix, []).append(im)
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
        fps_list = [float(v) for v in str(args.fps).split(",") if v.strip() != ""]
        names = list(per_set.keys())
        for si, name in enumerate(names):
            fps = fps_list[si] if si < len(fps_list) else fps_list[-1]
            stem, ext = os.path.splitext(args.gif)
            path = args.gif if len(names) == 1 else "%s_%s%s" % (stem, name, ext)
            write_anim(per_set[name], path, fps)
            print("  -> %s (%d кадров, %.1f fps)" % (path, len(per_set[name]), fps))


def write_anim(frames, path, fps):
    dur = int(round(1000.0 / max(fps, 1.0)))
    if path.lower().endswith(".webp"):
        frames[0].save(path, save_all=True, append_images=frames[1:], duration=dur, loop=0)
        return
    padded = []
    for im in frames:
        bg = Image.new("RGBA", im.size, (28, 24, 34, 255))
        bg.alpha_composite(im)
        padded.append(bg.convert("P", palette=Image.ADAPTIVE))
    padded[0].save(path, save_all=True, append_images=padded[1:], duration=dur, loop=0, optimize=True)


if __name__ == "__main__":
    main()
