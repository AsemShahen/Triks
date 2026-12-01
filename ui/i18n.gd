class_name I18n
extends RefCounted
## Tiny runtime localisation layer.
##
## The UI is built in code, so plain dictionaries are simpler (and easier to
## test headlessly) than imported translation resources. English is the
## default language; Arabic is available from the settings screen or with the
## language button on the main menu.

const EN := "en"
const AR := "ar"
const DEFAULT_LANGUAGE := EN
const LANGUAGES: Array[String] = [EN, AR]

static var language: String = DEFAULT_LANGUAGE

const STRINGS: Dictionary = {
	EN: {
		"app_name": "Trix",
		"subtitle": "The classic card game — 4 kingdoms, 5 contracts",
		"new_vs_ai": "New game vs computer",
		"new_local": "Local game — 4 players",
		"settings": "Settings",
		"language_switch": "العربية",
		"quit": "Quit",
		"footer": "Works offline — Godot 4",
		"menu": "Menu",
		"round_info": "Round %d / %d   •   Kingdom %d / %d",
		"choosing_contract": "%s is choosing a contract…",
		"no_card": "%s — no matching card",
		"your_turn": "Your turn — choose a card",
		"player_turn": "%s's turn — choose a card",
		"thinking": "%s is thinking…",
		"seat_you": "You",
		"seat_computer": "Computer %d",
		"seat_player": "Player %d",
		"took_king": "Took the King of Hearts!",
		"queens_n": "Queens: %d",
		"diamonds_n": "Diamonds: %d",
		"tricks_n": "Tricks: %d",
		"cards_n": "Cards: %d",
		"doubled": "Doubled",
		"doubled_prefix": "Doubled • %s",
		"choose_contract": "Choose a contract",
		"kingdom_n": "%s — Kingdom %d",
		"doubling_title": "Doubling — %s",
		"doubling_help": "You may reveal a card before play to double its penalty:\nwhoever takes it loses double, and you gain its value.",
		"double_card": "Double %s",
		"no_doubling": "No doubling",
		"round_finished": "Round finished — %s",
		"header_player": "Player",
		"header_round": "Round",
		"header_total": "Total",
		"continue": "Continue",
		"final_results": "Final results",
		"new_game": "New game",
		"main_menu": "Main menu",
		"back_to_menu_q": "Back to the main menu?",
		"lose_progress": "You will lose the current game.",
		"yes_back": "Yes, go back",
		"keep_playing": "Keep playing",
		"close_game": "Close game",
		"quit_question": "Are you sure you want to close the game?",
		"yes": "Yes",
		"no": "No",
		"settings_title": "Settings",
		"kingdoms": "Kingdoms",
		"kingdoms_1": "1 kingdom — 5 rounds",
		"kingdoms_2": "2 kingdoms — 10 rounds",
		"kingdoms_3": "3 kingdoms — 15 rounds",
		"kingdoms_4": "4 kingdoms — 20 rounds",
		"allow_doubling": "Allow doubling",
		"hearts_restriction": "Forbid leading hearts in King of Hearts",
		"language": "Language",
		"save": "Save",
		"back": "Back",
		"card_of": "%s of %s",
	},
	AR: {
		"app_name": "تريكس",
		"subtitle": "لعبة الورق الشعبية — ٤ ممالك، ٥ طلبات",
		"new_vs_ai": "لعبة جديدة ضد الكمبيوتر",
		"new_local": "لعبة محلية — ٤ لاعبين",
		"settings": "الإعدادات",
		"language_switch": "English",
		"quit": "خروج",
		"footer": "يعمل بدون إنترنت — Godot 4",
		"menu": "القائمة",
		"round_info": "الجولة %d / %d   •   المملكة %d / %d",
		"choosing_contract": "%s يختار الطلب...",
		"no_card": "%s — لا توجد ورقة مناسبة",
		"your_turn": "دورك — اختر ورقة",
		"player_turn": "دور %s — اختر ورقة",
		"thinking": "%s يفكّر...",
		"seat_you": "أنت",
		"seat_computer": "الكمبيوتر %d",
		"seat_player": "اللاعب %d",
		"took_king": "أخذ ملك الكبة!",
		"queens_n": "بنات: %d",
		"diamonds_n": "ديناري: %d",
		"tricks_n": "أكلات: %d",
		"cards_n": "أوراق: %d",
		"doubled": "مضاعف",
		"doubled_prefix": "مضاعف • %s",
		"choose_contract": "اختر الطلب",
		"kingdom_n": "%s — المملكة %d",
		"doubling_title": "التدبيل — %s",
		"doubling_help": "يمكنك كشف ورقة قبل البدء لمضاعفة عقوبتها:\nمن يأخذها يخسر ضعف النقاط، وأنت تكسب قيمتها.",
		"double_card": "دبّل %s",
		"no_doubling": "بدون تدبيل",
		"round_finished": "انتهت جولة %s",
		"header_player": "اللاعب",
		"header_round": "الجولة",
		"header_total": "المجموع",
		"continue": "متابعة",
		"final_results": "النتائج النهائية",
		"new_game": "لعبة جديدة",
		"main_menu": "القائمة الرئيسية",
		"back_to_menu_q": "العودة للقائمة الرئيسية؟",
		"lose_progress": "ستفقد تقدّم اللعبة الحالية.",
		"yes_back": "نعم، عودة",
		"keep_playing": "متابعة اللعب",
		"close_game": "إغلاق اللعبة",
		"quit_question": "هل أنت متأكد من إغلاق اللعبة؟",
		"yes": "نعم",
		"no": "لا",
		"settings_title": "الإعدادات",
		"kingdoms": "عدد الممالك",
		"kingdoms_1": "١ — ٥ جولات",
		"kingdoms_2": "٢ — ١٠ جولات",
		"kingdoms_3": "٣ — ١٥ جولة",
		"kingdoms_4": "٤ — ٢٠ جولة",
		"allow_doubling": "السماح بالتدبيل",
		"hearts_restriction": "منع البدء بالكبة في شيخ الكبة",
		"language": "اللغة",
		"save": "حفظ",
		"back": "رجوع",
		"card_of": "%s %s",
	},
}


static func set_language(code: String) -> void:
	language = code if STRINGS.has(code) else DEFAULT_LANGUAGE


static func is_rtl() -> bool:
	return language == AR


static func t(key: String) -> String:
	var table: Dictionary = STRINGS.get(language, STRINGS[DEFAULT_LANGUAGE])
	return str(table.get(key, STRINGS[DEFAULT_LANGUAGE].get(key, key)))


static func f(key: String, values: Array) -> String:
	return t(key) % values


static func contract_name(contract: int) -> String:
	var table: Dictionary = TrixRules.NAMES_EN if language == EN else TrixRules.NAMES_AR
	return str(table.get(contract, "?"))


static func contract_description(contract: int) -> String:
	var table: Dictionary = TrixRules.DESCRIPTIONS_EN if language == EN else TrixRules.DESCRIPTIONS_AR
	return str(table.get(contract, ""))


static func card_name(card: int) -> String:
	var rank_name: String = TrixCards.RANK_NAMES[TrixCards.rank(card)]
	var suits: Array = TrixCards.SUIT_NAMES_EN if language == EN else TrixCards.SUIT_NAMES_AR
	return f("card_of", [rank_name, suits[TrixCards.suit(card)]])
