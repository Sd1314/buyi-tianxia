extends SceneTree
## Test in a temporary XDG_DATA_HOME. Real Battle, keyboard input and Main
## dispatch, synthetic room placements to isolate one sound at a time.
const Main = preload("res://main.tscn")
var n
var d
var cap := AudioEffectCapture.new()
var errors := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)

func _key(down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_E
	ev.pressed = down
	n._input(ev)

func _probe(id: String) -> void:
	var kind := "barrage" if id=="warning" else ("supplies" if id=="noop" else id)
	var b = n.battle
	var p: Dictionary = b.player
	var point := {"x":p.x,"y":p.y,"kind":kind,"label":"机关","gate":0,"radius":500.}
	b.craft.begin({"stagecraft":[point]})
	b.craft.enter(0,[])
	if id=="warning": b.craft.timers.device_0=.01
	if id=="supplies": p.hp = p.max_hp - 4
	if id=="noop": p.hp = p.max_hp
	var key := "error" if id=="noop" else "craft_"+id
	d._played.clear()
	cap.clear_buffer()
	if id not in ["warning","ice"]: _key(true)
	n._fight(.027)
	_key(false)
	check(b.events.any(func(ev): return ev.type=="terrain" and ev.id=="craft_"+id),id+" battle event")
	check(d._played.has(key),key+" reached director")
	if id=="noop": check(not d._played.has("craft_supplies") and b.craft.used.is_empty(),"not consumed")
	var playing := 0
	for player in d._fx:
		if player.playing and player.stream in d.bank[key]: playing += 1
	check(playing==1,key+" routed once")
	n._fight(.027)
	check(not b.events.any(func(ev): return ev.type=="terrain"),key+" no repeat")
	await create_timer(.23).timeout
	var frames := cap.get_buffer(cap.get_frames_available())
	var peak := 0.
	for sample in frames: peak = maxf(peak,maxf(absf(sample.x),absf(sample.y)))
	check(frames.size()>1600 and peak>.009 and peak<.92,key+" non-silent post-limiter")
	print(key," peak=",peak)
	await create_timer(.53).timeout

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--audio-test"):
		quit(2)
		return
	Engine.max_fps = 60
	n = Main.instantiate()
	root.add_child(n)
	n.set_process(false)
	n.practice_active = true
	n.state = n.Profile.fresh("音律",1)
	n.state.settings = n.defaults.duplicate(true)
	n.state.settings.merge({"music":false,"sound":true},true)
	d = n.fx_audio
	n.selected = "c2m1"
	n.stage = n.db.levels[n.selected].duplicate(true)
	n.stage.triggers[0] = 0
	n.enter_fight()
	n.set_music(n.stage.theme)
	check(n.battle.active,"encounter active")
	cap.buffer_length = 2.
	AudioServer.add_bus_effect(AudioServer.get_bus_index(d._mixer),cap)
	await create_timer(.84).timeout
	for kind in ["warning","barrage","winch","beacon","ice","ward","noop","supplies"]:
		await _probe(kind)
	d.settings(false,false)
	for player in d._fx: check(not player.playing,"silence")
	n.queue_free()
	await create_timer(.24).timeout
	print("CRAFT_AUDIO checks=",checks," errors=",errors)
	quit(int(errors>0))
