extends Node

## 《布衣天下》声场。所有音频均由 source/ 离线合成，运行时不连接外部服务。
## 只有 _ready() 构建播放器、解包音片；战斗帧只选路、设置音量和触发。
## 使用独立总线，以免在游戏里全局重写 Master 或影响其他场景音频。
const DIRECTORY := "res://audio/"
const VOICES := 12
const FADE := 0.78
const DUCK_TIME := 0.26
const ROUTE_REGIONS := {"p2ridge":"forest","p2ford":"river","p2store":"fort"}
const TERRAIN := {
	"village":"earth", "forest":"leaves", "fort":"wood", "town":"paving",
	"docks":"wood", "river":"water", "shrine":"earth", "snow":"snow",
	"field":"leaves", "capital":"paving", "camp":"earth", "home":"earth", "campnight":"earth"
}
const SCENES := {
	"title":["wind","bird"], "village":["embers","wind"], "forest":["bird","wind"],
	"fort":["wind","embers"], "town":["market","bird"], "jun":["market","bells"],
	"docks":["brook","market"], "river":["brook","bird"], "shrine":["bells","wind"],
	"snow":["wind"], "field":["wind","bird"], "capital":["wind","bells"],
	"camp":["bird","embers"], "campnight":["embers","bells"],
	"home":["bird","brook"], "retire":["brook","bird"],
	"p2ridge":["bird","wind"], "p2ford":["brook","wind"], "p2store":["embers"]
}
const SCHOOLS := ["blade","spear","heavy","bow"]
# Original generic impacts remain for companions and environmental damage.
# New pre-mixed takes are grouped by school in foley.py, after these four.
const GENERIC_TAKES := 4
const ENDS := ["ren","ba","retire","fall"]
var tracks: Dictionary = {}
var bank: Dictionary = {}
var music_on := true
var sound_on := true
var current := ""
var requested := ""
var _chapter := 0
var _stage := ""
var _boss := ""
var _last_area := "village"
var _final_late := false
var _opened := false
var _silent_test := false
var _mixer := ""
var _bgm: Array[AudioStreamPlayer] = []
var _fx: Array[AudioStreamPlayer] = []
var _loads: Array[float] = []
var _weights: Array[int] = []
var _ends: Array[float] = []
var _played: Dictionary = {}
var _recent: Dictionary = {}
var _gates: Dictionary = {}
var _contact_swing := -1
var _contact_until := -1.
var _now := 0.
var _duck := 0.
var _foot := 0.
var _ambience := 4.2
var _link_after := 0.
var _focus := 1
var _rng := RandomNumberGenerator.new()
var _music_db := -6.0
var _fx_db := -7.5
var _voice_db := -9.0
var _voice_on := true
var _distance := 0.
var _last_pos := Vector2.ZERO
var _moving := false

func _ready() -> void:
	_rng.randomize()
	# Dummy automation exits synchronously, before asynchronous audio commands
	# are drained. Explicit audio tests opt in, then wait for the final mix.
	_silent_test = DisplayServer.get_name() == "headless" and not OS.get_cmdline_user_args().has("--audio-test")
	_opened = not OS.has_feature("web") and not _silent_test
	_make_bus()
	for i in range(2):
		_bgm.append(_player("乐段%d" % i))
		_loads.append(0.)
	for i in range(VOICES):
		_fx.append(_player("音片%d" % i))
		_weights.append(-1)
		_ends.append(0.)
	_load_library()
	# On the web the shell's boot button can precede engine initialization.
	# Keep a pending title until a touch, click, gamepad button or key is seen.
	set_process_input(not _opened and not _silent_test)
	if requested != "": _route()

func _make_bus() -> void:
	_mixer = "Buyi_%d" % get_instance_id()
	var i := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(i,_mixer)
	AudioServer.set_bus_send(i,"Master")
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.85
	limiter.release = .075
	AudioServer.add_bus_effect(i,limiter)

func _exit_tree() -> void:
	for p in _fx: p.stop()
	for p in _bgm: p.stop()
	if _mixer != "":
		var i := AudioServer.get_bus_index(_mixer)
		if i > 0: AudioServer.remove_bus(i)

