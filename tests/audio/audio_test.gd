extends SceneTree
const Bank = preload("res://assets/audio/cue_bank.gd")
const CueScene = preload("res://systems/audio/cue_player.tscn")
const Player = preload("res://systems/audio/cue_player.gd")
class MissingPlayer extends Player:
	func _build_stream(_cue_id: String) -> AudioStreamWAV:
		return null

var failures := 0
var captions := 0
var unavailable := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: ", label)
	else:
		failures += 1
		printerr("FAIL: ", label)

func _run() -> void:
	var expected := ["street_ambience", "bus_arrival", "bus_anomaly", "office_ambience", "ui_confirm", "opening_theme"]
	_check(Bank.CUES.size() == expected.size(), "six contracted cues")
	for cue in expected:
		var info := Bank.metadata(cue)
		var stream := Bank.build(cue)
		_check(stream != null, cue + " resource builds")
		if stream == null:
			continue
		var data := stream.data
		_check(stream.format == AudioStreamWAV.FORMAT_16_BITS and stream.mix_rate == Bank.RATE and not stream.stereo, cue + " PCM format")
		var frames := int(float(info.seconds) * Bank.RATE)
		_check(data.size() == frames * 2 and is_equal_approx(stream.get_length(), float(info.seconds)), cue + " duration")
		_check(data == Bank.build(cue).data, cue + " deterministic bytes")
		var peak := 0
		for i in range(0, data.size(), 2):
			peak = maxi(peak, absi(data.decode_s16(i)))
		_check(peak > 0 and peak <= ceili(Bank.PEAK * 32767.0), cue + " bounded non-silent samples")
		if bool(info.loop):
			_check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_begin == 0 and stream.loop_end == frames, cue + " loop bounds")
			_check(absi(data.decode_s16(0) - data.decode_s16(data.size() - 2)) < 7000, cue + " seam discontinuity bound")
		else:
			_check(stream.loop_mode == AudioStreamWAV.LOOP_DISABLED and absi(data.decode_s16(data.size() - 2)) < 10, cue + " non-loop ending")
		if cue == "bus_anomaly":
			var silent := true
			for i in range(int(1.9 * Bank.RATE) * 2, data.size(), 2):
				if data.decode_s16(i) != 0:
					silent = false
			_check(silent, "anomaly ends in literal silence")
	_check(Bank.build("unknown") == null, "unknown resource returns null")
	var mixer := CueScene.instantiate() as Player
	root.add_child(mixer)
	mixer.cue_requested.connect(func(_id: String, caption: String):
		if not caption.is_empty():
			captions += 1)
	mixer.cue_unavailable.connect(func(_id: String): unavailable += 1)
	_check(mixer.transition_to("street_ambience", "opening_theme"), "scene transition starts ambient and music")
	_check(mixer.active_cue("ambient") == "street_ambience" and mixer.active_cue("music") == "opening_theme", "channel assignments")
	var ambient := mixer.get_node("Cue_ambient") as AudioStreamPlayer
	_check(ambient.playing and ambient.stream == mixer.get_stream("street_ambience"), "ambient playback requested, cache reused")
	_check(mixer.play_cue("street_ambience") and ambient.playing, "duplicate loop request remains active")
	mixer.set_master_volume(0.5)
	_check(mixer.set_group_volume("ambient", 0.4) and is_equal_approx(mixer.effective_volume("ambient"), 0.2), "master x category")
	_check(is_equal_approx(ambient.volume_linear, 0.2), "gain applied to live player")
	_check(not mixer.set_group_volume("invalid", 0.5), "unknown group rejected")
	mixer.set_muted(true)
	_check(mixer.effective_volume("ambient") == 0.0 and ambient.volume_linear == 0.0, "mute applied")
	_check(mixer.play_cue("bus_anomaly") and captions >= 3, "muted cue still emits caption")
	mixer.set_muted(false)
	_check(is_equal_approx(mixer.effective_volume("ambient"), 0.2), "unmute preserves levels")
	_check(not mixer.play_cue("missing") and unavailable == 1 and mixer.active_cue("ambient") == "street_ambience", "unknown cue does not interrupt bed")
	_check(mixer.transition_to("office_ambience"), "office transition")
	_check(mixer.active_cue("music").is_empty() and mixer.active_cue("sfx").is_empty() and mixer.active_cue("ambient") == "office_ambience", "previous channels stopped")
	_check(not mixer.transition_to("ui_confirm") and not ambient.playing, "wrong channel degrades to silence")
	_check(mixer.play_cue("ui_confirm"), "confirmation requested")
	var sfx := mixer.get_node("Cue_sfx") as AudioStreamPlayer
	# Headless dummy mixer may not advance at wall time: test explicit cleanup.
	mixer.stop_group("sfx")
	_check(not sfx.playing and sfx.stream == null and mixer.active_cue("sfx").is_empty(), "explicit stop clears stream")
	_check(mixer.transition_to(), "intentional silence")
	_check(mixer.play_cue("street_ambience"), "restart bed")
	root.remove_child(mixer)
	_check(not ambient.playing and ambient.stream == null and mixer.active_cue("ambient").is_empty(), "scene exit stops and detaches stream")
	root.add_child(mixer)
	_check(mixer.play_cue("office_ambience"), "re-entry can play")
	mixer.stop_all()
	_check(not ambient.playing and ambient.stream == null and mixer.active_cue("ambient").is_empty(), "re-entry cleanup clears playback")
	# AudioServer may retire stopped playback on a later mixer tick. Give the
	# engine time to process those releases before destroying the scene.
	await create_timer(0.15).timeout
	mixer.free()
	var missing := MissingPlayer.new()
	root.add_child(missing)
	missing.cue_requested.connect(func(_id: String, caption: String):
		if not caption.is_empty():
			captions += 1)
	var before := captions
	_check(not missing.play_cue("bus_anomaly") and captions == before + 1, "known missing audio still supplies caption")
	missing.free()
	await create_timer(0.15).timeout
	await process_frame
	print("Audio technical checks: %d failures (not a listening test)" % failures)
	quit(0 if failures == 0 else 1)
