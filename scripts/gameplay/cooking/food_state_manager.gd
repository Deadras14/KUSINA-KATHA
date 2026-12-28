class_name FoodStateManager
extends Node3D
## Manages 3D food visual states (RAW -> SEASONED -> COOKING -> COOKED -> BURNED) and mobile-safe CPUParticles3D
## steam, boiling bubbles, frying sizzle, and overheat smoke effects.

enum VisualState {
	EMPTY = 0,
	RAW = 1,
	SEASONED = 2,
	COOKING = 3,
	COOKED = 4,
	BURNED = 5,
}

const STATE_MODELS: Dictionary = {
	VisualState.RAW: "res://assets/ingredients/kenney/meat-raw.glb",
	VisualState.SEASONED: "res://assets/ingredients/kaykit/food_ingredient_steak_pieces.gltf",
	VisualState.COOKING: "res://assets/food/kaykit/food_stew.gltf",
	VisualState.COOKED: "res://assets/food/kaykit/food_stew.gltf",
	VisualState.BURNED: "res://assets/food/quaternius_food/Steak_burned.fbx",
}

@onready var food_mount: Node3D = get_node_or_null("FoodMount") as Node3D
@onready var steam_particles: CPUParticles3D = get_node_or_null("SteamParticles") as CPUParticles3D
@onready var smoke_particles: CPUParticles3D = get_node_or_null("SmokeParticles") as CPUParticles3D
@onready var fry_particles: CPUParticles3D = get_node_or_null("FryParticles") as CPUParticles3D

var current_visual_state: VisualState = VisualState.EMPTY


func set_food_visual_state(state: VisualState, cooked_override_path: String = "") -> void:
	current_visual_state = state
	if food_mount != null:
		for c: Node in food_mount.get_children():
			c.queue_free()
		var mpath: String = cooked_override_path if (state == VisualState.COOKED and not cooked_override_path.is_empty()) else String(STATE_MODELS.get(state, ""))
		if not mpath.is_empty() and ResourceLoader.exists(mpath):
			var ps: PackedScene = load(mpath) as PackedScene
			if ps != null:
				food_mount.add_child(ps.instantiate())


func update_cooking_effects(method: String, heat_level: int, is_overheating: bool, is_burned: bool) -> void:
	var active: bool = heat_level > 0 and current_visual_state != VisualState.EMPTY
	if steam_particles != null:
		steam_particles.emitting = active and (method == "boil" or method == "simmer") and not is_burned
	if fry_particles != null:
		fry_particles.emitting = active and method == "fry" and heat_level >= 3 and not is_burned
	if smoke_particles != null:
		smoke_particles.emitting = active and (is_overheating or is_burned)
