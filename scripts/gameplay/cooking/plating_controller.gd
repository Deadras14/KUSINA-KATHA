class_name PlatingController
extends Node3D
## Plating Station controller managing plate selection, portion transfer, rice scoop, sauce/garnish, and presentation score.

signal dish_plated_ready(dish_record: Dictionary)

@onready var plate_mount: Node3D = get_node_or_null("PlateMount") as Node3D
@onready var dish_mount: Node3D = get_node_or_null("DishMount") as Node3D
@onready var rice_mount: Node3D = get_node_or_null("RiceMount") as Node3D

var has_plate: bool = false
var has_food: bool = false
var has_rice: bool = false
var has_sauce_or_garnish: bool = false


func reset_station() -> void:
	has_plate = false
	has_food = false
	has_rice = false
	has_sauce_or_garnish = false
	for m: Node3D in [dish_mount, rice_mount]:
		if m != null:
			for c: Node in m.get_children():
				c.queue_free()


func plate_completed_dish(recipe: Dictionary, include_rice: bool, include_sauce_garnish: bool) -> float:
	has_plate = true
	has_food = true
	has_rice = include_rice
	has_sauce_or_garnish = include_sauce_garnish

	var plated_path: String = String(recipe.get("plated_model_path", "res://assets/food/kaykit/food_stew.gltf"))
	if dish_mount != null and ResourceLoader.exists(plated_path):
		for c: Node in dish_mount.get_children():
			c.queue_free()
		var ps: PackedScene = load(plated_path) as PackedScene
		if ps != null:
			dish_mount.add_child(ps.instantiate())

	if rice_mount != null:
		for c: Node in rice_mount.get_children():
			c.queue_free()
		if include_rice and ResourceLoader.exists("res://assets/food/kenney/rice-ball.glb"):
			var rps: PackedScene = load("res://assets/food/kenney/rice-ball.glb") as PackedScene
			if rps != null:
				rice_mount.add_child(rps.instantiate())

	var score_norm: float = 0.70
	var needs_rice: bool = bool(recipe.get("requires_rice_on_plate", false))
	if (not needs_rice) or include_rice:
		score_norm += 0.15
	if include_sauce_garnish:
		score_norm += 0.15
	return clampf(score_norm, 0.0, 1.0)