func _player(alias: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = alias
	p.bus = _mixer
	# Don't decode the entire score to uncompressed WebAudio samples on iOS.
	p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(p)
	return p

func _load_library() -> void:
	var index: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIRECTORY+"score.json"))
	if index is Dictionary:
		for track: String in index:
			var path := DIRECTORY+str(index[track].source)
			if ResourceLoader.exists(path):
				var ogg := load(path) as AudioStreamOggVorbis
				if ogg != null:
					ogg.loop = true
					ogg.loop_offset = 0.
					tracks[track] = ogg
	if not ResourceLoader.exists(DIRECTORY+"foley.wav"):
		push_warning("请先导入 audio/foley.wav 与乐曲。")
		return
	var src := load(DIRECTORY+"foley.wav") as AudioStreamWAV
	var cuts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIRECTORY+"foley.json"))
	if src != null and src.format != AudioStreamWAV.FORMAT_16_BITS:
		# A fresh import without .import files defaults to QOA in Godot 4.7.
		# In source projects read the lossless original if that happened.
		if FileAccess.file_exists(DIRECTORY+"foley.wav"):
			src = AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(DIRECTORY+"foley.wav"))
	if src == null or src.format != AudioStreamWAV.FORMAT_16_BITS or src.stereo or src.mix_rate != int(cuts.sample_rate):
		push_warning("音效库需要原频率单声道 PCM16；请保留 foley.wav.import 的 compress/mode=0。")
		return
	var pcm := src.data
	if pcm.size() != int(cuts.frames)*2:
		push_warning("音效索引与音片长度不符。")
		return
	for id: String in cuts.bank:
		var voices: Array[AudioStreamWAV] = []
		for window: Array in cuts.bank[id]:
			var clip := AudioStreamWAV.new()
			clip.format = AudioStreamWAV.FORMAT_16_BITS
			clip.mix_rate = src.mix_rate
			clip.stereo = false
			clip.loop_mode = AudioStreamWAV.LOOP_DISABLED
			clip.data = pcm.slice(int(window[0])*2,int(window[1])*2)
			voices.append(clip)
		bank[id] = voices

func _input(event: InputEvent) -> void:
	if _opened or _silent_test: return
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton) and event.is_pressed():
		_opened = true
		set_process_input(false)
		_route()

## Main already persists the two on/off switches. mix_levels keeps an independent
## attenuation for character grunts if a finer settings screen is used later.
func settings(music: bool,sound: bool) -> void:
	music_on = music
	sound_on = sound
	if not sound_on:
		for p in _fx: p.stop()
		_duck = 0.
		_contact_swing = -1
		_gates.clear()
	if not music_on:
		for i in range(_bgm.size()):
			_bgm[i].stop()
			_loads[i] = 0.
		current = ""
	elif _opened and current == "": _route()

func mix_levels(music: float, effects: float, voices: float) -> void:
	_music_db = -6.0 + linear_to_db(clampf(music,.0001,1.))
	_fx_db = -7.5 + linear_to_db(clampf(effects,.0001,1.))
	_voice_db = -9.0 + linear_to_db(clampf(voices,.0001,1.))
	_voice_on = voices > .0001

func context(chapter: int,level_id: String) -> void:
	_chapter = chapter
	if _stage != level_id:
		_stage = level_id
		_contact_swing = -1
		_boss = ""
		_final_late = false
		_moving = false
		# Main sends context without another theme() for consecutive levels
		# in the same region. Leave the old route even on fort -> fort.
		if requested == "town" or requested == ROUTE_REGIONS.get(_stage,"-") or current in ROUTE_REGIONS:
			_route()

func theme(region: String) -> void:
	if requested != region:
		_moving = false
		_ambience = _rng.randf_range(3.4,7.2)
		if region not in ["final","final2"]:
			_boss = ""
			_final_late = false
	requested = region
	if region == "final2": _final_late = true
	elif region == "final": _final_late = false
	_route()

func _field_key() -> String:
	if ROUTE_REGIONS.get(_stage,"-")==requested and tracks.has(_stage): return _stage
	if requested=="town" and _chapter==3: return "jun"
	return requested

