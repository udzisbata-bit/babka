class_name GameData
extends RefCounted

## Единый data-driven реестр игры: оружие, пассивки, баффы/множители, пикапы, враги, боссы и ачивки.
## Чтобы добавить новую сущность — достаточно дописать 1 запись сюда (и при необходимости 1 класс поведения).

const WEAPONS := {
	"skalka": {
		"script": "res://scripts/game/weapons/SkalkaWeapon.gd",
		"short": "Скалка", "title": "Скалка", "tag": "БЫТ",
		"color": Color(0.86, 0.24, 0.20, 1.0), "max_level": 6, "standard": true,
		"desc": "Круговой удар вблизи, мощно отбрасывает нечисть и ломает сундуки. С 4 ур. бьёт в обе стороны!"
	},
	"avoska": {
		"script": "res://scripts/game/weapons/AvoskaWeapon.gd",
		"short": "Авоська", "title": "Святая авоська", "tag": "ОРБИТА",
		"color": Color(0.32, 0.80, 0.48, 1.0), "max_level": 6, "standard": true,
		"desc": "Банки с огурцами вращаются вокруг бабки, сбивают врагов и крушат ящики."
	},
	"magnitofon": {
		"script": "res://scripts/game/weapons/MagnitofonWeapon.gd",
		"short": "Весна", "title": "Магнитофон «Весна»", "tag": "ПОСТ-ПАНК",
		"color": Color(0.28, 0.80, 0.96, 1.0), "max_level": 6, "standard": true,
		"desc": "Звуковая волна пост-панка бьёт по площади, замедляет хтонь и трясёт сундуки."
	},
	"zagovor": {
		"script": "res://scripts/game/weapons/ZagovorWeapon.gd",
		"short": "Заговор", "title": "Святая вода / Заговор", "tag": "МИСТИКА",
		"color": Color(0.95, 0.78, 0.24, 1.0), "max_level": 6, "standard": true,
		"desc": "Самонаводящиеся разряды-заговоры сами находят ближайшую нечисть."
	},
	"mandarin": {
		"script": "res://scripts/game/weapons/MandarinWeapon.gd",
		"short": "Мандарины", "title": "Новогодние мандарины", "tag": "ТРАССА",
		"color": Color(1.0, 0.56, 0.12, 1.0), "max_level": 6, "standard": false,
		"desc": "Сочные взрывные мандарины летят веером вперёд, сбивают монстров на дорожке и множатся от x2/x3!"
	},
	"shadow_clone": {
		"script": "res://scripts/game/weapons/ShadowCloneWeapon.gd",
		"short": "Теневой клон", "title": "Теневое клонирование", "tag": "АНИМЕ",
		"color": Color(0.68, 0.24, 0.96, 1.0), "max_level": 6, "standard": false,
		"desc": "Призывает теневых двойников Бабы Зины (до 3 шт.), которые бьют врагов и множат твою мощь!"
	}
}

const PASSIVES := {
	"valenki": {
		"stat": "move_speed", "step": 0.12, "title": "Валенки", "tag": "ОБЕРЕГ",
		"color": Color(0.68, 0.56, 0.90, 1.0), "max_level": 5,
		"desc": "+12% к скорости бега бабки."
	},
	"nit": {
		"stat": "cooldown", "step": 0.10, "title": "Красная нить", "tag": "ОБЕРЕГ",
		"color": Color(0.94, 0.28, 0.34, 1.0), "max_level": 5,
		"desc": "+10% к скорости перезарядки всего оружия."
	},
	"telogreika": {
		"stat": "max_hp", "step": 25.0, "title": "Телогрейка", "tag": "ОБЕРЕГ",
		"color": Color(0.84, 0.50, 0.26, 1.0), "max_level": 5,
		"desc": "+25 к макс. здоровью и сразу лечит на 25 HP."
	},
	"magnit": {
		"stat": "pickup", "step": 0.35, "title": "Магнит", "tag": "ОБЕРЕГ",
		"color": Color(0.45, 0.74, 0.98, 1.0), "max_level": 5,
		"desc": "+35% к радиусу притягивания опыта и талонов."
	},
	"kipyatilnik": {
		"stat": "damage", "step": 0.15, "title": "Кипятильник «Волна»", "tag": "ОБЕРЕГ",
		"color": Color(0.96, 0.54, 0.18, 1.0), "max_level": 5,
		"desc": "+15% к урону от всего оружия бабки."
	}
}

