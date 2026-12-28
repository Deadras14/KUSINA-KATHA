class_name DeveloperDebugHUD
extends Control
## Developer-Only Real-Time Diagnostics Overlay (Toggle with F3; hidden in release builds).
## Displays live Player, Customer AI/Nav, Cooking, OrderManager, and Staff telemetry.

@onready var lbl_debug_text: Label = %LblDebugText


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_F3:
		visible = not visible


func _process(_delta: float) -> void:
	if not visible or lbl_debug_text == null:
		return
	var lines: PackedStringArray = PackedStringArray()
	lines.append("=== KUSINA KATHA DEVELOPER DEBUG HUD (F3 to toggle) ===")

	# 1. Player telemetry
	var player: PlayerController = get_tree().get_first_node_in_group(&"player") as PlayerController
	if player != null:
		var spd: float = Vector2(player.velocity.x, player.velocity.z).length()
		var anim_st: String = player.anim_controller.get_state_name() if player.anim_controller != null else "N/A"
		var rigged: bool = player.anim_controller.has_skeletal_rig if player.anim_controller != null else false
		lines.append("[PLAYER] Pos=(%.2f, %.2f) | Speed=%.2f m/s | Floor=%s | Rigged=%s | Anim=%s" % [
			player.global_position.x, player.global_position.z, spd, str(player.is_on_floor()), str(rigged), anim_st
		])

	# 2. Cooking telemetry
	var rec_name: String = String(CookingManager.active_recipe.get("recipe_name", "IDLE"))
	var b: BurnerController = CookingManager.stove.get_selected_burner() if CookingManager.stove != null else null
	lines.append("[COOKING] Recipe=%s | NextStep=%s | Heat=%d | Progress=%.0f%% | LPG=%.0fg" % [
		rec_name,
		CookingManager.get_expected_next_step() if not CookingManager.active_recipe.is_empty() else "NONE",
		b.get_heat() if b != null else 0,
		CookingManager.timer.get_progress_ratio() * 100.0,
		CookingManager.stove.lpg_grams_remaining if CookingManager.stove != null else 0.0,
	])

	# 3. Orders & Display telemetry
	lines.append("[ORDERS] Active=%d | Served=%d | OrderableMenu=%d | DisplayStock=%s" % [
		OrderManager.active_orders.size(),
		OrderManager.total_customers_served,
		OrderManager.get_available_orderable_recipes().size(),
		str(OrderManager.display_menu_stock.keys()),
	])

	# 4. Customer AI telemetry
	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	if spawner != null:
		lines.append("[CUSTOMERS] Live Agents=%d (AutoSpawn=%s)" % [spawner.active_customers.size(), str(spawner.auto_spawn_enabled)])
		for a: CustomerAIAgent in spawner.active_customers:
			if is_instance_valid(a):
				var info: Dictionary = a.get_debug_info()
				lines.append("  • %s (%s): State=%s | Spd=%.2f | Anim=%s | Order=%s | Pat=%d%%" % [
					String(info["id"]), String(info["name"]), String(info["state"]),
					float(info["speed"]), String(info["anim"]), String(info["order_id"]), int(info["patience_pct"])
				])

	lbl_debug_text.text = "\n".join(lines)
