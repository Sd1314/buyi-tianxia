extends SceneTree
## godot --headless --path . -s audio/source/flow_audit.gd -- --audio-test
## Isolate the cue on a real audio bus, then check music routing separately.
const Director = preload("res://audio/director.gd")
const Interlude = preload("res://ui/flow_interlude.gd")
var d := Director.new()
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func _count(key: String) -> int:
	var n := 0
	for p in d._fx:
		if p.playing and p.stream in d.bank[key]: n += 1
	return n

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--audio-test"):
		printerr("Pass -- --audio-test")
		d.free()
		quit(2)
		return
	Engine.max_fps=60
	root.add_child(d)
	d.settings(false,false)
	d.cue("stage_link")
	_check(d._played.is_empty() and d._link_after==0.,"mute consumes no cues")
	d.settings(false,true)
	var capture := AudioEffectCapture.new()
	capture.buffer_length=3.
	AudioServer.add_bus_effect(AudioServer.get_bus_index(d._mixer),capture)
	d.cue("stage_link")
	_check(_count("rally")==1 and _count("step_wood")==1,"seal and pickup")
	_check(_count("victory")==0 and d._duck==0.,"no fanfare or music dip")
	_check(float(d.bank.rally[0].get_length()) < Interlude.DURATION*.4,"short pickup")
	# Repeat after the component gates expire. There must be no extra note.
	var played := d._played.duplicate()
	await create_timer(.38).timeout
	d.cue("stage_link")
	_check(played==d._played,"no double tap")
	await create_timer(Interlude.DURATION-.38).timeout
	var samples := capture.get_buffer(capture.get_frames_available())
	var peak := 0.
	var tail := 0.
	for i in range(samples.size()):
		var amp := maxf(absf(samples[i].x),absf(samples[i].y))
		peak=maxf(amp,peak)
		if i>samples.size()*.6: tail=maxf(tail,amp)
	_check(samples.size()>AudioServer.get_mix_rate()*.9 and capture.get_discarded_frames()==0,"capture")
	_check(peak>.02 and peak<.92 and tail<.0001,"mixed pickup, silent before next line")
	_check(_count("rally")==0 and _count("step_wood")==0,"no lingering voices")
	d.cue("voice",{"id":"石大牛"})
	_check(_count("voice_石大牛")==1,"opening voice available")
	d.settings(true,true)
	d.context(2,"c2m4")
	d.theme("town")
	await create_timer(.86).timeout
	var origin := d._bgm[d._focus].get_stream_playback()
	d.context(2,"c2m5")
	d.theme("town")
	_check(d.current=="town" and d._bgm[d._focus].get_stream_playback()==origin,"same playhead")
	d.travel({"pose":"idle"},"town","钱满仓",.016)
	_check(d.current=="boss","boss theme intact")
	d.cue("win")
	_check(d.current=="town" and _count("win")==1,"boss ends on field music")
	d.cue("stage_link")
	_check(_count("win")==1 and _count("rally")==0 and _count("step_wood")==1,"skip avoids two melodies")
	await create_timer(.86).timeout
	d.context(3,"c3m1")
	d.theme("field")
	_check(d.current=="field" and d._bgm[0].playing and d._bgm[1].playing,"new region fades")
	await create_timer(.86).timeout
	_check(not d._bgm[1-d._focus].playing,"old region fades out")
	d.cue("victory")
	_check(_count("victory")==1 and d._duck>0.,"manual results keep fanfare")
	d.settings(false,false)
	d.queue_free()
	await create_timer(.25).timeout
	print("FLOW_AUDIO checks=",checks," mixed=",samples.size()," peak=",peak," tail=",tail," failures=",failures)
	quit(1 if failures else 0)
