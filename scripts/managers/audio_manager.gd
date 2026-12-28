extends Node
## Mobile-friendly pooled audio manager routed through `default_bus_layout.tres` (Master, BGM, SFX, Ambience, UI).
## Supports restaurant ambience, outdoor ambience, kitchen ambience, footsteps, door chimes, and UI feedback.

const CUES: Dictionary = {
	"ui_tap": "res://assets/audio/ui/ui_tap.wav",
	"service_bell": "res://assets/audio/sfx/service_bell.wav",
	"register_chime": "res://assets/audio/sfx/register_chime.wav",
	"stove_sizzle": "res://assets/audio/sfx/stove_sizzle.wav",
	"footstep_tile": "res://assets/audio/sfx/footstep_tile.wav",
	"door_chime": "res://assets/audio/sfx/door_chime.wav",
	"restaurant_ambience": "res://assets/audio/ambience/restaurant_ambience.wav",
	"outdoor_ambience": "res://assets/audio/ambience/outdoor_ambience.wav",
	"kitchen_ambience": "res://assets/audio/ambience/kitchen_ambience.wav",
}

var _ui_player: AudioStreamPlayer = null
var _ambience_player: AudioStreamPlayer = null
var _kitchen_amb_player: AudioStreamPlayer = null
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0


func _ready() -> void:
	_ui_player = AudioStreamPlayer.new()
	_ui_player.bus = &"UI"
	add_child(_ui_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.bus = &"Ambience"
	_ambience_player.volume_db = -10.0
	add_child(_ambience_player)

	_kitchen_amb_player = AudioStreamPlayer.new()
	_kitchen_amb_player.bus = &"Ambience"
	_kitchen_amb_player.volume_db = -12.0
	add_child(_kitchen_amb_player)

	for i: int in range(6):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_pool.append(p)


func play_ui_tap() -> void:
	play_cue(&"ui_tap", &"UI")


func play_footstep() -> void:
	play_cue(&"footstep_tile", &"SFX")


func play_door_chime() -> void:
	play_cue(&"door_chime", &"SFX")


func start_ambience(cue_id: StringName = &"restaurant_ambience", include_kitchen: bool = true) -> void:
	var path: String = String(CUES.get(String(cue_id), ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		var stream: AudioStream = load(path) as AudioStream
		if stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		_ambience_player.stream = stream
		if not _ambience_player.playing:
			_ambience_player.play()
	if include_kitchen:
		var kpath: String = String(CUES.get("kitchen_ambience", ""))
		if ResourceLoader.exists(kpath):
			var kstream: AudioStream = load(kpath) as AudioStream
			if kstream is AudioStreamWAV:
				(kstream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			_kitchen_amb_player.stream = kstream
			if not _kitchen_amb_player.playing:
				_kitchen_amb_player.play()


func stop_ambience() -> void:
	_ambience_player.stop()
	_kitchen_amb_player.stop()


func play_cue(cue_id: StringName, bus_name: StringName = &"SFX") -> void:
	var path: String = String(CUES.get(String(cue_id), ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return
	if bus_name == &"UI":
		_ui_player.stream = stream
		_ui_player.play()
		return
	var player: AudioStreamPlayer = _sfx_pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _sfx_pool.size()
	player.bus = bus_name
	player.stream = stream
	player.play()
