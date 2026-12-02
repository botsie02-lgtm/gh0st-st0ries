extends Node
## Scene-owned mixer. No autoload, global bus mutation, save or gameplay state.
const Bank = preload("res://assets/audio/cue_bank.gd")
signal cue_requested(cue_id: String, caption: String)
signal cue_unavailable(cue_id: String)
const GROUPS := ["ambient", "music", "sfx"]
var _players: Dictionary = {}
var _active: Dictionary = {}
var _cache: Dictionary = {}
var _levels := {"ambient": 0.7, "music": 0.55, "sfx": 0.8}
var _master := 0.8
var _muted := false

func _ready() -> void:
	for group in GROUPS:
		var player := AudioStreamPlayer.new()
		player.name = "Cue_" + group
		add_child(player)
		_players[group] = player
		_active[group] = ""
		player.finished.connect(_finished.bind(group))
	_apply_levels()

func _exit_tree() -> void:
	stop_all()
	_cache.clear()

func _finished(group: String) -> void:
	var player := _players.get(group) as AudioStreamPlayer
	if is_instance_valid(player) and not player.playing:
		_active[group] = ""
		player.stream = null

func _build_stream(cue_id: String) -> AudioStreamWAV:
	return Bank.build(cue_id)

func get_stream(cue_id: String) -> AudioStreamWAV:
	if not Bank.CUES.has(cue_id):
		return null
	if not _cache.has(cue_id):
		var stream := _build_stream(cue_id)
		if stream == null or stream.data.is_empty():
			return null
		_cache[cue_id] = stream
	return _cache[cue_id] as AudioStreamWAV

func play_cue(cue_id: String) -> bool:
	var info := Bank.metadata(cue_id)
	# Captions are requested even on mute or if a known resource fails.
	if not info.is_empty():
		cue_requested.emit(cue_id, str(info.caption))
	if info.is_empty() or not is_inside_tree() or not is_node_ready():
		cue_unavailable.emit(cue_id)
		return false
	var group: String = info.group
	var player := _players.get(group) as AudioStreamPlayer
	var stream := get_stream(cue_id)
	if not is_instance_valid(player) or stream == null:
		cue_unavailable.emit(cue_id)
		return false
	if player.playing and _active.get(group) == cue_id and bool(info.loop):
		return true
	player.stop()
	player.stream = stream
	_active[group] = cue_id
	_apply_levels()
	player.play()
	return true

func stop_group(group: String) -> void:
	var player := _players.get(group) as AudioStreamPlayer
	if is_instance_valid(player):
		player.stop()
		player.stream = null
	_active[group] = ""

func stop_all() -> void:
	for group in GROUPS:
		stop_group(group)

func transition_to(ambient_id: String = "", music_id: String = "") -> bool:
	# Explicit cuts, not overlapping scene beds. Blank means intentional silence.
	stop_all()
	var ok := true
	for pair in [[ambient_id, "ambient"], [music_id, "music"]]:
		var cue: String = pair[0]
		if cue.is_empty():
			continue
		if Bank.metadata(cue).get("group", "") != pair[1]:
			cue_unavailable.emit(cue)
			ok = false
		elif not play_cue(cue):
			ok = false
	return ok

func active_cue(group: String) -> String:
	return str(_active.get(group, ""))

func set_master_volume(value: float) -> void:
	_master = clampf(value, 0.0, 1.0) if is_finite(value) else 0.0
	_apply_levels()

func set_group_volume(group: String, value: float) -> bool:
	if not _levels.has(group):
		return false
	_levels[group] = clampf(value, 0.0, 1.0) if is_finite(value) else 0.0
	_apply_levels()
	return true

func set_muted(value: bool) -> void:
	_muted = value
	_apply_levels()

func effective_volume(group: String) -> float:
	if _muted or not _levels.has(group):
		return 0.0
	return _master * float(_levels[group])

func _apply_levels() -> void:
	for group in GROUPS:
		var player := _players.get(group) as AudioStreamPlayer
		if is_instance_valid(player):
			var gain := effective_volume(group)
			player.volume_linear = gain
