#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
extract_assets.py — нарезка спрайтов из сгенерированных листов (chroma key).

AI-листы приходят с однотонным фоном (зелёный / маджента / белый) и подписями-цифрами.
Скрипт: убирает фон в альфу, давит цветную кайму по краям, склеивает разорванные части
одного объекта (искры, волны, миска), отбрасывает мелкие подписи, режет на тайлы
и сохраняет PNG с прозрачностью в нужную папку assets/.

Примеры:
  python3 tools/extract_assets.py cat.jpg   babka/assets/sprites --key auto --names cat.png
  python3 tools/extract_assets.py iso.jpg   babka/assets/sprites/base --key auto --max 384 \
      --names kitchen.png,stash.png,...

Зависимости: python3-pil, python3-numpy, python3-scipy.
"""

import argparse
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage


def border_key(a: np.ndarray) -> np.ndarray:
    """Медианный цвет каёмки = цвет ключа (фона)."""
    b = 6
    ring = np.concatenate([
        a[:b].reshape(-1, 3), a[-b:].reshape(-1, 3),
        a[:, :b].reshape(-1, 3), a[:, -b:].reshape(-1, 3),
    ])
    return np.median(ring, axis=0)


def load_rgb(path: str):
    im = Image.open(path).convert("RGB")
    return np.asarray(im).astype(np.float32)


def make_alpha(rgb: np.ndarray, key: np.ndarray, lo: float, hi: float, flood: bool = False,
               erode: int = 1, feather: float = 0.9, holes: float = 0.0):
    """alpha=0 там, где фон. flood=True — фон = светлые пиксели, связанные с краем
    (нужно для белых листов, чтобы не «пробить» светлые детали самого спрайта)."""
    dist = np.sqrt(((rgb - key) ** 2).sum(axis=-1))
    alpha = np.clip((dist - lo) / max(hi - lo, 1e-3), 0.0, 1.0)
    bg = np.zeros(dist.shape, bool)
    if flood:
        # фон = только то, что «вытекает» с края листа: глаза/дым/светлые детали внутри не трогаем
        lab, _ = ndimage.label(dist < hi)
        border_labels = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]])))
        border_labels.discard(0)
        if border_labels:
            bg = np.isin(lab, list(border_labels))
        if holes > 0:
            # «дырки»: цвет ключа в просветах между полками/лапами — маленькие связные пятна
            lab2, _ = ndimage.label(dist < holes)
            sizes = np.bincount(lab2.ravel())
            small = np.nonzero((sizes > 0) & (sizes < dist.size * 0.012))[0]
            small = small[small > 0]
            if small.size:
                bg |= np.isin(lab2, small)
        core = ~bg
        if erode > 0:
            core = ndimage.binary_erosion(core, np.ones((3, 3), bool), iterations=erode)
        a = ndimage.gaussian_filter(core.astype(np.float32), max(feather, 0.01))
        a = np.clip(a / max(float(a.max()), 1e-6) * 1.08, 0.0, 1.0)
        a[bg & (dist < hi * 0.6)] = 0.0
        alpha = a
    ring = (alpha > 0.01) & (alpha < 0.995)
    if ring.any():
        # граница = смесь спрайта и ключа, вычитаем ключ: (rgb - (1-a)*key) / a
        aa = alpha[ring][..., None]
        rgb[ring] = np.clip((rgb[ring] - (1.0 - aa) * key[None, :]) / aa, 0, 255)
    return alpha, dist, bg


def despill(rgb: np.ndarray, key: np.ndarray, opaque: np.ndarray, dist: np.ndarray, hi: float) -> np.ndarray:
    """Убирает цветной ореол ключа вдоль границы прозрачности."""
    out = rgb.copy()
    edge = ndimage.binary_dilation(~opaque, iterations=3) & opaque
    if not edge.any():
        return out
    hue = key.astype(np.float32)
    # «похож на ключ» = сдвинут в сторону ключа относительно яркости пикселя
    kx, ky, kz = [int((hue[c] - 128) / max(abs(hue[c] - 128), 1)) for c in range(3)]
    pull = np.clip((dist[edge] - hi) / max(hi * 2.2, 1.0), 0.0, 1.0)[..., None]
    px = out[edge]
    if kx and not ky and not kz:          # зелёный ключ -> режем G
        fixed = px.copy()
        fixed[:, 1] = np.minimum(px[:, 1], 0.55 * px[:, 0] + 0.55 * px[:, 2])
    elif kx and kz and not ky:            # маджента -> режем R и B
        fixed = px.copy()
        fixed[:, 0] = np.minimum(px[:, 0], px[:, 1] + 0.5 * (px[:, 0] - px[:, 1]))
        fixed[:, 2] = np.minimum(px[:, 2], px[:, 1] + 0.5 * (px[:, 2] - px[:, 1]))
    elif ky and not kx and not kz:        # синий ключ -> режем B
        fixed = px.copy()
        fixed[:, 2] = np.minimum(px[:, 2], 0.55 * px[:, 0] + 0.55 * px[:, 1])
    else:                                 # белый/нейтральный фон
        fixed = px
    out[edge] = px * (1.0 - pull) + fixed * pull
    return np.clip(out, 0, 255)


def cluster_objects(opaque: np.ndarray, min_area: int, link: int):
    """Объединяем пиксели объекта в связные группы (с зазором link px), отсекаем подписи."""
    struct = np.ones((3, 3), bool)
    dil = ndimage.binary_dilation(opaque, structure=struct, iterations=max(1, link // 2))
    labels, n = ndimage.label(dil, structure=struct)
    objs = []
    for i in range(1, n + 1):
        area = int((labels == i).sum())
        if area < min_area:
            continue
        ys, xs = np.where((labels == i) & opaque)
        if len(xs) < min_area:
            continue
        objs.append({
            "area": int(len(xs)),
            "bbox": (int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())),
            "labels": i,
        })
    return labels, objs


def order_objects(objs, rows: int, cols: int):
    """Сортировка тайлов слева-направо, сверху-вниз (по рядам, определённым по центру Y)."""
    if not objs:
        return objs
    centers = sorted((0.5 * (o["bbox"][1] + o["bbox"][3])) for o in objs)
    # кластеризуем ряды по большим вертикальным разрывам
    gaps = [(centers[i + 1] - centers[i], centers[i]) for i in range(len(centers) - 1)]
    cut = sorted(g for g, _ in gaps)[-max(0, rows - 1):] if rows > 1 else []
    thr = sorted(cut)

    def row_of(o):
        cy = 0.5 * (o["bbox"][1] + o["bbox"][3])
        return sum(1 for t in thr if cy > t)

    for o in objs:
        o["row"] = row_of(o)
    return sorted(objs, key=lambda o: (o["row"], o["bbox"][0]))


def save_tile(rgb, alpha, labels, obj, out_path, pad, max_size):
    x0, y0, x1, y1 = obj["bbox"]
    sel = (labels == obj["labels"]) & (alpha > 0.0)
    a = np.where(sel, alpha, 0.0)
    x0 = max(0, x0 - pad); y0 = max(0, y0 - pad)
    x1 = min(a.shape[1], x1 + pad + 1); y1 = min(a.shape[0], y1 + pad + 1)
    crop = np.dstack([rgb[y0:y1, x0:x1], a[y0:y1, x0:x1] * 255.0]).astype(np.uint8)
    im = Image.fromarray(crop, "RGBA")
    if max_size and max(im.size) > max_size:
        k = max_size / float(max(im.size))
        im = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    im.save(out_path, optimize=True)
    return im.size


def main():
    p = argparse.ArgumentParser()
    p.add_argument("sheet")
    p.add_argument("out_dir")
    p.add_argument("--key", default="auto", help="auto или r,g,b (например 0,255,0)")
    p.add_argument("--names", default="", help="имена файлов через запятую, по порядку тайлов")
    p.add_argument("--rows", type=int, default=0)
    p.add_argument("--cols", type=int, default=0)
    p.add_argument("--lo", type=float, default=22.0)
    p.add_argument("--hi", type=float, default=70.0)
    p.add_argument("--min-area", type=int, default=1200, help="мин. площадь объекта, подписи режутся здесь")
    p.add_argument("--link", type=int, default=34, help="насколько склеивать части одного объекта")
    p.add_argument("--pad", type=int, default=4)
    p.add_argument("--max", dest="max_size", type=int, default=384)
    p.add_argument("--erode", type=int, default=1, help="насколько съесть край перед растушёвкой")
    p.add_argument("--feather", type=float, default=0.9, help="растушёвка альфы (sigma)")
    p.add_argument("--holes", type=float, default=0.0, help="убирать цвет ключа в замкнутых просветах (порог dist)")
    p.add_argument("--dry", action="store_true", help="только показать, что найдено")
    args = p.parse_args()

    rgb = load_rgb(args.sheet)
    key = np.array([float(v) for v in args.key.split(",")], np.float32) if args.key != "auto" else border_key(rgb)
    alpha, dist, _bg = make_alpha(rgb, key, args.lo, args.hi, True, args.erode, args.feather, args.holes)
    opaque = alpha >= 0.5
    rgb = despill(rgb, key, opaque, dist, args.hi)

    labels, objs = cluster_objects(opaque, args.min_area, args.link)
    # если тайлы всё равно склеились (много пикселей в одном кластере) — уменьшаем link
    expect = max(args.rows, 1) * max(args.cols, 1)
    if args.cols and args.rows and len(objs) != expect:
        for link in (args.link // 2, args.link // 4, 2):
            if link < 1:
                break
            labels, objs = cluster_objects(opaque, args.min_area, link)
            if len(objs) == expect:
                break
    objs = order_objects(objs, args.rows or 1, args.cols or 1)

    print("key=%s found=%d" % (np.round(key).astype(int).tolist(), len(objs)))
    for i, o in enumerate(objs):
        print("  #%d area=%d bbox=%s" % (i, o["area"], o["bbox"]))
    if args.dry:
        return

    names = [n.strip() for n in args.names.split(",") if n.strip()]
    if not names:
        names = ["tile_%02d.png" % i for i in range(len(objs))]
    if len(names) != len(objs):
        print("ВНИМАНИЕ: имён (%d) меньше, чем тайлов (%d)" % (len(names), len(objs)), file=sys.stderr)
    for name, o in zip(names, objs):
        size = save_tile(rgb, alpha, labels, o, os.path.join(args.out_dir, name), args.pad, args.max_size)
        print("  -> %s %dx%d" % (name, size[0], size[1]))


if __name__ == "__main__":
    main()
