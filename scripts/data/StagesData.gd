class_name StagesData
extends RefCounted

## Конфигурация этапов (режимов игры) и сюжетных катсцен.
## Цикл: Двор панелек (ночь) -> Дорога на Сабес (рассвет) -> Дом, Кот Барсик и чай -> Следующий день!

const STAGES := [
	{
		"id": "courtyard",
		"title": "Этап 1: Двор панелек",
		"subtitle": "Ночь перед Сабесом • Выйди первой, зачисти двор и победи Упыря-Участкового",
		"mode": "arena",
		"bg_theme": "courtyard",
		"music": "doomer_postpunk",
		"boss_music": "soviet_anthem",
		"accent": Color(0.86, 0.24, 0.20, 1.0),
		"boss_id": "upyr_boss",
		"boss_time": 180.0,
		## Промежуточные боссы: победа над ними не заканчивает уровень.
		"mid_bosses": [
			{"time": 65.0, "id": "leshiy", "hp_mult": 0.35},
			{"time": 130.0, "id": "upyr_boss", "hp_mult": 0.5}
		],
		"next_stage": "sunset_road",
		"is_cycle_finale": false,
		"intro_cutscene": "intro_courtyard",
		"outro_cutscene": "outro_courtyard",
		"wave_banners": [
			"",
			"ВОЛНА 1: УПЫРИ ВЫШЛИ ИЗ ПОДЪЕЗДОВ",
			"ВОЛНА 2: ИЗ ПОДВАЛА ЛЕЗУТ КИКИМОРЫ!",
			"ВОЛНА 3: ХТОНЬ ОЗВЕРЕЛА — МОНСТРОВ БОЛЬШЕ!",
			"ВОЛНА 4: ИЗ ПОДВАЛА ПОПОЛЗЛИ УПЫРИ-МАЛЫШИ!",
			"ВОЛНА 5: СУМЕРКИ СГУЩАЮТСЯ — ДЕРЖИСЬ!"
		],
		"enemy_pool": ["upyr", "chert", "kikimora", "upyr_small"],
		"mini_boss_id": "upyr_small",
		"starting_weapons": ["skalka"],
		"allowed_weapons": ["skalka", "avoska", "magnitofon", "zagovor", "mandarin", "shadow_clone"]
	},
	{
		"id": "sunset_road",
		"title": "Этап 2: Дорога на Сабес",
		"subtitle": "Рассвет на трассе • Беги на шабаш раньше всех, лови врата x2/x3 и кидай мандарины!",
		"mode": "runner",
		"bg_theme": "road",
		"music": "sovietwave_drive",
		"boss_music": "soviet_anthem",
		"accent": Color(1.0, 0.56, 0.12, 1.0),
		"boss_id": "leshiy",
		"target_distance": 1200.0,
		"next_stage": "",
		"is_cycle_finale": true,
		"intro_cutscene": "intro_road",
		"outro_cutscene": "outro_home_cat",
		"wave_banners": [
			"",
			"ДОРОЖКА 1: ВПЕРЁД НА САБЕС — ЛОВИ ВРАТА x2!",
			"ДОРОЖКА 2: МАНДАРИНОВЫЙ ЗАЛП И КЛОНЫ!",
			"ДОРОЖКА 3: ИЗ ГАРАЖЕЙ ПОПОЛЗЛИ ЛЕШИ-МАЛЫШИ!",
			"ДОРОЖКА 4: ГАРАЖНЫЙ ЛЕШИЙ ПЕРЕКРЫЛ ТРАССУ!"
		],
		"enemy_pool": ["upyr", "chert", "kikimora", "leshiy_small"],
		"mini_boss_id": "leshiy_small",
		"starting_weapons": ["mandarin", "shadow_clone"],
		"allowed_weapons": ["mandarin", "shadow_clone", "avoska", "magnitofon", "zagovor", "skalka"]
	}
]

const CUTSCENE_TITLES := {
	"intro_courtyard": "ГЛАВА 1 • НОЧНОЙ ВЫХОД НА САБЕС",
	"outro_courtyard": "ГЛАВА 1 • ДВОР ЗАЧИЩЕН",
	"intro_road": "ГЛАВА 2 • ДОРОГА НА САБЕС (РАССВЕТ)",
	"outro_home_cat": "ДОМ • КОТ БАРСИК И ЧАЙ",
	"outro_road": "ГЛАВА 2 • САБЕС РАЗОГНАН"
}

