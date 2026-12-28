extends Node
## Official identity, platform constraints, and progression constants for KUSINA KATHA.

const GAME_TITLE: String = "KUSINA KATHA"
const GAME_SUBTITLE: String = "BUHAY KARINDERYA"
const GAME_TAGLINE: String = "Mula Isang Munting Kainan, Hanggang sa Pangarap na Kainan."
const BUILD_PHASE: String = "Phase 0 — Foundation"

const ARC_1_START: int = 1
const ARC_1_END: int = 150
const ARC_2_START: int = 151
const ARC_2_END: int = 300
const TOTAL_STAGES: int = 300

enum QualityTier {
	LOW_MOBILE = 0,
	BALANCED_MOBILE = 1,
	HIGH_MOBILE = 2,
}

var current_quality_tier: QualityTier = QualityTier.BALANCED_MOBILE


func apply_mobile_quality_tier(tier: QualityTier) -> void:
	current_quality_tier = tier
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	match tier:
		QualityTier.LOW_MOBILE:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_scale = 0.80
		QualityTier.BALANCED_MOBILE:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.scaling_3d_scale = 1.0
		QualityTier.HIGH_MOBILE:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.scaling_3d_scale = 1.0