## Универсальные временные баффы и множители (x2, x3, щит, магнит, клоны).
const BUFFS := {
	"power": {
		"label": "УРОН x1.4", "duration": 10.0, "dmg_mult": 1.40, "cd_mult": 0.78,
		"color": Color(1.0, 0.52, 0.16, 1.0), "ring_r": 34.0
	},
	"speed": {
		"label": "ТУРБО+МАГНИТ", "duration": 8.0, "speed_mult": 1.35, "map_magnet": true,
		"color": Color(0.28, 0.88, 1.0, 1.0), "ring_r": 39.0
	},
	"shield": {
		"label": "ЩИТ", "duration": 6.0, "invuln": true,
		"color": Color(0.95, 0.20, 0.20, 1.0), "ring_r": 42.0
	},
	"x2": {
		"label": "СИЛА x2", "duration": 12.0, "dmg_mult": 2.0, "extra_proj": 1,
		"color": Color(1.0, 0.74, 0.18, 1.0), "ring_r": 45.0
	},
	"x3": {
		"label": "ХТОНЬ x3!", "duration": 10.0, "dmg_mult": 3.0, "cd_mult": 0.65, "extra_proj": 2,
		"color": Color(0.92, 0.22, 0.88, 1.0), "ring_r": 50.0
	}
}

const PICKUPS := {
	"xp": {"z": 3, "rare": false},
	"talon": {"z": 3, "rare": false},
	"kefir": {"z": 6, "rare": true, "heal_frac": 0.35, "sfx": "levelup", "banner": "КЕФИР! +35% ЗДОРОВЬЯ"},
	"buff_power": {"z": 6, "rare": true, "buff": "power", "sfx": "levelup", "banner": "СГУЩЁНКА! УРОН x1.4 И СКОРОСТРЕЛЬНОНОСТЬ (10с)"},
	"buff_speed": {"z": 6, "rare": true, "buff": "speed", "sfx": "levelup", "banner": "ТУРБО-ВАЛЕНКИ! СКОРОСТЬ + МАГНИТ (8с)"},
	"buff_shield": {"z": 6, "rare": true, "buff": "shield", "sfx": "revive", "banner": "КРАСНЫЙ ОБЕРЕГ! НЕУЯЗВИМОСТЬ (6с)"},
	"gate_x2": {"z": 6, "rare": true, "buff": "x2", "gate_text": "x2", "gate_col": Color(1.0, 0.72, 0.16, 1.0), "sfx": "levelup", "banner": "ВОРОТА x2! ДВОЙНОЙ УРОН И +СНАРЯД (12с)"},
	"gate_x3": {"z": 6, "rare": true, "buff": "x3", "gate_text": "x3", "gate_col": Color(0.92, 0.24, 0.88, 1.0), "sfx": "revive", "banner": "ВОРОТА x3! ТРОЙНАЯ МОЩЬ И ЗАЛП (10с)"},
	"glasses": {"z": 6, "rare": true, "glasses": true, "sfx": "talon"}
}

const RARE_BUFF_POOL: Array[String] = ["buff_power", "buff_speed", "buff_shield", "kefir"]
const GATE_POOL: Array[String] = ["gate_x2", "gate_x3", "buff_power", "kefir"]

