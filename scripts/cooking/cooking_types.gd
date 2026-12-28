class_name CookingTypes
extends RefCounted
## Core enums and quality scoring rules for the KUSINA KATHA cooking pipeline.

enum StepAction {
	SELECT_INGREDIENT = 0,
	WASH = 1,
	CHOP = 2,
	MEASURE = 3,
	FRY = 4,
	BOIL = 5,
	SIMMER = 6,
	STIR = 7,
	PLATE = 8,
	SERVE = 9,
}

enum StationType {
	PREP_SINK = 0,
	CHOPPING_BOARD = 1,
	LPG_STOVE = 2,
	RICE_STEAMER = 3,
	PLATING_COUNTER = 4,
	BAIN_MARIE_DISPLAY = 5,
	COLD_STORAGE = 6,
}

enum HeatLevel {
	OFF = 0,
	LOW_SIMMER = 1,   # ~85-95 C (Adobo, Bulalo, Sinigang, Bicol Express)
	MEDIUM_BOIL = 2,  # ~100 C (Tinola, Sinaing na Kanin)
	HIGH_FRY = 3,     # ~175-190 C (Lumpiang Shanghai, Fried Chicken, Sisig, Tortang Talong)
	OVERHEAT = 4,     # >210 C (Burn risk)
}

enum QualityGrade {
	BURNED_OR_SPOILED = 0,
	KULANG_SA_TIMPLA = 1,
	LUTONG_KARINDERYA = 2,
	MASARAP = 3,
	LUTONG_BAHAY_ESPESYAL = 4,
}


static func evaluate_quality_grade(temp_accuracy: float, duration_accuracy: float, prep_accuracy: float) -> QualityGrade:
	var weighted: float = clampf((temp_accuracy * 0.35) + (duration_accuracy * 0.35) + (prep_accuracy * 0.30), 0.0, 1.0)
	if weighted < 0.25:
		return QualityGrade.BURNED_OR_SPOILED
	if weighted < 0.55:
		return QualityGrade.KULANG_SA_TIMPLA
	if weighted < 0.78:
		return QualityGrade.LUTONG_KARINDERYA
	if weighted < 0.92:
		return QualityGrade.MASARAP
	return QualityGrade.LUTONG_BAHAY_ESPESYAL