func _route() -> void:
	if not music_on or not _opened or _bgm.is_empty() or requested == "": return
	var key := _field_key()
	if key in ["final","final2"]:
		key = "final2" if _final_late else "final"
	elif _boss != "" and key not in ENDS and key not in ["camp","campnight","title"]:
		key = "duel" if _boss == "吕骁" else "boss"
	if key == current and _bgm[_focus].playing: return
	if not tracks.has(key): return
	# On rapid scene changes preserve the louder source rather than abruptly
	# stopping the only audible player. Reuse a fading return track if possible.
	_focus = 0 if _loads[0] <= _loads[1] else 1
	for i in range(2):
		if _bgm[i].playing and _bgm[i].stream == tracks[key]:
			_focus = i
			current = key
			return
	var p := _bgm[_focus]
	p.stop()
	p.stream = tracks[key]
	p.volume_db = -78.
	_loads[_focus] = 0.
	p.play()
	current = key

func _process(delta: float) -> void:
	_now += delta
	_duck = maxf(0.,_duck-delta)
	if music_on and _opened:
		for i in range(_bgm.size()):
			var p := _bgm[i]
			if not p.playing: continue
			_loads[i] = move_toward(_loads[i],1. if i==_focus else 0.,delta/FADE)
			p.volume_db = maxf(-78.,_music_db+linear_to_db(sin(_loads[i]*PI*.5)+.0001)-3.6*minf(1.,_duck/DUCK_TIME))
			if _loads[i] <= .0001 and i != _focus: p.stop()
	if sound_on and _opened:
		_ambience -= delta
		if _ambience <= 0:
			var key := current if current != "" else _field_key()
			if _boss == "" and SCENES.has(key):
				var a: Array = SCENES[key]
				var snd: String = a[_rng.randi_range(0,a.size()-1)]
				_play(snd,-18. if snd not in ["bird","bells"] else -22.,1,1.8)
			_ambience = _rng.randf_range(7.2,14.6)

## Called by the battle loop, not the draw code. Length-based steps match
## actual movement speed, never the game frame rate or a frozen animation.
func travel(actor: Dictionary,area: String,champion: String,delta: float) -> void:
	_last_area = area
	if champion != _boss:
		_boss = champion
		_route()
	var pos := Vector2(float(actor.get("x",0)),float(actor.get("y",0)))
	_foot = maxf(0.,_foot-delta)
	if str(actor.get("pose","idle")) == "run":
		if not _moving:
			_distance = 16.
			_last_pos = pos
		_distance += minf(15.,pos.distance_to(_last_pos))
		if _distance >= 31. and _foot <= 0.:
			_play("step_"+str(TERRAIN.get(area,"earth")),-13.5,1,.105)
			_distance = 0.
			_foot = .115
		_moving = true
	else:
		_moving = false
	_last_pos = pos

func _play(key: String,db := 0.,rank := 4,delay := .062,pick := -1,voice := false,
		rate := 1., lane := "") -> void:
	if not sound_on or not _opened or (voice and not _voice_on) or not bank.has(key): return
	# Reusing a shoe, cloth or metal sample must not lock out the corresponding
	# footstep, dodge or guard. Lanes are fixed labels, never per-entity ids.
	var gate := lane if lane != "" else key
	if _now < float(_gates.get(gate,-1.)): return
	var free := -1
	var best := rank
	var oldest := INF
	for i in range(_fx.size()):
		if not _fx[i].playing:
			free = i
			break
		if _weights[i] < best or (_weights[i] == best and _ends[i] < oldest):
			free = i
			best = _weights[i]
			oldest = _ends[i]
	if free < 0: return
	var list: Array = bank[key]
	var j := pick
	if j < 0:
		j = _rng.randi_range(0,list.size()-1)
		if list.size() > 1 and j == int(_recent.get(key,-1)):
			j = (j+1) % list.size()
	j = clampi(j,0,list.size()-1)
	_recent[key] = j
	_played[key] = _now + delay
	_gates[gate] = _now + delay
	_weights[free] = rank
	var p := _fx[free]
	p.stop()
	p.stream = list[j]
	p.volume_db = (_voice_db if voice else _fx_db)+db
	p.pitch_scale = rate * (1. if rank>=6 or voice else _rng.randf_range(.976,1.024))
	p.play()
	_ends[free] = _now + p.stream.get_length()/p.pitch_scale
	if rank >= 7: _duck = maxf(_duck,DUCK_TIME + (.37 if rank >= 9 else .095))

