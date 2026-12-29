Спрайты игры (PNG, прозрачный фон) — подхватываются автоматически через SpriteCache.

Уже подключены:
- babka.png — Баба Зина (стендовый кадр, плотный обтёс)
- babka_walk_0..7.png — 8 кадров ходьбы (кадр 4 — ноги вместе: стойка на месте и портрет в меню)
- babka_attack_0..5.png — 6 кадров удара скалкой, играются синхронно с окном хитбокса (0.2 с)
- parts/babka_head.png, babka_torso.png, babka_arm.png, babka_leg_l.png, babka_leg_r.png — кукольная анимация
- upyr.png — Упырь-сосед
- chert.png — Дворовый чёрт
- kikimora.png — Кикимора из подвала
- chest.png — советский сундук с припасами
- glasses.png — Очковшки
- skalka.png — скалка (анимация взмаха)
- cat.png — Кот Барсик (его же грузит CutsceneUI: `"portrait": "cat"` →assets/sprites/cat.png)
- upyr_boss.png + upyr_boss_walk_0..7.png — Упырь-Участковый (босс Этапа 1, 8-кадровый цикл ходьбы)
- upyr_boss_attack_0..5.png / upyr_boss_death_0..5.png — тот же босс: взмах когтями и каскад
  смерти (мертвец -> скелет -> куча праха с черепом)
- leshiy.png + leshiy_walk_0..7.png — Гаражный Леший (босс Этапа 2, 8-кадровый цикл ходьбы)
- leshiy_attack_0..5.png / leshiy_death_0..5.png — удар по земле и смерть (древо -> пень)
  Кадры задаются в GameData.ENEMIES: walk_prefix / walk_frames / walk_fps / walk_feet / sprite_scale
  плюс attack_prefix / attack_frames / attack_fps / attack_len и death_prefix / death_frames /
  death_fps / death_len. Анимацию играет Enemy.gd (SpriteCache.get_frames + draw_feet):
  ходьба — всегда, атака — в момент контактного удара / выстрела / тарана, смерть — после
  добивания (труп доигрывает каскад, hp уже 0, поэтому лут и цели не меняются).
  Если кадров нет — статичный sprite, если и его нет — процедурная отрисовка.
- upyr_small / leshiy_small — Упырь-малыш и Леший-малыш: обычная мелочь в волнах, нарезанная
  из тех же серий (меньше radius и sprite_scale), со своей атакой и смертью. Отдельного арта не нужно.

Заготовки, которые ещё не подключены к коду (SpriteCache подхватит по имени,
когда добавишь поле sprite/icon):
- cats/cat_lick.png, cat_lie.png, cat_walk.png, cat_pounce.png, cat_stretch.png — позы Барсика
- base/ — изометрия построек мета-базы, имена = id из BaseData.BUILDINGS / LOCATIONS:
  kitchen.png, stash.png, cat_corner.png, tv_set.png, garden.png, shed.png, banya.png,
  cellar.png, location_apartment.png (панелька), location_dacha.png (дача)
- weapons/ — иконки оружий, имена = id из GameData.WEAPONS:
  skalka.png, avoska.png, magnitofon.png, zagovor.png, mandarin.png, shadow_clone.png
- items/ — бытовая хтонь/припасы (пока без носителя в коде):
  vacuum.png, firework.png, carpet.png, yupi.png, radiator.png, goblet.png

Процедурная отрисовка (без PNG) остаётся фоллбэком — нового врага можно добавить
без арта, он будет нарисован кружком с глазами из vec_body/vec_eye.

Фоны (assets/bg/):
- courtyard.jpg — закатный двор панелек (главное меню и катсцены)
- kitchen.jpg — кухня Бабы Зины (домашние сцены «Кот Барсик и чай»; чтобы включить,
  укажи "bg": "kitchen.jpg" в слайдах StagesData.CUTSCENES — код править не нужно,
  SpriteCache.get_bg подхватит файл сам)
- Любые новые фоны из StagesData.CUTSCENES кладутся сюда же и подхватываются автоматически.

Как резать новые листы (chroma key: зелёный / маджента / белый фон + подписи-цифры):
  python3 tools/extract_assets.py <лист.jpg> <куда/папка> --rows 2 --cols 3 --max 320 \
      --names a.png,b.png,...            (--dry — только показать найденные тайлы)

Листы АНИМАЦИИ (несколько кадров одного существа, например 8 кадров ходьбы 2x4) режет
walk_cycle.py — он приводит все кадры к одному квадратному холсту с общей линией опоры,
иначе персонаж «прыгает» между кадрами:
  python3 tools/walk_cycle.py <лист.jpg> assets/sprites --prefix leshiy_walk \
      --rows 2 --cols 4 --size 224 --foot 8 --stand leshiy.png --gif /tmp/preview.gif
  --stand NAME    плотный «стендовый» спрайт (для портретов катсцен);
  --gif PATH      зацикленное превью для проверки тайминга (в репо не кладётся);
  --holes 42      вычищать белый фон в замкнутых просветах между рук и ног.

Проверка, что все sprite/icon/portrait из данных игры лежат на диске
(включая серии attack_prefix/death_prefix):
  godot --headless --path . -s res://tools/check_sprites.gd

Headless-проверка самих анимаций (атака в момент удара/выстрела/тарана,
каскад смерти, отложенное освобождение трупа, мини-копии боссов):
  godot --headless --path . tools/smoke_anim.tscn --quit-after 8000

Зависимости: python3-pil, python3-numpy, python3-scipy.
Новые PNG появятся в редакторе Godot сами — .import сгенерируются при первом открытии проекта.
