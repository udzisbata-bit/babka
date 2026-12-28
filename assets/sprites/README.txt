Спрайты игры (PNG, прозрачный фон) — подхватываются автоматически через SpriteCache.

Уже подключены:
- babka.png — Баба Зина (цельный спрайт)
- babka_walk_0..3.png — 4 кадра ходьбы Бабы Зины + портрет в меню
- parts/babka_head.png, babka_torso.png, babka_arm.png, babka_leg_l.png, babka_leg_r.png — кукольная анимация
- upyr.png — Упырь-сосед
- chert.png — Дворовый чёрт
- kikimora.png — Кикимора из подвала
- chest.png — советский сундук с припасами
- glasses.png — Очковшки
- skalka.png — скалка (анимация взмаха)
- cat.png — Кот Барсик (его же грузит CutsceneUI: `"portrait": "cat"` →assets/sprites/cat.png)

Заготовки (лежат в репо, в код ещё не подключены —SpriteCache подхватит по имени,
когда добавишь поле sprite/icon):
- cats/cat_lick.png, cat_lie.png, cat_walk.png, cat_pounce.png, cat_stretch.png — позы Барсика
- base/ — изометрия построек мета-базы, имена = id из BaseData.BUILDINGS / LOCATIONS:
  kitchen.png, stash.png, cat_corner.png, tv_set.png, garden.png, shed.png, banya.png,
  cellar.png, location_apartment.png (панелька), location_dacha.png (дача)
- weapons/ — иконки оружий, имена = id из GameData.WEAPONS:
  skalka.png, avoska.png, magnitofon.png, zagovor.png, mandarin.png, shadow_clone.png
- items/ — бытовая хтонь/припасы (пока без носителя в коде):
  vacuum.png, firework.png, carpet.png, yupi.png, radiator.png, goblet.png

Планируемые спрайты (пока рисуются процедурно):
- upyr_boss.png — Упырь-Участковый (босс Этапа 1)
- leshiy.png — Гаражный Леший (босс Этапа 2)

Фоны (assets/bg/):
- courtyard.jpg — закатный двор панелек (главное меню и катсцены)
- kitchen.jpg — кухня Бабы Зины (домашние сцены «Кот Барсик и чай»; чтобы включить,
  укажи "bg": "kitchen.jpg" в слайдах StagesData.CUTSCENES — код править не нужно,
  SpriteCache.get_bg подхватит файл сам)
- Любые новые фоны из StagesData.CUTSCENES кладутся сюда же и подхватываются автоматически.

Как резать новые листы (chroma key: зелёный / маджента / белый фон + подписи-цифры):
  python3 tools/extract_assets.py <лист.jpg> <куда/папка> --rows 2 --cols 3 --max 320 \
      --names a.png,b.png,...            (--dry — только показать найденные тайлы)
Зависимости: python3-pil, python3-numpy, python3-scipy.
Новые PNG появятся в редакторе Godot сами — .import сгенерируются при первом открытии проекта.