func _generic_impact(key: String) -> int:
	var j := _rng.randi_range(0,GENERIC_TAKES-1)
	return (j+1)%GENERIC_TAKES if j==int(_recent.get(key,-1)) else j

func _contact(meta: Dictionary, blocked: bool) -> void:
	var impact := str(meta.get("impact",""))
	# Each of these already emitted its own, more important punctuation.
	if meta.get("critical",false) or impact in ["execute","break"]: return
	var force := bool(meta.get("heavy",false)) or impact in ["launch","heavy"]
	var hero := str(meta.get("source","hero")) == "hero"
	if blocked:
		# Closed guard rings by itself; a damaging armour hit still has a core.
		_play("block_hard" if force else "block",-3.5 if hero else -8.,6 if hero else 4,
			.086,-1,false,.94 if force else 1.03,"shield" if hero else "ally_contact")
		return
	if not hero:
		var ambient := "impact_hard" if force else "impact"
		_play(ambient,-7.,4,.082,_generic_impact(ambient),false,1.,"ally_contact")
		return
	var swing := int(meta.get("swing_id",0))
	# One accent per contact beat, not one per target. A later arrow of a
	# double shot can still land audibly, even with the same swing id.
	if swing>0:
		if swing==_contact_swing and _now<_contact_until: return
		_contact_swing = swing
		_contact_until = _now+clampf(float(meta.get("stop_ticks",0))/120.,.042,.063)
	var surface := str(meta.get("surface","body"))
	var beat := int(meta.get("combo",0))
	var school := SCHOOLS.find(str(meta.get("weapon","")))
	var rate := 1.
	var level := -.9
	if impact=="slam":
		# The downward cut is in the air. Keep the deep thud for ground contact.
		force = false
		rate = 1.09
		level = -2.8
	elif impact=="launch":
		# Put the solid contact ahead of the rising whistle in the mix.
		level = -1.25
	elif not force and beat in [1,2,3]:
		level += [-.8,-.45,.25][beat-1]
	var key := "impact_hard" if force else "impact"
	var take: int
	if school<0:
		take = _generic_impact(key)
	elif force:
		take = GENERIC_TAKES + school*2 + (0 if beat==4 and meta.get("action","")=="attack" else 1)
	else:
		# Air contacts use the second and third textures; absent/unknown
		# beat metadata always falls back within this same school's group.
		var light := clampi(beat-1,0,2)
		if meta.get("action","")=="air_attack": light=clampi(int(meta.get("air_combo",1)),1,2)
		take = GENERIC_TAKES + school*3 + light
	if surface=="armor":
		_play("guard",-6.5,5,.062,0,false,1.28,"armor_trim")
		level -= 1.45
	elif surface=="object":
		_play("step_wood",-5.,5,.062,2,false,1.11,"object_trim")
		level -= 2.1
	if meta.get("arcade",false): level -= 3.2
	elif str(meta.get("form","")) in SCHOOLS:
		# The fan can touch several targets a few ticks apart. Keep the
		# repeated body sounds behind the single three-part feather tail.
		level -= 5.0 if meta.form=="bow" else 3.0
	_play(key,level,6,.04,take,false,rate)
	# Leave room for the leading edge, without raising the master/effect
	# gain or stacking players. An existing stronger music duck always wins.
	if school>=0 and float(_played.get(key,-1.))>_now:
		_duck = maxf(_duck,.155 if force else .085)

func _say(who: String,in_battle: bool) -> void:
	var id := ("call_" if in_battle else "voice_")+who
	if not bank.has(id) or not _voice_on or _now < float(_played.get("_talk",-1.)): return
	_play(id,-2. if in_battle else -5.,6,1.4,-1,true)
	_played["_talk"] = _now + (.62 if in_battle else 1.65)

