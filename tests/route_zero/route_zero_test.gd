extends SceneTree
const State = preload("res://core/game_state.gd")
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
const Store = preload("res://core/save_store.gd")
const Scene = preload("res://scenes/route_zero/route_zero.tscn")
const PATH := "user://route_zero_test_profile.json"
var failures := 0
var destination := ""
var nav_error := OK

class FaultService extends RefCounted:
	var real: RefCounted
	var fail_defer := false
	var fail_complete := false
	var completes := 0
	func get_status() -> Dictionary:
		return real.get_status()
	func complete_step(step: String, evidence: Dictionary) -> Dictionary:
		completes += 1
		if fail_complete:
			return {"ok":false,"error":"save_failed"}
		return real.complete_step(step,evidence)
	func defer() -> Dictionary:
		if fail_defer:
			return {"ok":false,"error":"save_failed"}
		return real.defer()

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _navigate(path: String) -> int:
	destination=path
	return nav_error

func _new_scene(service: RefCounted) -> Control:
	var scene: Control=Scene.instantiate()
	scene.service=service
	scene.navigation=_navigate
	destination=""
	nav_error=OK
	root.add_child(scene)
	scene.audio.set_muted(true)
	scene.art.reduced_motion=true
	_check(scene.node_id=="rz.street" and scene.observed.is_empty(),"scene starts with zero evidence")
	_check(scene.audio.active_cue("ambient")=="street_ambience" and not scene._caption.text.is_empty(),"ordinary bed and caption")
	scene.acknowledge()
	return scene

func _dispose(scene: Control) -> void:
	scene.audio.stop_all()
	await create_timer(0.12).timeout
	scene.free()
	await create_timer(0.15).timeout

func _threshold(scene: Control) -> void:
	await create_timer(0.08).timeout
	_check(scene.choose("rz.c.wait"),"wait for bus")
	await create_timer(0.08).timeout
	scene.acknowledge()
	_check(scene.node_id=="rz.threshold" and scene.observed.is_empty() == (not scene.observed.has("timetable")),"threshold does not grant evidence")
	_check(scene.audio.active_cue("ambient")=="" and scene.audio.active_cue("sfx")=="bus_anomaly","threshold cuts normal bed")
	scene.acknowledge()

func _contact(scene: Control, choice: String) -> void:
	await create_timer(0.08).timeout
	_check(scene.choose("rz.c.back"),"voluntary step back")
	scene.acknowledge()
	var detail_count:=0
	for c in scene.available_choices():
		if c.has("requires_observation"):
			detail_count+=1
	_check(detail_count==scene.observed.size(),"only acknowledged detail choices")
	scene.choose("rz.c.say_unsure")
	scene.acknowledge()
	_check(scene.node_id=="rz.depart" and scene.audio.active_cue("ambient")=="street_ambience","departure restores bed")
	scene.acknowledge()
	scene.acknowledge()
	scene.acknowledge()
	await create_timer(0.08).timeout
	_check(scene.choose(choice),"contact choice")
	scene.acknowledge()

func _inspect(scene: Control, key: String) -> void:
	var prior: Dictionary=scene.observed.duplicate()
	_check(scene.choose("rz.c."+key),"inspect "+key)
	_check(scene.observed==prior,"no evidence before acknowledgement")
	_check(scene.acknowledge() and scene.observed.get(key,false),"acknowledge "+key)

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-memory"):
		quit(1)
		return
	for mask in range(16):
		var state:=State.new()
		var service:=Onboarding.new(state)
		_check(service.save_identity("Test alias","unspecified",Onboarding.APPEARANCE_IDS[mask%3]).ok,"identity")
		var scene:=_new_scene(service)
		var controller=scene.exploration
		_check(controller.try_step(Vector2i.RIGHT),"shared movement")
		_check(not controller.try_step(Vector2i(1,1)),"no diagonal")
		_check(controller.enter_room("street",Vector2i(1,1)) and not controller.try_step(Vector2i.UP),"wall collision")
		_check(controller.enter_room("street",Vector2i(12,3)) and controller.interact_nearby(),"nearby passenger interaction")
		_check(scene.node_id=="rz.passenger","passenger dialogue")
		scene.acknowledge()
		scene.choose("rz.c.yes")
		scene.acknowledge()
		var expected: Dictionary={}
		if mask&8:
			_inspect(scene,"timetable")
			expected.timetable=true
		await _threshold(scene)
		for index in range(3):
			if mask&(1<<index):
				var key: String=["reflection","ticket","seat"][index]
				_inspect(scene,key)
				_inspect(scene,key)
				expected[key]=true
		_check(scene.observed==expected,"exact local evidence mask "+str(mask))
		_check(service.get_status().observations.is_empty(),"no persistent evidence before completion")
		var choice: String=["rz.c.contact_now","rz.c.contact_later","rz.c.contact_decline"][mask%3]
		await _contact(scene,choice)
		var status:=service.get_status()
		_check(status.phase=="intake" and status.observations==expected and status.deferred==(mask%3!=0),"exact saved evidence and defer")
		_check(destination==(Onboarding.OFFICE_PATH if mask%3==0 else Onboarding.TERMINAL_PATH),"handoff path")
		_check(state.employee.money==0 and state.inventory.is_empty() and state.discoveries.is_empty(),"no rewards")
		await _dispose(scene)
		state.free()
	await _failures_and_disk()
	await create_timer(0.2).timeout
	print("Route Zero scene tests: 16 observation subsets; %d failures" % failures)
	quit(0 if failures==0 else 1)