## Сюжетные катсцены: массив слайдов {speaker, text, bg, portrait, tint, home_scene}.
## Если положить рисовку (в т.ч. cat.png) в assets/bg/ или assets/sprites/ — она подхватится автоматически.
const CUTSCENES := {
	"intro_courtyard": [
		{
			"speaker": "БАБА ЗИНА",
			"text": "До меня дошёл слух: нечисть этой ночью собирается на Сабес. Все черти ещё спят по подвалам — выйду-ка я первой и встречу их прямо во дворе!",
			"bg": "courtyard.jpg", "portrait": "babka_walk_4.png", "tint": Color(0.08, 0.06, 0.14, 1.0)
		},
		{
			"speaker": "БАБА ЗИНА",
			"text": "Ночь тёмная, зато скалка наготове, а в авоське всё припасено. Приду на шабаш раньше всех — устрою хтони генеральную уборку!",
			"bg": "courtyard.jpg", "portrait": "babka_walk_1.png", "tint": Color(0.11, 0.07, 0.15, 1.0)
		},
		{
			"speaker": "УПЫРЬ-СОСЕД",
			"text": "Гражданка Зинаида! Вы куда это собрались ночью с банками? На Сабес без очереди через наш двор не пустим!",
			"bg": "courtyard.jpg", "portrait": "upyr.png", "tint": Color(0.14, 0.08, 0.12, 1.0)
		}
	],
	"outro_courtyard": [
		{
			"speaker": "УПЫРЬ-УЧАСТКОВЫЙ",
			"text": "Гражданка Зинаида! Сабес отменяется! Вы нарушаете хтонический покой после 23:00!",
			"bg": "courtyard.jpg", "portrait": "upyr_boss.png", "tint": Color(0.09, 0.12, 0.16, 1.0)
		},
		{
			"speaker": "БАБА ЗИНА",
			"text": "Поздно, участковый — протокол получай скалкой! Двор зачищен, выдвигаюсь на дорогу, пока остальная нечисть не стянулась на Сабес.",
			"bg": "courtyard.jpg", "portrait": "babka_walk_4.png", "tint": Color(0.18, 0.10, 0.08, 1.0)
		}
	],
	"intro_road": [
		{
			"speaker": "БАБА ЗИНА",
			"text": "Выбралась на дорогу — на востоке уже занимается день. Самое время добежать до Сабеса прежде всех и перехватить хтонь по пути!",
			"bg": "courtyard.jpg", "portrait": "babka_walk_4.png", "tint": Color(0.24, 0.13, 0.07, 1.0)
		},
		{
			"speaker": "ТЕНЬ БАБЫ ЗИНЫ",
			"text": "Трасса шумит. Лови дорожные врата x2 и x3, закидывай монстров мандаринами — на Сабес пройдём вдвоём.",
			"bg": "courtyard.jpg", "portrait": "babka_walk_2.png", "tint": Color(0.16, 0.09, 0.22, 1.0)
		},
		{
			"speaker": "БАБА ЗИНА",
			"text": "Ни один чёрт не доберётся до шабаша раньше Бабы Зины. Погнали по трассе!",
			"bg": "courtyard.jpg", "portrait": "babka_walk_0.png", "tint": Color(0.26, 0.14, 0.06, 1.0)
		}
	],
	"outro_home_cat": [
		{
			"speaker": "БАБА ЗИНА",
			"text": "Добралась домой под утро — живая и с полными сумками талонов! Ну что, Барсик, герой твоей миски вернулся!",
			"bg": "kitchen.jpg", "portrait": "home_pair", "home_scene": true, "tint": Color(0.22, 0.13, 0.08, 1.0)
		},
		{
			"speaker": "КОТ БАРСИК",
			"text": "Мяу-р-р! Хозяюшка, давай скорее миску с рыбой и сметаной — я чуть с голоду не пропал, пока ты свой Сабес разгоняла!",
			"bg": "kitchen.jpg", "portrait": "cat", "home_scene": true, "tint": Color(0.26, 0.15, 0.07, 1.0)
		},
		{
			"speaker": "БАБА ЗИНА",
			"text": "Кот наелся, мурчит как трактор, я пью чаёк с мандаринками и кайфую. Вот ради этого и стоило навести порядок!",
			"bg": "kitchen.jpg", "portrait": "babka_walk_1.png", "home_scene": true, "tint": Color(0.24, 0.14, 0.08, 1.0)
		},
		{
			"speaker": "КОТ БАРСИК",
			"text": "Мяу! На улице уже снова смеркается — миска пустая, а под окнами опять шуршит нечисть на новый Сабес. Готовь скалку, хозяюшка!",
			"bg": "kitchen.jpg", "portrait": "home_pair", "home_scene": true, "tint": Color(0.14, 0.08, 0.16, 1.0)
		}
	],
	"outro_road": [
		{
			"speaker": "ГАРАЖНЫЙ ЛЕШИЙ",
			"text": "Ох, и крепкие же у тебя мандарины, Зинаида... Всю дорогу разворотила, к Сабесу никого не пустила...",
			"bg": "courtyard.jpg", "portrait": "leshiy.png", "tint": Color(0.14, 0.17, 0.10, 1.0)
		},
		{
			"speaker": "БАБА ЗИНА",
			"text": "Пятилетка выполнена досрочно! Дорога чистая, Сабес разогнан — но хтонь ещё не знает, что будет завтра!",
			"bg": "courtyard.jpg", "portrait": "babka_walk_4.png", "tint": Color(0.22, 0.13, 0.07, 1.0)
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

static func get_cutscene_title(cutscene_id: String) -> String:
	return String(CUTSCENE_TITLES.get(cutscene_id, "СЮЖЕТНАЯ СЦЕНА"))
