class_name CustomerArchetypeDB
extends RefCounted
## Data-driven Filipino karinderya customer personalities, preferences, schedules, and non-repeating dialogue pools.

const ARCHETYPES: Dictionary = {
	&"office_worker": {
		"label": "Office Worker",
		"names": ["Ma'am Elena", "Sir Marco", "Kuya Paolo", "Ate Trisha"],
		"visual_presets": ["OfficeFemale", "OfficeMale"],
		"walk_speed": 2.45,
		"base_patience_sec": 36.0,
		"budget_min": 8000,
		"budget_max": 22000,
		"preferred_recipes": ["chicken_adobo", "pork_adobo", "pork_sisig", "fried_chicken", "beef_caldereta"],
		"takeaway_chance": 0.35,
		"order_size_max": 2,
		"return_probability": 0.65,
		"order_lines": [
			"Magandang araw! Mabilis lang po sana — may meeting pa ako. Isang %s po!",
			"Hi Ate! Lunch break ko lang, paki-order po ng %s.",
			"Good afternoon! Available pa ba ang %s? Isa po niyan!",
		],
	},
	&"student": {
		"label": "Student",
		"names": ["Carlo", "Mika", "Miguel", "Paolo"],
		"visual_presets": ["YoungCustomer", "VarsityYouth", "GamerGirl", "GamerBoy"],
		"walk_speed": 2.35,
		"base_patience_sec": 48.0,
		"budget_min": 4500,
		"budget_max": 12000,
		"preferred_recipes": ["tortang_talong", "lumpiang_shanghai", "pancit_bihon", "garlic_rice", "fried_chicken", "chicken_adobo"],
		"takeaway_chance": 0.20,
		"order_size_max": 2,
		"return_probability": 0.72,
		"order_lines": [
			"Ate, magkano po ang %s? Budget meal lang po, isang order!",
			"Gutom na galing klase! Puwede po bang isang %s?",
			"Hello po! Meron pa po bang %s? Isa po, salamat!",
		],
	},
	&"neighborhood_regular": {
		"label": "Neighborhood Regular (Suki)",
		"names": ["Ate Amina", "Nurse Claire", "Kuya Jun", "Ate Bea"],
		"visual_presets": ["AdultFemale", "Nurse", "AdultMale"],
		"walk_speed": 2.10,
		"base_patience_sec": 56.0,
		"budget_min": 7000,
		"budget_max": 20000,
		"preferred_recipes": ["chicken_adobo", "sinigang_na_baboy", "tinolang_manok", "pork_menudo", "bicol_express", "pinakbet"],
		"takeaway_chance": 0.25,
		"order_size_max": 2,
		"return_probability": 0.88,
		"order_lines": [
			"Magandang tanghali, suki! Ang bango ng niluluto — isang %s po!",
			"Dito talaga ako lagi kumakain. Paki-hain po ng paborito kong %s!",
			"Kumusta po! Isa pong %s, sabaw pa lang ulam na!",
		],
	},
	&"family_group": {
		"label": "Family Diner",
		"names": ["Nanay Grace", "Tatay Ramon", "Tita Lorna", "Tito Ben"],
		"visual_presets": ["AdultFemale", "AdultMale", "OfficeFemale"],
		"walk_speed": 1.95,
		"base_patience_sec": 58.0,
		"budget_min": 15000,
		"budget_max": 45000,
		"preferred_recipes": ["sinigang_na_baboy", "chicken_afritada", "pork_menudo", "chopsuey", "beef_caldereta", "chicken_adobo"],
		"takeaway_chance": 0.15,
		"order_size_max": 3,
		"return_probability": 0.80,
		"order_lines": [
			"Para po sa buong pamilya — paki-ready po ng %s!",
			"Magandang gabi! Pagsasaluhan namin ang %s, mukhang masarap!",
			"Hello po! Gusto ng mga bata ng %s, isa pong order!",
		],
	},
	&"elderly_suki": {
		"label": "Elderly Regular",
		"names": ["Lolo Ernie", "Lola Rosa", "Mang Pando", "Aling Nena"],
		"visual_presets": ["ElderlyMale", "ElderlyFemale"],
		"walk_speed": 1.45,
		"base_patience_sec": 68.0,
		"budget_min": 6000,
		"budget_max": 18000,
		"preferred_recipes": ["tinolang_manok", "sinigang_na_baboy", "paksiw_na_bangus", "ginisang_ampalaya", "steamed_white_rice", "chicken_adobo"],
		"takeaway_chance": 0.10,
		"order_size_max": 2,
		"return_probability": 0.90,
		"order_lines": [
			"Magandang araw, iha. May mainit pa bang %s?",
			"Masarap ang lutong-bahay ninyo rito. Isang %s po sana.",
			"Hinay-hinay lang, apo — isang malambot na %s po para sa akin.",
		],
	},
	&"delivery_rider": {
		"label": "Delivery / Takeaway Pickup",
		"names": ["Rider Nico", "Rider Jay", "Kuya Ren", "Ate Chloe"],
		"visual_presets": ["AdultMale", "GamerBoy", "VarsityYouth"],
		"walk_speed": 2.65,
		"base_patience_sec": 38.0,
		"budget_min": 8000,
		"budget_max": 30000,
		"preferred_recipes": ["chicken_adobo", "fried_chicken", "lumpiang_shanghai", "pork_sisig", "pancit_bihon", "pork_adobo"],
		"takeaway_chance": 1.0,
		"order_size_max": 2,
		"return_probability": 0.70,
		"order_lines": [
			"Boss, takeaway pickup po para sa %s!",
			"Magandang araw! Balot po ng %s — wait lang po ako sa pickup counter.",
			"Express order po! Isang takeaway na %s, salamat!",
		],
	},
}

const SATISFIED_LINES: PackedStringArray = [
	"Ang sarap! Lutong-bahay talaga — babalik ako bukas!",
	"Sulit na sulit ang bayad! Maraming salamat po!",
	"Napakainit at malasa! Five stars sa Kusina Katha!",
	"The best karinderya sa barangay! Salamat po!",
]

const WAITING_LINES: PackedStringArray = [
	"Sige po, hintay lang ako rito. Ang bango ng niluluto!",
	"Kumusta na po yung order ko? Gutom na po ako nang kaunti.",
	"Naku, medyo nagmamadali na po ako — malapit na po ba?",
]

const DISSATISFIED_LINES: PackedStringArray = [
	"Pasensya na po, ang tagal na — sa iba na muna ako kakain.",
	"Sayang, ubos na pala o matagal pa. Sa susunod na lang po.",
]

static var _line_cursor: int = 0


static func get_archetype(arch_id: StringName) -> Dictionary:
	return ARCHETYPES.get(arch_id, ARCHETYPES[&"neighborhood_regular"])


static func pick_order_dialogue(arch_id: StringName, dish_summary: String) -> String:
	var lines: Array = get_archetype(arch_id).get("order_lines", ["Isang %s po!"])
	var template: String = String(lines[_line_cursor % lines.size()])
	_line_cursor += 1
	return template % dish_summary


static func pick_satisfaction_line(score: int) -> String:
	_line_cursor += 1
	if score >= 75:
		return SATISFIED_LINES[_line_cursor % SATISFIED_LINES.size()]
	if score >= 45:
		return "Ayos naman po ang kain, salamat!"
	return DISSATISFIED_LINES[_line_cursor % DISSATISFIED_LINES.size()]