func _stage_link() -> void:
	# Seal tap + a D–A–D reed pickup (493 ms). Leave the field music and
	# its playhead alone; the next opening controls any regional crossfade.
	if _now < _link_after: return
	_link_after = _now + 1.
	_ambience = maxf(_ambience,2.)
	_play("step_wood",-8.,6,.112,0)
	# Skipping the closing text can put the battle's own win phrase and
	# the seal on the same frame. Don't play two melodies over each other.
	if _now >= float(_played.get("win",-1.)):
		_play("rally",-5.5,6,.319)

func cue(id: String, meta: Dictionary = {}) -> void:
	var what := str(meta.get("id",""))
	var action := str(meta.get("action",""))
	if id == "phase" and (what == "final" or requested == "final"):
		_final_late = true
		_route()
	elif id in ["win","lose","defeat","victory"] and _boss != "":
		_boss = ""
		_route()
	if not _opened or not sound_on: return
	var school := what if what in SCHOOLS else "blade"
	match id:
		"voice": _say(what,false)
		"select": _play("select",-7.5,3,.066)
		"page": _play("page",-10.,2,.112)
		"loot": _play("loot",-1.,6,.125)
		"arsenal_item":
			# One activation per successful use, regardless of victim count.
			# Heal already emits heal; share that gate so its tail plays once.
			# Fire has a paper flick here, the blast only when the patch ignites.
			match what:
				"heal": _play("heal",-3.,6,.319)
				"rage": _play("rally",-3.,6,.21,0,false,1.25,"item_rage")
				"frost": _play("ice",-2.,6,.21,0,false,.82,"item_frost")
				"flame": _play("page",-3.,6,.18,0,false,1.52,"item_flame")
				"ward": _play("burst_seal",-3.5,6,.21,0,false,1.13,"item_ward")
		"error": _play("error",-6.,5,.36)
		"victory","defeat": _play(id,-1.,10,1.)
		"stage_link": _stage_link()
		"wave": _play("wave",-7.,5,.36)
		# Independent cooldowns; neither warning may steal the enemy windup.
		"ford_warn": _play("ford_warn",-5.,6,.55)
		"ford_surge": _play("ford_surge",-8.,4,.8)
		"terrain":
			# Reserve the triplet for a live hazard. A failed interaction
			# must not sound like a successful, now-spent mechanism.
			match what:
				"craft_warning": _play(what,-4.,7,.55)
				"craft_ice": _play(what,-9.,4,1.15)
				"craft_noop": _play("error",-9.,4,.44,0,false,.87,"craft_noop")
				"craft_winch","craft_beacon","craft_barrage","craft_supplies","craft_ward":
					_play(what,-3.5,6,.26)
		"clear": _play("arcade_clear",-3.,7,.84)
		"exit": _play("clear",-5.,5,.84)
		"win","lose": _play(id,-4.,6,.63)
		"swap": _play("swap",-3.,5,.18)
		"guard": _play("guard",-6.,4,.14)
		"parry","perfect","break","execute": _play(id,.4,8,.16)
		"dodge": _play("dodge",-4.,5,.124)
		"rush_in":
			# A compressed clothing skid at commitment, before the contact.
			# The actual strike still uses the selected school's first motion.
			_play("dodge",-6.4,5,.138,0,false,1.63,"rush_in")
		"jump":
			# Target is the lifted opponent's uid, zero for a free jump.
			_play("jump",-4.,5,.107,1 if int(meta.get("target",0))>0 else 0)
		"launch":
			# Several enemies may leave the ground on the same frame.
			# A shattering shield or execution has its own lead transient.
			var paired := _now < maxf(_played.get("break",-1.),_played.get("execute",-1.))
			_play("launch",-7. if paired or meta.get("arcade",false) else -5.,6,.126)
		"land","slam":
			# The hero and victim emit separate landing events. An empty
			# dive should land on two feet, not announce a body impact.
			if id=="slam" and int(meta.get("target",0))>0:
				_play("slam",-.6,7,.132)
			else:
				_play("land",-8. if id=="slam" else -6.,4,.105)
				_play("step_"+str(TERRAIN.get(_last_area,"earth")),-14.,1,.107)
				_foot = .115
		"swing":
			if action == "air_attack":
				_play("air2" if int(meta.get("air_combo",1))==2 else "air1",-2.5,5,.078)
			elif action == "heavy": _play("charged_"+school,-3.5,5,.115)
			elif action not in ["skill_a","skill_b"]:
				var rush := bool(meta.get("rush",false))
				_play("swing_"+school,-7.6 if rush else -6.5,4,.068,
					int(meta.get("combo",meta.get("amount",1)))-1,false,.88 if rush else 1.)
		"slash":
			if school != "bow" and action != "air_attack" and not meta.get("arcade",false) and str(meta.get("form","")).is_empty():
				# This fires even on a miss. Keep it an airy tail, never a hit.
				_play("end_"+school,-17. if action=="attack" else -12.,3,.093,-1,false,1.18)
		"form_impact":
			# One release per swing, not per opponent or arrow. This is the
			# motion, not damage: contact/launch still require their own events.
			var form := str(meta.get("form",what))
			if form in SCHOOLS:
				var db := -1.8 if form=="heavy" else -.8
				_play("form_"+form,db,7,.13,0,false,.93 if form=="bow" else 1.)
		"skill":
			# A cancelled form gets its gather but never the release. Don't
			# stack the base art's long tune under the new paired sounds.
			if action=="skill_a" and str(meta.get("form","")) in SCHOOLS:
				_play("gather_"+str(meta.form),-4.,6,.10)
				return
			# The full-meter variant keeps its school melody behind the
			# activation cue. Only burst(id=arcade) plays the shock wave.
			var enhanced := bool(meta.get("arcade",false))
			_play(("b_" if action == "skill_b" else "a_")+school,-7. if enhanced else -1.,5 if enhanced else 7,.18)
		"arcade_burst": _play("arcade_burst",-1.5,8,.22)
		"hit","block": _contact(meta,id=="block")
		"kill": _play("kill",-6.,3,.163)
		"hurt":
			if str(meta.get("target","hero")) != "hero": _play("alarm",-2.,7,.69)
			else: _play("hurt",-2.,7,.132)
		"down","phase": _play(id,0.,8,.39)
		"brace":
			_play("wake" if meta.get("wake",false) else "brace",-6.,5,.103)
		"interrupt": _play("interrupt",-4.,6,.126)
		"wind":
			# An answer must never consume the normal red warning's cooldown.
			if meta.get("riposte",false): _play("counter_wind",-5.,6,.19)
			elif bool(meta.get("red",false)): _play("warn_red",-6.5,7,.216)
			else: _play("warn_amber",-9.,7 if _boss!="" else 4,.28)
		"enemy":
			# Replace, don't double the swing. A miss is not a hit.
			if meta.get("riposte",false): _play("counter_pass",-8.,4,.104)
			elif action == "ride": _play("ride",-4.,5,.183)
			elif what == "wolf": _play("wolf",-5.,4,.249)
			elif action in ["slam","bash","quake","sweep","spikes"]: _play("enemy_heavy",-4.,4,.14)
			elif action in ["hook","stab","counter","flurry"]: _play("enemy_pierce",-5.,4,.113)
			elif action in ["nip","cut","pounce","retreat","rush"]: _play("enemy",-6.,3,.091)
		"shot":
			var kind := str(meta.get("kind","arrow"))
			if kind == "frost": _play("ice",-4.,5,.124)
			elif bool(meta.get("friendly",false)):
				# All three arrows share one short snap under the fan trail.
				_play("end_bow",-8. if meta.get("form","")=="bow" else -6.5,5,.056)
			else: _play("shot",-4.,4,.106)
		"burst":
			if what == "arcade": _play("burst_arcade",-1.5,8,.198)
			else: _play("burst_"+what,-3.,7 if what=="bond" or not meta.get("friendly",true) else 5,.145)
		"assist":
			_say(what,true)
			_play("assist",-5.,6,.32)
		"ally": _play("enemy_pierce",-11.,2,.281)
		"combo":
			_say(what,true)
			_play("combo",.1,9,.65)
		"heal","mend","rally": _play(id,-3.,6,.319)
		"flee": _play("step_"+str(TERRAIN.get(_last_area,"earth")),-9.,1,.26)
