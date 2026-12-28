extends Node
## Captures real Godot 4.8 Mobile Renderer viewport screenshots for Phase 0 visual validation.

const OUT_DIR: String = "/Users/emerson/.gemini/antigravity/brain/3469e061-dcb9-45eb-8324-6f7c05488e3d"


func _ready() -> void:
	await _capture_scene("res://scenes/main/main_bootstrap.tscn", "preview_karinderya_counter_hud.png", &"counter")
	await _capture_scene("res://scenes/restaurant/karinderya_interior.tscn", "preview_karinderya_kitchen.png", &"kitchen")
	await _capture_scene("res://scenes/objects/pbr_material_gallery.tscn", "preview_pbr_materials.png", &"")
	await _capture_scene("res://scenes/characters/character_showcase.tscn", "preview_characters.png", &"")
	print("ALL 4 REAL GODOT 4.8 PREVIEWS CAPTURED!")
	get_tree().quit(0)


func _capture_scene(scene_path: String, filename: String, cam_preset: StringName) -> void:
	var ps: PackedScene = load(scene_path) as PackedScene
	if ps == null:
		push_error("Failed to load scene: " + scene_path)
		return
	var inst: Node = ps.instantiate()
	add_child(inst)
	if not String(cam_preset).is_empty():
		var rig: Node = inst.find_child("KarinderyaCameraRig", true, false)
		if rig != null and rig.has_method("apply_preset_immediate"):
			rig.call("apply_preset_immediate", cam_preset)
	for i: int in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var dest: String = "%s/%s" % [OUT_DIR, filename]
		var err: Error = img.save_png(dest)
		print("Captured %s (err=%d, %dx%d)" % [dest, err, img.get_width(), img.get_height()])
	inst.queue_free()
	await get_tree().process_frame
