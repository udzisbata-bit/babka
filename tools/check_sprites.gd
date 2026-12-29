#!/usr/bin/env godot
# -*- coding: utf-8 -*-
## Проверка, что все спрайты из данных игры реально лежат в assets/ (и кадры анимаций тоже).
## Запуск из корня проекта:
##   godot --headless --path . -s res://tools/check_sprites.gd
## Выводит список проблем и возвращает ненулевой код выхода, если чего-то не хватает.

extends SceneTree

const SPRITES_DIR := "res://assets/sprites/"

func _init() -> void:
	var problems: Array[String] = []

	for id in GameData.ENEMIES.keys():
		var cfg: Dictionary = GameData.ENEMIES[id]
		var sprite := String(cfg.get("sprite", ""))
		if sprite != "" and SpriteCache.get_tex(sprite) == null:
			problems.append("враг %s: нет спрайта %s%s" % [id, SPRITES_DIR, sprite])
		var prefix := String(cfg.get("walk_prefix", ""))
		var count := int(cfg.get("walk_frames", 0))
		if prefix != "" and SpriteCache.get_frames(prefix, count).size() != count:
			problems.append("враг %s: анимация %s0..%d.png неполная" % [id, prefix, count - 1])
		for pair in [["attack_prefix", "attack_frames"], ["death_prefix", "death_frames"]]:
			var p2 := String(cfg.get(pair[0], ""))
			var c2 := int(cfg.get(pair[1], 0))
			if p2 != "" and SpriteCache.get_frames(p2, c2).size() != c2:
				problems.append("враг %s: анимация %s0..%d.png неполная" % [id, p2, c2 - 1])

	for wid in GameData.WEAPONS.keys():
		var icon := String(GameData.WEAPONS[wid].get("icon", ""))
		if icon != "" and SpriteCache.get_tex(icon) == null:
			problems.append("оружие %s: нет иконки %s%s" % [wid, SPRITES_DIR, icon])

	for cid in StagesData.CUTSCENES.keys():
		for slide in StagesData.CUTSCENES[cid]:
			var portrait := String(slide.get("portrait", ""))
			if portrait in ["", "cat", "home_pair"]:
				continue  # эти два рисуются кодом
			if SpriteCache.get_tex(portrait) == null:
				problems.append("катсцена %s: нет портрета %s%s" % [cid, SPRITES_DIR, portrait])
			var bg := String(slide.get("bg", ""))
			if bg != "" and SpriteCache.get_bg(bg) == null:
				problems.append("катсцена %s: нет фона assets/bg/%s" % [cid, bg])

	for p in problems:
		print("MISSING: ", p)
	print("check_sprites: %s (%d проблем)" % ["OK" if problems.is_empty() else "FAIL", problems.size()])
	quit(0 if problems.is_empty() else 1)