func _failures_and_disk() -> void:
	_check(Store.clear(PATH)==OK,"clear fixture")
	var state:=State.new()
	state._save_path=PATH
	_check(state.reset_local_profile()==OK,"disk profile")
	var real:=Onboarding.new(state)
	_check(real.save_identity("Disk alias").ok,"disk identity")
	var fault:=FaultService.new()
	fault.real=real
	var scene:=_new_scene(fault)
	_inspect(scene,"timetable")
	fault.fail_defer=true
	var before:=state.get_transaction_snapshot()
	scene.withdraw()
	_check(state.get_transaction_snapshot()==before and destination=="" and scene.observed.has("timetable"),"failed early withdrawal stays")
	fault.fail_defer=false
	scene.withdraw()
	_check(real.get_status().phase=="route_zero" and real.get_status().deferred and real.get_status().observations.is_empty() and scene.observed.is_empty(),"early defer discards evidence")
	_check(destination==Onboarding.TERMINAL_PATH,"early return")
	await _dispose(scene)
	_check(real.resume().ok,"resume route")
	scene=_new_scene(fault)
	await _threshold(scene)
	_inspect(scene,"reflection")
	# Actual staging-write failure for encounter completion.
	var tmp:=ProjectSettings.globalize_path(PATH+".tmp")
	_check(DirAccess.make_dir_absolute(tmp)==OK,"inject save failure")
	before=state.get_transaction_snapshot()
	await _contact(scene,"rz.c.contact_later")
	_check(state.get_transaction_snapshot()==before and not scene.checkpoint_saved and scene.observed.has("reflection") and destination=="","checkpoint failure rollback")
	_check(DirAccess.remove_absolute(tmp)==OK,"remove fault")
	fault.fail_defer=true
	scene._finish("later")
	_check(scene.checkpoint_saved and real.get_status().phase=="intake" and not real.get_status().deferred and scene._mode=="partial","partial save explicitly recoverable")
	var calls:=fault.completes
	scene._defer_saved()
	_check(fault.completes==calls and real.get_status().phase=="intake","defer retry never repeats completion")
	nav_error=ERR_FILE_NOT_FOUND
	scene._navigate(Onboarding.OFFICE_PATH)
	_check(scene._mode=="navigation" and destination==Onboarding.OFFICE_PATH and not scene._error.text.is_empty(),"missing destination recoverable")
	fault.fail_defer=false
	nav_error=OK
	scene._defer_saved()
	_check(fault.completes==calls and real.get_status().deferred and destination==Onboarding.TERMINAL_PATH,"retry defer returns terminal")
	await _dispose(scene)
	fault.real=null
	state.free()
	var reload:=State.new()
	reload._save_path=PATH
	_check(reload.load_game(),"reload actual disk")
	var restarted:=Onboarding.new(reload)
	_check(restarted.get_status().phase=="intake" and restarted.get_status().deferred and restarted.get_status().observations=={"reflection":true},"persisted exact checkpoint")
	_check(restarted.resume().ok and restarted.next_scene_path()==Onboarding.OFFICE_PATH,"resume office")
	reload.free()
	_check(Store.clear(PATH)==OK,"cleanup")