const ENEMIES := {
	"upyr": {
		"name": "Упырь-сосед", "ai": "chase", "sprite": "upyr.png",
		"hp": 28.0, "speed": 76.0, "spd_cap": 30.0, "spd_gain": 5.0,
		"dmg": 9.0, "dmg_gain": 1.2, "radius": 19.0, "xp": 10,
		"talon_chance": 0.22, "talon_val": 2, "anim_spd": 4.2,
		"vec_body": Color(0.42, 0.48, 0.41, 1.0), "vec_eye": Color(0.98, 0.86, 0.16, 1.0)
	},
	"chert": {
		"name": "Дворовый чёрт", "ai": "chase", "sprite": "chert.png",
		"hp": 18.0, "speed": 114.0, "spd_cap": 38.0, "spd_gain": 6.0,
		"dmg": 8.0, "dmg_gain": 1.0, "radius": 15.0, "xp": 10,
		"talon_chance": 0.22, "talon_val": 2, "anim_spd": 6.0,
		"vec_body": Color(0.62, 0.18, 0.30, 1.0), "vec_eye": Color(1.0, 0.64, 0.12, 1.0)
	},
	"kikimora": {
		"name": "Кикимора", "ai": "ranged", "sprite": "kikimora.png",
		"hp": 36.0, "speed": 62.0, "spd_cap": 22.0, "spd_gain": 3.5,
		"dmg": 11.0, "dmg_gain": 1.4, "radius": 19.0, "xp": 14,
		"talon_chance": 0.28, "talon_val": 3, "anim_spd": 4.2,
		"range_dist": 230.0, "fire_min": 2.5, "fire_max": 3.4,
		"vec_body": Color(0.24, 0.48, 0.30, 1.0), "vec_eye": Color(0.68, 1.0, 0.28, 1.0)
	},
	"leshiy": {
		"name": "Гаражный Леший", "ai": "charger", "sprite": "leshiy.png", "is_boss": true,
		"walk_prefix": "leshiy_walk_", "walk_frames": 8, "walk_fps": 8.5, "walk_feet": 0.964, "sprite_scale": 3.6,
		"attack_prefix": "leshiy_attack_", "attack_frames": 6, "attack_fps": 14.0, "attack_len": 0.55,
		"death_prefix": "leshiy_death_", "death_frames": 6, "death_fps": 6.0, "death_len": 1.05,
		"hp": 420.0, "speed": 72.0, "spd_cap": 20.0, "spd_gain": 3.0,
		"dmg": 18.0, "dmg_gain": 2.0, "radius": 34.0, "xp": 90,
		"talon_chance": 1.0, "talon_val": 25, "anim_spd": 3.6,
		"charge_cd": 4.2, "vec_body": Color(0.22, 0.34, 0.20, 1.0), "vec_eye": Color(1.0, 0.32, 0.14, 1.0)
	},
	"upyr_boss": {
		"name": "Упырь-Участковый", "ai": "boss_ranged", "sprite": "upyr_boss.png", "is_boss": true,
		"walk_prefix": "upyr_boss_walk_", "walk_frames": 8, "walk_fps": 8.0, "walk_feet": 0.964, "sprite_scale": 3.6,
		"attack_prefix": "upyr_boss_attack_", "attack_frames": 6, "attack_fps": 14.0, "attack_len": 0.55,
		"death_prefix": "upyr_boss_death_", "death_frames": 6, "death_fps": 6.0, "death_len": 1.05,
		"hp": 680.0, "speed": 68.0, "spd_cap": 20.0, "spd_gain": 3.0,
		"dmg": 22.0, "dmg_gain": 2.4, "radius": 38.0, "xp": 150,
		"talon_chance": 1.0, "talon_val": 40, "anim_spd": 3.4,
		"range_dist": 260.0, "fire_min": 1.8, "fire_max": 2.6,
		"vec_body": Color(0.30, 0.32, 0.44, 1.0), "vec_eye": Color(1.0, 0.18, 0.18, 1.0)
	},
	## ── Мини-варианты боссов: та же покадровая атака/смерть, но маленький, быстрый
	## и обычный (не босс) — спавнятся в волнах как редкая «мелочь с характером».
	"upyr_small": {
		"name": "Упырь-малыш", "ai": "chase", "sprite": "upyr_boss.png",
		"walk_prefix": "upyr_boss_walk_", "walk_frames": 8, "walk_fps": 10.5, "walk_feet": 0.964,
		"attack_prefix": "upyr_boss_attack_", "attack_frames": 6, "attack_fps": 14.0, "attack_len": 0.5, "melee_anim": 1.5,
		"death_prefix": "upyr_boss_death_", "death_frames": 6, "death_fps": 7.0, "death_len": 0.9,
		"sprite_scale": 2.5,
		"hp": 34.0, "speed": 108.0, "spd_cap": 34.0, "spd_gain": 5.5,
		"dmg": 7.0, "dmg_gain": 1.0, "radius": 12.5, "xp": 16,
		"talon_chance": 0.30, "talon_val": 3, "anim_spd": 5.2,
		"vec_body": Color(0.30, 0.32, 0.44, 1.0), "vec_eye": Color(1.0, 0.18, 0.18, 1.0)
	},
	"leshiy_small": {
		"name": "Леший-малыш", "ai": "chase", "sprite": "leshiy.png",
		"walk_prefix": "leshiy_walk_", "walk_frames": 8, "walk_fps": 9.5, "walk_feet": 0.964,
		"attack_prefix": "leshiy_attack_", "attack_frames": 6, "attack_fps": 14.0, "attack_len": 0.5, "melee_anim": 1.8,
		"death_prefix": "leshiy_death_", "death_frames": 6, "death_fps": 7.0, "death_len": 0.9,
		"sprite_scale": 2.7,
		"hp": 46.0, "speed": 84.0, "spd_cap": 26.0, "spd_gain": 4.0,
		"dmg": 9.0, "dmg_gain": 1.3, "radius": 14.0, "xp": 20,
		"talon_chance": 0.34, "talon_val": 4, "anim_spd": 4.4,
		"vec_body": Color(0.22, 0.34, 0.20, 1.0), "vec_eye": Color(1.0, 0.32, 0.14, 1.0)
	}
}

