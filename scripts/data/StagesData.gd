class_name StagesData
extends RefCounted

## Конфигурация этапов (режимов игры) и сюжетных катсцен.
## Чтобы добавить новый этап — допишите 1 словарь в STAGES (и при желании катсцену в CUTSCENES).

const STAGES := [
	{
		"id": "courtyard",
		"title": "Этап 1: Двор панелек",
		"subtitle": "Свободная арена • Выживи 3 минуты и победи Упыря-Участкового (или уйди в бесконечный режим)",
		"mode": "arena",
		"bg_theme": "courtyard",
		"music": "doomer_postpunk",
		"boss_music": "soviet_anthem",
		"accent": Color(0.86, 0.24, 0.20, 1.0),
		"boss_id": "upyr_boss",
		"boss_time": 180.0,
		"next_stage": "sunset_road",
		"intro_cutscene": "intro_courtyard",
		"outro_cutscene": "outro_courtyard",
		"wave_banners": [
			"",
			"ВОЛНА 1: УПЫРИ ВЫШЛИ ИЗ ПОДЪЕЗДОВ",
			"ВОЛНА 2: ИЗ ПОДВАЛА ЛЕЗУТ КИКИМОРЫ!",
			"ВОЛНА 3: ХТОНЬ ОЗВЕРЕЛА — МОНСТРОВ БОЛЬШЕ!",
			"ВОЛНА 4: НЕЧИСТЬ ИДЕТ СТЕНОЙ ИЗ ГАРАЖЕЙ!",
			"ВОЛНА 5: СУМЕРКИ СГУЩАЮТСЯ — ДЕРЖИСЬ!"
		],
		"enemy_pool": ["upyr", "chert", "kikimora"],
		"starting_weapons": ["skalka"],
		"allowed_weapons": ["skalka", "avoska", "magnitofon", "zagovor", "mandarin", "shadow_clone"]
	},
	{
		"id": "sunset_road",
		"title": "Этап 2: Трасса в закат",
		"subtitle": "Беговая дорожка • Двигайся влево-вправо, лови врата x2 / x3 и закидывай хтонь мандаринами!",
		"mode": "runner",
		"bg_theme": "road",
		"music": "sovietwave_drive",
		"boss_music": "soviet_anthem",
		"accent": Color(1.0, 0.56, 0.12, 1.0),
		"boss_id": "leshiy",
		"target_distance": 1200.0,
		"next_stage": "",
		"intro_cutscene": "intro_road",
		"outro_cutscene": "outro_road",
		"wave_banners": [
			"",
			"ДОРОЖКА 1: ВПЕРЁД ПО ТРАССЕ — ЛОВИ ВРАТА x2!",
			"ДОРОЖКА 2: МАНДАРИНОВЫЙ ЗАЛП И КЛОНЫ!",
			"ДОРОЖКА 3: ГАРАЖНЫЙ ЛЕШИЙ ПЕРЕКРЫЛ ТРАССУ!"
		],
		"enemy_pool": ["upyr", "chert", "kikimora"],
		"starting_weapons": ["mandarin", "shadow_clone"],
		"allowed_weapons": ["mandarin", "shadow_clone", "avoska", "magnitofon", "zagovor", "skalka"]
	}
]

## Сюжетные катсцены: массив слайдов {speaker, text, bg, portrait, tint}.
## Если положить рисовку в assets/bg/ или assets/sprites/ — она подхватится автоматически.
const CUTSCENES := {
	"intro_courtyard": [
		{
			"speaker": "БАБА ЗИНА",
			"text": "Тихий вечерний двор... Только почему из подвала опять лезет хтонь под пост-панк?",
			"bg": "courtyard.jpg", "portrait": "babka_walk_3.png", "tint": Color(0.14, 0.08, 0.12, 1.0)
		},
		{
			"speaker": "БАБА ЗИНА",
			"text": "Скалку взяла, авоську завязала. Разомнёмся — а там и до трассы доберёмся!",
			"bg": "courtyard.jpg", "portrait": "babka_walk_1.png", "tint": Color(0.18, 0.09, 0.10, 1.0)
		}
	],
	"outro_courtyard": [
		{
			"speaker": "УПЫРЬ-УЧАСТКОВЫЙ",
			"text": "Гражданка Зинаида! Вы нарушаете тишину хтонического покоя после 23:00!",
			"bg": "courtyard.jpg", "portrait": "upyr.png", "tint": Color(0.10, 0.14, 0.16, 1.0)
		},
		{
			"speaker": "БАБА ЗИНА",
			"text": "Вот тебе протокол скалкой! Пора выдвигаться на трассу — там уже мандарины стынут.",
			"bg": "courtyard.jpg", "portrait": "babka_walk_3.png", "tint": Color(0.18, 0.10, 0.08, 1.0)
		}
	],
	"intro_road": [
		{
			"speaker": "БАБА ЗИНА",
			"text": "Трасса в закат! Тут маневрируем влево-вправо, ловим врата x2 / x3 и жарим мандаринами!",
			"bg": "courtyard.jpg", "portrait": "babka_walk_3.png", "tint": Color(0.22, 0.11, 0.06, 1.0)
		},
		{
			"speaker": "ТЕНЬ БАБЫ ЗИНЫ",
			"text": "Теневое клонирование активно. Сколько бы ни лезло монстров — мы теперь вдвоём.",
			"bg": "courtyard.jpg", "portrait": "babka_walk_2.png", "tint": Color(0.12, 0.07, 0.22, 1.0)
		}
	],
	"outro_road": [
		{
			"speaker": "ГАРАЖНЫЙ ЛЕШИЙ",
			"text": "Ох, и крепкие же у тебя мандарины, Зинаида...",
			"bg": "courtyard.jpg", "portrait": "chert.png", "tint": Color(0.14, 0.16, 0.10, 1.0)
		},
		{
			"speaker": "БАБА ЗИНА",
			"text": "Пятилетка выполнена досрочно! Но хтонь ещё не знает, что будет завтра...",
			"bg": "courtyard.jpg", "portrait": "babka_walk_3.png", "tint": Color(0.20, 0.10, 0.08, 1.0)
		}
	]
}

static func get_stage(stage_id: String) -> Dictionary:
	for st in STAGES:
		if String(st["id"]) == stage_id:
			return st
	return STAGES[0]

static func get_cutscene(cutscene_id: String) -> Array:
	return CUTSCENES.get(cutscene_id, [])
