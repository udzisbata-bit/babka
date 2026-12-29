# AGENTS.md — Карта проекта «Последняя пятилетка» (v0.5.1)

Короткий справочник для быстрой доработки с минимальным расходом токенов.
Читай только нужные файлы из таблицы ниже — **не нужно читать весь проект**.

## Структура
- `scripts/Main.gd` — роутер экранов (меню ↔ этапы ↔ катсцены ↔ киоск ↔ забег).
- `scripts/GameState.gd` — `[autoload]` сохранение, талоны, ачивки, открытые этапы, выбранный музыкальный трек.
- `scripts/AudioSynth.gd` — `[autoload]` мульти-трековый процедурный синтезатор (5 жанров + авто-роутинг + SFX).
- `scripts/MonetizationManager.gd` — `[autoload]` реклама за награду и IAP (`test_mode = true`).
- `scripts/SovietTheme.gd` — палитра, кэшированная тема и UI-конструктор (`setup_modal`, `make_label`, `make_button`, `make_card`, `make_vbox`, `make_hbox`).
- `scripts/SpriteCache.gd` — автозагрузка PNG (`get_tex`, `get_bg`, `draw_fitted`, `draw_cover`).
- `scripts/ShopConfig.gd` — таблица улучшений Киоска «Союзпечать».
- `scripts/data/GameData.gd` — единый реестр: `WEAPONS`, `PASSIVES`, `BUFFS`, `PICKUPS`, `ENEMIES`, `ACHIEVEMENTS`.
- `scripts/data/StagesData.gd` — реестр этапов (`STAGES`) и сюжетных катсцен (`CUTSCENES`).
- `scripts/data/MusicTracks.gd` — декларативная библиотека треков (`doomer_postpunk`, `soviet_anthem`, `slavic_tale`, `sovietwave_drive`, `dark_doomer`).
- `scripts/game/GameWorld.gd` — тонкий координатор забега.
- `scripts/game/PlayerBabka.gd` — статы, универсальные баффы (`active_buffs`), анимация ходьбы.
- `scripts/game/Enemy.gd` — враги и боссы (читает `GameData.ENEMIES`, ИИ: `chase` / `ranged` / `charger` / `boss_ranged`).
- `scripts/game/Projectile.gd` — снаряды (`bolt` / `spit` / `mandarin`).
- `scripts/game/Pickup.gd` — пикапы и дорожные врата (`x2` / `x3`).
- `scripts/game/WorldChest.gd` — разрушаемые сундуки.
- `scripts/game/CourtyardBg.gd` — процедурный фон по биомам (`courtyard` / `road` / `swamp` / `sunset`).
- `scripts/game/modes/` — режимы этапов (Strategy): `StageMode.gd`, `ArenaMode.gd`, `RunnerMode.gd`.
- `scripts/game/weapons/` — модульное оружие (`WeaponBase.gd`, `WeaponManager.gd`, `SkalkaWeapon.gd`, `AvoskaWeapon.gd`, `MagnitofonWeapon.gd`, `ZagovorWeapon.gd`, `MandarinWeapon.gd`, `ShadowCloneWeapon.gd`).
- `scripts/game/systems/` — системы боя: `EnemySpawner.gd`, `PickupSystem.gd`, `UpgradeSystem.gd`, `CombatFX.gd`.
- `scripts/ui/` — экраны UI (`MainMenuUI`, `StageSelectUI`, `CutsceneUI`, `HudUI`, `LevelUpUI`, `PauseUI`, `GameOverUI`, `KioskShopUI`, `AchievementsUI`, `ShopStubUI`, `TouchJoystick`).
- `tools/` — утилиты ассетов: `extract_assets.py` (резка одиночных тайлов с chroma-key листа), `walk_cycle.py` (лист анимации → кадры на общем холсте с линией опоры, `--sets` для нескольких серий, GIF-превью), `check_sprites.gd` (`godot --headless -s res://tools/check_sprites.gd` — проверка, что все `sprite`/`icon`/`portrait` и серии `walk/attack/death` лежат в `assets/`), `smoke_anim.tscn` (`godot --headless tools/smoke_anim.tscn --quit-after 8000` — headless-проверка, что боссы реально играют атаку, а труп доигрывает смерть и освобождается).

## Рецепты расширения (1–2 файла на задачу)

1. **Новое оружие / способность:**
   - Создай `scripts/game/weapons/<Name>Weapon.gd` (наследник `WeaponBase`, используй `hit_area` / `hit_cone` / `get_aim_dir`).
   - Добавь 1 запись в `GameData.WEAPONS` с полем `"script": "res://scripts/game/weapons/<Name>Weapon.gd"`.
   - HUD, LevelUp и `full_arsenal` подхватят его автоматически.

