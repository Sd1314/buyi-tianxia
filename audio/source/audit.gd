extends SceneTree

## Native audio tests, including actual Ogg decoder loop and post-bus capture.
## godot --headless --path . -s audio/source/audit.gd -- --audio-test
var bad := 0
var d: Node
var events := 0
var freq := 0.
var heard := {}
var sampled := 0

func _initialize() -> void:
	call_deferred("_run")

func chk(value: bool, label: String) -> void:
	if not value:
		printerr("FAIL: ",label)
		bad += 1

func probe(id: String, meta: Dictionary = {}) -> void:
	# A simulated tick here is just for the cooldown gates. Verify *actual*
	# playback separately via stream playback objects + final bus capture.
	d._now += 2.
	d.cue(id,meta)
	for p: AudioStreamPlayer in d._fx:
		if p.playing:
			p.stop()
	for k: String in d._recent:
		heard[k] = true
	events += 1

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--audio-test"):
		print("需要显式音频测试开关：-- --audio-test")
		quit(2)
		return
	freq = AudioServer.get_mix_rate()
	var before := AudioServer.bus_count
	d = preload("res://audio/director.gd").new()
	root.add_child(d)
	chk(d.tracks.size()==26,"tracks")
	chk(d.bank.size()==139,"sound events")
	chk(d._fx.size()==12 and d._bgm.size()==2,"fixed pool")
	var idx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://audio/score.json"))
	for k: String in d.tracks:
		var ogg: AudioStreamOggVorbis = d.tracks[k]
		chk(ogg.loop and is_zero_approx(ogg.loop_offset),k+" loop mode")
		chk(absf(ogg.get_length()-float(idx[k].samples)/44100.)<.003,k+" duration")
		var pb := ogg.instantiate_playback()
		pb.start(ogg.get_length()-.08)
		var signals := pb.mix_audio(1.,int(.18*freq))
		chk(pb.get_loop_count()==1,k+" loop count")
		chk(signals.size() >= int(.17*freq),k+" loop samples")
		chk(pb.get_playback_position()>.07 and pb.get_playback_position()<.14,k+" wrap to beginning")
		var early := 0.
		var late := 0.
		for i in range(0,signals.size(),8):
			if i < signals.size()/3.: early += signals[i].length_squared()
			if i > signals.size()*.65: late += signals[i].length_squared()
		# 休止符尾声保留极轻的风和余响；0.0001 约为 -68 dBFS，仍会拒绝空白帧。
		chk(early>.0001 and late>.01,k+" nonzero signal on both sides")
		pb.stop()
	var count := 0
	for k: String in d.bank:
		for clip: AudioStreamWAV in d.bank[k]:
			chk(clip.mix_rate==24000 and not clip.stereo and clip.format==AudioStreamWAV.FORMAT_16_BITS,k+" format")
			chk(clip.get_length()>.06 and clip.get_length()<2.,k+" clip length")
			var pb := clip.instantiate_playback()
			pb.start()
			var signals := pb.mix_audio(1.,int(clip.get_length()*freq))
			var energy := 0.
			for i in range(0,signals.size(),7): energy += signals[i].length_squared()
			chk(energy>.005,k+" clip energy")
			pb.stop()
			count += 1
	chk(count==201,"clip count")
	# Title audio remains pending prior to a Web user gesture.
	d._opened = false
	d.theme("title")
	chk(d.current.is_empty(),"pending title")
	var input := InputEventScreenTouch.new()
	input.pressed = true
	d._input(input)
	chk(d.current=="title","gesture unlock")
	d.settings(false,false)
	d.cue("page")
	chk(d.current.is_empty() and d._recent.is_empty(),"settings mute")
	d.settings(true,true)
	chk(d.current=="title","settings unmute")
	d.theme("town")
	d.context(2,"c2m1")
	chk(d.current=="town","town")
	d.context(3,"c3m3")
	chk(d.current=="jun","regional variation")
	d.theme("snow")
	d.travel({"pose":"idle"},"snow","吕骁",.016)
	chk(d.current=="duel","duel")
	d.travel({"pose":"idle"},"snow","",.016)
	chk(d.current=="snow","return to snow")
	d.travel({"pose":"idle"},"snow","项猛",.016)
	chk(d.current=="boss","generic boss")
	d.cue("win")
	chk(d.current=="snow","victory return")
	d.theme("final")
	d.travel({"pose":"idle"},"capital","梁崇",.016)
	chk(d.current=="final","final phase one")
	d.cue("phase",{"id":"final"})
	chk(d.current=="final2","final phase two")
	d.theme("final2")
	d.travel({"pose":"idle"},"capital","梁崇",.016)
	chk(d.current=="final2","final phase sticky")
	for k: String in ["ren","ba","retire","fall"]:
		d.theme(k)
		chk(d.current==k,"ending "+k)
	d.settings(false,false)
	d.settings(false,true)
	d._now += 2.
	for area: String in ["village","forest","fort","town","river","snow"]:
		for i in range(18):
			d.travel({"x":i*6,"y":213,"pose":"run"},area,"",.036)
			d._now += .036
		d.travel({"pose":"idle"},area,"",.5)
	for arm: String in ["blade","spear","heavy","bow"]:
		for i in range(1,5):
			probe("swing",{"id":arm,"action":"attack","amount":i})
			chk(d._recent.get("swing_"+arm,-1)==i-1,"combo variant "+arm+str(i))
		probe("swing",{"id":arm,"action":"heavy"})
		probe("slash",{"id":arm,"action":"heavy"})
		probe("skill",{"id":arm,"action":"skill_a"})
		probe("skill",{"id":arm,"action":"skill_b"})
		probe("skill",{"id":arm,"action":"skill_a","form":arm})
		probe("form_impact",{"id":arm,"form":arm})
	for choice in [0,1]:
		probe("jump",{"target":choice})
		chk(d._recent.get("jump",-1)==choice,"jump contour "+str(choice))
		probe("swing",{"action":"air_attack","id":"blade","air_combo":choice+1})
		probe("slam",{"target":choice})
	probe("brace",{"wake":false})
	probe("brace",{"wake":true})
	probe("wind",{"red":true,"riposte":true})
	probe("enemy",{"action":"cut","riposte":true})
	probe("interrupt")
	probe("ford_warn")
	probe("ford_surge")
	for device in ["warning","barrage","winch","supplies","beacon","ice","ward","noop"]:
		probe("terrain",{"id":"craft_"+device})
	probe("launch")
	probe("land")
	probe("arcade_burst")
	probe("burst",{"id":"arcade"})
	for k: String in ["guard","page","select","victory","defeat","win","lose","loot","error","wave","clear","exit","swap","parry","perfect","execute","break","dodge","kill","down","phase","heal","mend","rally","flee","ally"]:
		probe(k)
	for flag: bool in [true,false]:
		probe("hit",{"heavy":flag})
		probe("block",{"heavy":flag})
		probe("wind",{"red":flag})
		probe("hurt",{"target":"hero" if flag else "mother"})
		probe("shot",{"kind":"arrow","friendly":flag})
	probe("shot",{"kind":"frost"})
	probe("enemy",{"id":"wolf","action":"pounce"})
	for a: String in ["ride","slam","hook","cut"]:
		probe("enemy",{"id":"bandit","action":a})
	for k: String in ["fire","seal","coin","quake","wall","storm","shadow","rain","smash","pierce","turret","bond"]:
		probe("burst",{"id":k})
	for who: String in ["石大牛","柳青禾","顾怀安","苏宛","秦铁","马六","阿蛮","周重山","沈青","裴元","墨羽","鹿鸣"]:
		probe("voice",{"id":who})
		probe("assist",{"id":who})
	probe("combo",{"id":"柳青禾"})
	for k: String in ["market","bird","embers","bells","wind","brook"]:
		var found := false
		for a: Array in d.SCENES.values():
			if k in a: found = true
		chk(found,"ambience assigned "+k)
		heard[k] = true
	for k: String in d.bank: chk(heard.has(k),"unmapped "+k)
	# Saturate all voices. Counter cues may replace low-priority sounds but
	# never a boss tell, hero damage or hostile ground effect. The red alert
	# has an independent retrigger gate even on the same frame.
	d.settings(false,false)
	d.settings(false,true)
	d.travel({"pose":"idle"},"fort","项猛",.016)
	d._now += 2.
	d.cue("wind",{"red":true,"riposte":true})
	d.cue("wind",{"red":true})
	d.cue("wind",{"red":false})
	d.cue("hurt",{"target":"hero"})
	d.cue("burst",{"id":"quake","friendly":false})
	for k: String in ["select","page","guard","kill","wave","swap","ally"]:
		d.cue(k)
	d.cue("brace")
	d.cue("interrupt")
	d.cue("enemy",{"action":"cut","riposte":true})
	var active := []
	for player: AudioStreamPlayer in d._fx:
		if player.playing: active.append(player.stream)
	chk(active.size()==12,"all voices occupied")
	for k: String in ["hurt","burst_quake","warn_red","warn_amber","counter_wind","interrupt"]:
		chk(active.has(d.bank[k][d._recent[k]]),"overlapping cues lost "+k)
	d.travel({"pose":"idle"},"fort","",.016)
	d.settings(false,false)
	d.settings(true,true)
	d.theme("campnight")
	await create_timer(.84).timeout
	var cap := AudioEffectCapture.new()
	cap.buffer_length = 3.
	var bus := AudioServer.get_bus_index(d._mixer)
	AudioServer.add_bus_effect(bus,cap)
	d.cue("skill",{"id":"heavy","action":"skill_b"})
	d.cue("break")
	d.cue("parry")
	d.cue("hit",{"heavy":true})
	d.cue("combo",{"id":"石大牛"})
	d.cue("rally")
	await create_timer(.135).timeout
	d.theme("home")
	await create_timer(.26).timeout
	chk(d._bgm[0].playing and d._bgm[1].playing,"both sides fading")
	await create_timer(.68).timeout
	chk(d._bgm[d._focus].playing and not d._bgm[1-d._focus].playing,"old track stopped")
	var samples := cap.get_buffer(cap.get_frames_available())
	var pk := 0.
	for x in samples: pk=maxf(pk,maxf(absf(x.x),absf(x.y)))
	sampled = samples.size()
	chk(pk>.05 and pk<1.0,"post-limiter signal peak "+str(pk))
	chk(sampled>freq*.50,"post-limiter capture length")
	print("tracks=",d.tracks.size()," events=",d.bank.size()," clips=",count," routes=",events," mixed=",sampled," post_bus_peak=",pk)
	d.settings(false,false)
	d.queue_free()
	await create_timer(.30).timeout
	chk(AudioServer.bus_count==before,"bus cleanup")
	print("AUDIO_TEST failures=",bad)
	quit(1 if bad else 0)