const ACHIEVEMENTS := [
	{"id": "first_blood", "title": "Первая кровь", "desc": "Победить 10 нечисти за один бой", "reward": 25},
	{"id": "yard_cleaner", "title": "Зачистка двора", "desc": "Победить 100 нечисти за один бой", "reward": 55},
	{"id": "glasses_hunter", "title": "Очковшкин клад", "desc": "Найти 3 пары очков на карте", "reward": 45},
	{"id": "chest_breaker", "title": "Гроза гаражей", "desc": "Разбить 5 ящиков или сундуков", "reward": 45},
	{"id": "survivor_3m", "title": "Ветеран двора", "desc": "Продержаться 3 минуты в бою", "reward": 65},
	{"id": "full_arsenal", "title": "Полный комплект", "desc": "Собрать все 4 базовых оружия за один бой", "reward": 40},
	{"id": "level_10", "title": "Пятилетка за 3 года", "desc": "Достичь 10-го уровня Бабы Зины", "reward": 80},
	{"id": "revived_fury", "title": "Живучая бабка", "desc": "Воскреснуть в разгар боя", "reward": 30},
	{"id": "kills_1", "title": "Первый пошёл", "desc": "Победить первую нечисть", "reward": 10},
	{"id": "kills_1k", "title": "Генеральная уборка", "desc": "Победить 1000 нечисти всего", "reward": 80},
	{"id": "kills_10k", "title": "Гроза двора", "desc": "Победить 10 000 нечисти всего", "reward": 200},
	{"id": "kills_100k", "title": "Участковый отдыхает", "desc": "Победить 100 000 нечисти всего", "reward": 500},
	{"id": "crowd_50", "title": "Куча мала", "desc": "Победить 50 врагов за 5 секунд", "reward": 60},
	{"id": "untouchable_100", "title": "Не подходи", "desc": "Победить 100 врагов без получения урона", "reward": 100},
	{"id": "last_hp", "title": "На волоске", "desc": "Остаться с 1 HP", "reward": 40},
	{"id": "second_wind", "title": "Второе дыхание", "desc": "Вылечиться с 5% HP до полного", "reward": 60},
	{"id": "pacifist_1m", "title": "Божий одуванчик", "desc": "Прожить минуту, никого не победив", "reward": 50},
	{"id": "time_5m", "title": "Ещё поживём", "desc": "Продержаться 5 минут", "reward": 50},
	{"id": "time_10m", "title": "До вечерних новостей", "desc": "Продержаться 10 минут", "reward": 100},
	{"id": "time_20m", "title": "Не дождётесь", "desc": "Продержаться 20 минут", "reward": 200},
	{"id": "time_30m", "title": "Долгожительница", "desc": "Продержаться 30 минут", "reward": 350},
	{"id": "time_60m", "title": "Бессмертная", "desc": "Продержаться 60 минут", "reward": 800},
	{"id": "no_damage_stage", "title": "Крепкий орешек", "desc": "Пройти этап без урона", "reward": 200},
	{"id": "death_1", "title": "С кем не бывает", "desc": "Погибнуть впервые", "reward": 10},
	{"id": "death_10", "title": "Упрямая старуха", "desc": "Погибнуть 10 раз", "reward": 40},
	{"id": "death_100", "title": "День сурка", "desc": "Погибнуть 100 раз", "reward": 200},
	{"id": "death_fast", "title": "Быстрые поминки", "desc": "Погибнуть за первые 30 секунд", "reward": 15},
	{"id": "boss_upyr", "title": "Без протокола", "desc": "Победить Упыря-Участкового", "reward": 80},
	{"id": "boss_leshiy", "title": "Гараж свободен", "desc": "Победить Гаражного Лешего", "reward": 80},
	{"id": "boss_upyr_10", "title": "Жалобная книга", "desc": "Победить Участкового 10 раз", "reward": 200},
	{"id": "boss_leshiy_10", "title": "Лесничий", "desc": "Победить Лешего 10 раз", "reward": 200},
	{"id": "boss_skalka", "title": "Скалкой по фуражке", "desc": "Добить Участкового скалкой", "reward": 100},
	{"id": "boss_flawless", "title": "Даже не вспотела", "desc": "Победить босса без урона", "reward": 150},
	{"id": "boss_fast", "title": "Молниеносно", "desc": "Победить босса за 30 секунд", "reward": 150},
	{"id": "boss_1hp", "title": "На тоненького", "desc": "Победить босса с 1 HP", "reward": 150},
	{"id": "w_skalka", "title": "Тесто подождёт", "desc": "500 побед скалкой", "reward": 70},
	{"id": "w_avoska", "title": "С авоськой наперевес", "desc": "500 побед авоськой", "reward": 70},
	{"id": "w_magnitofon", "title": "Дискотека", "desc": "500 побед магнитофоном", "reward": 70},
	{"id": "w_mandarin", "title": "Новогодний обстрел", "desc": "500 побед мандаринами", "reward": 70},
	{"id": "w_zagovor", "title": "Шепоток", "desc": "500 побед заговором", "reward": 70},
	{"id": "w_clone", "title": "Сама себе подмога", "desc": "500 побед теневым клоном", "reward": 70},
	{"id": "w_all_kills", "title": "Мастер на все руки", "desc": "Побеждать каждым видом оружия", "reward": 100},
	{"id": "w_collect_all", "title": "Арсенал пенсионерки", "desc": "Собрать всё оружие за один бой", "reward": 120},
	{"id": "w_max", "title": "Заточено", "desc": "Прокачать оружие до максимума", "reward": 80},
	{"id": "w_only_skalka", "title": "Верность традициям", "desc": "Пройти этап только со скалкой", "reward": 200},
	{"id": "i_carpet", "title": "Ковёр на стену", "desc": "Найти ковёр", "reward": 30},
	{"id": "i_firework", "title": "Салют!", "desc": "Использовать фейерверк", "reward": 30},
	{"id": "i_goblet", "title": "Хрусталь из серванта", "desc": "Найти кубок", "reward": 30},
	{"id": "i_radiator", "title": "Дали отопление", "desc": "Найти радиатор", "reward": 30},
	{"id": "i_vacuum", "title": "Чисто-чисто", "desc": "Победить 50 врагов пылесосом", "reward": 60},
	{"id": "i_yupi", "title": "Просто добавь воды", "desc": "Выпить Юпи", "reward": 30},
	{"id": "i_all", "title": "Ничего не выбрасываю", "desc": "Найти все предметы", "reward": 150},
	{"id": "glasses_25", "title": "Четыре глаза хорошо", "desc": "Найти 25 пар очков всего", "reward": 100},
	{"id": "chests_50", "title": "Взломщица", "desc": "Разбить 50 сундуков всего", "reward": 100},
	{"id": "level_25", "title": "Заслуженный работник", "desc": "Достичь 25-го уровня", "reward": 150},
	{"id": "level_50", "title": "Ветеран труда", "desc": "Достичь 50-го уровня", "reward": 300},
	{"id": "level_100", "title": "Народная артистка", "desc": "Достичь 100-го уровня", "reward": 700},
	{"id": "upgrades_100", "title": "Трудный выбор", "desc": "Взять 100 усилений всего", "reward": 100},
	{"id": "cat_first", "title": "Кис-кис", "desc": "Встретить первого кота", "reward": 20},
	{"id": "cat_three", "title": "Кошатница", "desc": "Собрать трёх котов", "reward": 60},
	{"id": "cat_pet_40", "title": "Сорок кошек", "desc": "Погладить кота 40 раз", "reward": 80},
	{"id": "cat_pounce", "title": "В засаде", "desc": "Увидеть прыжок кота", "reward": 20},
	{"id": "cat_lie", "title": "Сладкий сон", "desc": "Увидеть, как кот лежит", "reward": 20},
	{"id": "cat_lick", "title": "Чистюля", "desc": "Увидеть, как кот умывается", "reward": 20},
	{"id": "base_flat", "title": "Отдельная жилплощадь", "desc": "Переехать в свою квартиру", "reward": 150},
	{"id": "base_dacha", "title": "Шесть соток", "desc": "Переехать на дачу", "reward": 400},
	{"id": "base_banya", "title": "С лёгким паром", "desc": "Построить баню", "reward": 60},
	{"id": "base_cellar", "title": "Закрома Родины", "desc": "Построить погреб", "reward": 60},
	{"id": "base_garden", "title": "Урожай", "desc": "Построить огород", "reward": 60},
	{"id": "base_stash", "title": "Заначка", "desc": "Построить тайник", "reward": 60},
	{"id": "base_tv", "title": "Голубой огонёк", "desc": "Поставить телевизор", "reward": 60},
	{"id": "base_all", "title": "Хозяйка", "desc": "Построить всё в жилище", "reward": 500},
	{"id": "talon_1", "title": "Заяц? Нет!", "desc": "Получить первый талон", "reward": 10},
	{"id": "talon_1k", "title": "На чёрный день", "desc": "Накопить 1000 талонов", "reward": 80},
	{"id": "talon_10k", "title": "Под матрасом", "desc": "Накопить 10 000 талонов", "reward": 250},
	{"id": "talon_100k", "title": "Подпольный миллионер", "desc": "Накопить 100 000 талонов", "reward": 600},
	{"id": "spend_50k", "title": "Транжира", "desc": "Потратить 50 000 талонов", "reward": 300},
	{"id": "spend_last", "title": "Всё по талонам", "desc": "Потратить последний талон", "reward": 30},
	{"id": "road_first", "title": "Поехали", "desc": "Завершить первый забег по трассе", "reward": 30},
	{"id": "road_1k", "title": "Бодрым шагом", "desc": "Пробежать 1000 метров", "reward": 40},
	{"id": "road_10k", "title": "Марафонка", "desc": "Пробежать 10 000 метров всего", "reward": 120},
	{"id": "road_100k", "title": "До Москвы пешком", "desc": "Пробежать 100 000 метров всего", "reward": 500},
	{"id": "road_clean", "title": "Без остановок", "desc": "Пройти трассу без урона", "reward": 200},
	{"id": "streak_3", "title": "Заглянула на чай", "desc": "Играть 3 дня подряд", "reward": 40},
	{"id": "streak_7", "title": "Как на работу", "desc": "Играть 7 дней подряд", "reward": 100},
	{"id": "streak_30", "title": "Прописалась", "desc": "Играть 30 дней подряд", "reward": 500},
	{"id": "early_bird", "title": "Ранняя пташка", "desc": "Сыграть с 4 до 6 утра", "reward": 30},
	{"id": "insomnia", "title": "Бессонница", "desc": "Сыграть с 0 до 4 ночи", "reward": 30},
	{"id": "new_year", "title": "С Новым годом", "desc": "Сыграть 31 декабря", "reward": 100},
	{"id": "poke_babka", "title": "Не трогай бабку", "desc": "Нажать на бабку в меню 20 раз", "reward": 30},
	{"id": "zen", "title": "Дзен", "desc": "Стоять на месте 2 минуты", "reward": 80},
	{"id": "no_upgrades", "title": "Экономная", "desc": "Пройти этап без усилений", "reward": 250},
	{"id": "boss_lvl1", "title": "Налегке", "desc": "Победить босса на 1-м уровне", "reward": 300},
	{"id": "lucky_777", "title": "Три топора", "desc": "Закончить бой с 777 талонами", "reward": 77},
	{"id": "cutscenes_all", "title": "Титры читала", "desc": "Посмотреть все катсцены", "reward": 80},
	{"id": "cutscenes_skip", "title": "Некогда мне", "desc": "Пропустить все катсцены", "reward": 40},
	{"id": "ach_25", "title": "Коллекционерка", "desc": "Открыть 25 достижений", "reward": 150},
	{"id": "ach_50", "title": "Уважаемый человек", "desc": "Открыть 50 достижений", "reward": 300},
	{"id": "ach_75", "title": "Герой труда", "desc": "Открыть 75 достижений", "reward": 500},
	{"id": "ach_all", "title": "Царь-бабка", "desc": "Открыть все остальные достижения", "reward": 1500}
]

static func get_standard_weapon_ids() -> Array[String]:
	var res: Array[String] = []
	for id in WEAPONS.keys():
		if bool(WEAPONS[id].get("standard", false)):
			res.append(String(id))
	return res

static func get_upgrade_catalog(allowed_weapons: Array = []) -> Dictionary:
	var out := {}
	for id in WEAPONS.keys():
		if not allowed_weapons.is_empty() and not allowed_weapons.has(id):
			continue
		var info: Dictionary = WEAPONS[id]
		out[id] = info.merged({"id": String(id), "kind": "weapon"}, true)
	for id in PASSIVES.keys():
		var info: Dictionary = PASSIVES[id]
		out[id] = info.merged({"id": String(id), "kind": "passive"}, true)
	return out

static func get_enemy(enemy_type: String) -> Dictionary:
	return ENEMIES.get(enemy_type, ENEMIES["upyr"])