2. **Новый враг или босс:**
   - Добавь 1 запись в `GameData.ENEMIES` (`hp`, `speed`, `dmg`, `radius`, `xp`, `talon_val`, `sprite`, `ai`, при необходимости `is_boss: true`).
   - Положи PNG в `assets/sprites/` (если файла нет — сработает векторная отрисовка).
   - Лист с несколькими сериями кадров (ходьба + удар) режет `--sets "babka_walk_:8,babka_attack_:6"` —
     общий холст и общая линия опоры, чтобы переход «шаг -> взмах» был без скачка масштаба.
     У боссов третья серия — смерть: `--sets "<boss>_attack_:6,<boss>_death_:6" --size 224 --foot 8`
     даёт ту же линию опоры (строка 215 из 224), что и уже нарезанные `*_walk_*`, поэтому
     перерезать ходьбу не нужно.
   - Для покадровой анимации ходьбы добавь `walk_prefix` (`"leshiy_walk_"` → файлы `leshiy_walk_0..N.png`),
     `walk_frames`, `walk_fps`, `walk_feet` (доля высоты кадра, где ступни) и `sprite_scale`
     (размер спрайта относительно `radius`, по умолчанию 3.1). Кадры режет `tools/walk_cycle.py`
     (общий квадратный холст + линия опоры), врагов нарисует `Enemy._draw()` через
     `SpriteCache.get_frames()` / `SpriteCache.draw_feet()`; босс при HP < 34% «впадает в ярость»
     (красный тинт, ускорение шага, дополнительное кольцо).
   - Атака и смерть — те же поля по аналогии: `attack_prefix` / `attack_frames` / `attack_fps` /
     `attack_len` и `death_prefix` / `death_frames` / `death_fps` / `death_len` (+ `melee_anim` —
     пауза между контактными взмахами). Кадры лежат рядом в `assets/sprites/`, `queue_free()`
     отложен, пока труп доигрывает каскад.
   - Мини-копия босса как обычный враг — 1 запись в `ENEMIES` без `is_boss`, с теми же
     `attack_prefix`/`death_prefix` и маленькими `radius`/`sprite_scale` (см. `upyr_small`,
     `leshiy_small`), плюс id в `enemy_pool` и `mini_boss_id` этапа в `StagesData.STAGES`.

3. **Новый бафф / множитель (`x2`, `x3`, ярость и т.д.):**
   - Добавь 1 запись в `GameData.BUFFS` (`dmg_mult`, `cd_mult`, `speed_mult`, `extra_proj`, `invuln`, `map_magnet`, `ring_r`).
   - Подключи его в `GameData.PICKUPS` или `GameData.GATE_POOL`.

4. **Новый пикап / врата:**
   - Добавь 1 запись в `GameData.PICKUPS` (`z`, `rare`, `buff` / `heal_frac` / `gate_text` / `banner`).
   - При новой иконке добавь 1 ветку в `Pickup._draw()`.

5. **Новый этап или режим (например, «Болото у ЛЭП»):**
   - Арена с новым оформлением: добавь биом в `CourtyardBg.BIOMES` + 1 запись в `StagesData.STAGES`.
   - Новая механика движения: создай наследник `StageMode` в `scripts/game/modes/` и подключи в `StageMode.create()`.

6. **Новая сюжетная катсцена:**
   - Добавь массив слайдов в `StagesData.CUTSCENES` (`speaker`, `text`, `bg`, `portrait`, `tint`).
   - Укажи `intro_cutscene` / `outro_cutscene` в `StagesData.STAGES`. Рисовку клади в `assets/bg/` или `assets/sprites/`.

7. **Новый музыкальный трек:**
   - Добавь 1 словарь в `MusicTracks.TRACKS` и его id в `MusicTracks.ORDER` (ноты строками `"A2"`, `"C#4"`, аккорды `["C3", "E3", "G3"]`, барабаны `K/S/R/H/O/T/B/J`).
   - Укажи его в `StagesData.STAGES` (`"music"` / `"boss_music"`) или оставь для ручного выбора в меню/паузе.

8. **Новый экран UI:**
   - Используй `SovietTheme.setup_modal()`, `make_label()`, `make_button()`, `make_card()`, `make_vbox()`, `make_hbox()` — не пиши шаблонные `ColorRect` / `CenterContainer` / стили вручную.
