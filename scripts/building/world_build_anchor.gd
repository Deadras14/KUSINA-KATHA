class_name WorldBuildAnchor
extends Node3D
## Binds Karinderya_Main's dynamic PlacedFurniture & Expansion visual layer to RestaurantBuilding autoload.


func _ready() -> void:
	if RestaurantBuilding != null:
		RestaurantBuilding.bind_world_container(self)
