extends SceneTree
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . -s audio/source/liu_audit.gd -- --audio-test
## Verify the same-theme branches using Main's actual music cache. Never save.
const Main = preload("res://main.tscn")
const Ford = preload("res://world/chapter_one_events.gd")
var checks := 0
var errors := 0
var n
var d
var cap := AudioEffectCapture.new()

func _initialize() -> void:
	call_deferred("_run")

func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		errors += 1
		printerr("FAIL: ",label)

func _switch(id: String, key: String) -> void:
	n.stage = n.db.levels[id].duplicate(true)
	n.selected = id
	n.set_music(n.stage.theme)
	check(d.current==key and d._bgm[d._focus].stream==d.tracks[key], id+" selected "+key)
	var playback = d._bgm[d._focus].get_stream_playback()
	n.set_music(n.stage.theme)
	check(playback==d._bgm[d._focus].get_stream_playback(), id+" opening continues into fight")

func _wet(edge: float, key: String) -> void:
	# Reproduce Main's crossing using a real stage and battle step. Only
	# advance the fixture's initial position and clock, not the sound gate.
	n.battle.player.x = Ford.BANKS[0]+20.
	n.battle.right_bound = n.stage.width-10
	n.battle.clock = edge-.009
	d._played.clear()
	n._fight(.027)
	check(d._played.has(key),key+" gameplay emitted")
	var tones := 0
	n.sfx(key)
	for p in d._fx:
		if p.playing and p.stream in d.bank[key]: tones += 1
	check(tones==1,key+" only once")
	await create_timer(.20).timeout
	var frames := cap.get_buffer(cap.get_frames_available())
	var peak := 0.
	for sample in frames:
		peak = maxf(peak,maxf(absf(sample.x),absf(sample.y)))
	check(frames.size()>1600 and peak>.018 and peak<.92,key+" post-bus samples")
	print(key,": peak=",peak," frames=",frames.size())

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
	n.defaults.merge({"music":true,"sound":true},true)
	n.state.settings = n.defaults.duplicate(true)
	d = n.fx_audio
	_switch("p2","forest")
	_switch("p2ridge","p2ridge")
	_switch("p2","forest")
	_switch("p2ford","p2ford")
	_switch("p2store","p2store")
	_switch("p3","fort")
	d.travel({"pose":"idle"},"fort","破旗",.016)
	check(d.current=="boss","chapter boss music")
	d.cue("win")
	check(d.current=="fort","chapter after boss")
	_switch("p2ford","p2ford")
	n.enter_fight()
	n.state.settings.music = false
	n.set_music(n.stage.theme)
	check(d.current.is_empty(),"settings muted music")
	cap.buffer_length = 2.
	AudioServer.add_bus_effect(AudioServer.get_bus_index(d._mixer),cap)
	await create_timer(.84).timeout
	cap.clear_buffer()
	await _wet(Ford.WARNING,"ford_warn")
	await create_timer(.32).timeout
	cap.clear_buffer()
	await _wet(Ford.SURGE,"ford_surge")
	n.state.settings.merge({"music":true,"sound":false},true)
	n.set_music(n.stage.theme)
	check(d.current=="p2ford","settings restore route")
	for p in d._fx: check(not p.playing,"sound muted")
	d.settings(false,false)
	n.queue_free()
	await create_timer(.30).timeout
	print("LIU_AUDIO checks=",checks," errors=",errors)
	quit(0 if errors==0 else 1)
