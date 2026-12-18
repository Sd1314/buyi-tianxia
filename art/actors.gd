extends RefCounted
## 柳溪衣箱 — original sprite poses and dialogue busts. Invoke inside _draw.
## The coordinate given to render is a ground contact, NOT a sprite's top left.
## Frames are pre-trimmed with per-frame offsets; no per-frame pixel generation.

const ROOT = "res://art/characters/"
const FormEnemy = preload("res://art/form_enemy.gd")
const INDEX = ROOT + "atlas.json"
const HERO_STRIPS = ROOT + "form_hero.json"
const STRIDE_FPS := {"hero":18.44, "hero_spear":17.56, "hero_heavy":15.67, "hero_bow":19.33}
const NAME_ALIASES := {
	"陈野":"hero", "主角":"hero", "阿野":"hero", "陈子野":"hero", "子野":"hero", "player":"hero", "chen":"hero", "chenye":"hero",
	"柳氏":"mother", "母亲":"mother", "阿母":"mother", "陈母":"mother", "娘":"mother",
	"大牛":"1", "石大牛":"1", "dan":"1", "daniu":"1", "shi":"1", "shidaniu":"1",
	"青禾":"2", "柳青禾":"2", "liu":"2", "qinghe":"2", "liuqinghe":"2",
	"怀安":"3", "顾怀安":"3", "顾先生":"3", "gu":"3", "huai":"3", "guhuaian":"3",
	"苏宛":"4", "苏大夫":"4", "su":"4", "suwan":"4",
	"铁叔":"5", "秦铁":"5", "qin":"5", "qintie":"5",
	"马六":"6", "ma":"6", "maliu":"6", "阿蛮":"7", "aman":"7", "man":"7",
	"周伯":"8", "周重山":"8", "zhou":"8", "zhouzhongshan":"8",
	"沈青":"9", "shen":"9", "shenqing":"9", "裴元":"10", "pei":"10", "peiyuan":"10",
	"墨羽":"11","mo":"11", "moyu":"11", "鹿鸣":"12", "lu":"12", "luming":"12",
	"跛脚七":"poqi", "七爷":"poqi", "熊霸":"xiongba", "屠刚":"tugang", "铁面客":"tugang", "铁面客·屠刚":"tugang",
	"钱满仓":"qian", "钱县尉":"qian", "韩宝":"hanbao", "大渠帅":"hanbao", "吕骁":"lvxiao", "白马枪":"lvxiao",
	"项猛":"xiangmeng","崔玄":"cuixuan","梁崇":"liang","梁崇·困兽":"final",
	"杜衡":"duheng", "公孙弼":"gongsun", "乡亲":"villager", "里长":"elder", "小妹":"girl", "囡囡":"girl", "小女孩":"girl","陌生姑娘":"2","牧童":"girl","huaian":"3","zhongshan":"8","farmer":"villager",
	"粮车":"supply", "老者":"elder", "村长":"elder", "老汉":"elder", "石小满":"girl"
}
const MAP_POSE := {"stand":"idle", "walk":"run", "move":"run", "stun":"broken", "hurt":"hit", "die":"dead", "roll":"dodge", "swing":"attack", "guard":"parry", "cast":"skill_a", "windup":"wind", "ko":"dead"}
const LOOPS := ["idle","run","wind","charge","broken"]
# Artwork of contact comes on the first simulation tick at or after wind_max.
# Indices are zero-based. Chase and burst use their own hand-authored strips.
const IMPACT := {
	"attack1":2,"attack2":2,"attack3":2,"attack4":3,"air_attack1":2,
	"air_attack2":2,"heavy":3,"skill_a":3,"skill_b":4,"flourish":4
}
const TELEGRAPH := {
	"rush":"rush","stab":"rush","flurry":"rush","ride":"rush","hook":"rush","shadow":"rush",
	"bash":"wall","quake":"smash","slam":"smash","sweep":"sweep","counter":"sweep",
	"mend":"chant","rally":"chant","altar":"chant","seal":"chant","storm":"chant",
	"walls":"chant","coin":"chant","ember":"chant","frost":"chant"
}
static var _index:Dictionary = {}
static var _pages:Dictionary = {}

func _init() -> void:
	if _index.is_empty() and FileAccess.file_exists(INDEX):
		var parsed:Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		if parsed is Dictionary:
			_index = parsed
			# The original cast is also a fallback for old, unpatched packs.
			if FileAccess.file_exists(HERO_STRIPS):
				var extra:Variant = JSON.parse_string(FileAccess.get_file_as_string(HERO_STRIPS))
				if extra is Dictionary:
					for id in STRIDE_FPS:
						if _index.has(id) and extra.has(id):
							_index[id].merge(extra[id],true)

func _page(id:String) -> Texture2D:
	if _pages.has(id):
		return _pages[id]
	var file:String = ROOT + id + ".png"
	var tex:Texture2D
	if ResourceLoader.exists(file, "Texture2D"):
		tex = load(file) as Texture2D
	if tex == null and FileAccess.file_exists(file):
		var px := Image.new()
		if px.load_png_from_buffer(FileAccess.get_file_as_bytes(file)) == OK:
			tex = ImageTexture.create_from_image(px)
	if tex != null:
		_pages[id] = tex
	return tex

func resolve(id:String, accent:Dictionary={}) -> String:
	var key:String = NAME_ALIASES.get(id, id)
	if key == "hero":
		var w:String = str(accent.get("weapon","blade"))
		if w in ["bow","spear","heavy"]:
			key = "hero_" + w
	if key == "liang" and int(accent.get("phase",1)) >= 2:
		key = "final"
	return key if _index.has(key) else "villager"

func frame_data(id:String, pose:String, elapsed:float, accent:Dictionary={}) -> Array:
	var key:String = resolve(id, accent)
	if not _index.has(key):
		return []
	var actor:Dictionary = _index[key]
	var action:String = MAP_POSE.get(pose, pose)
	var is_hero:bool = key.begins_with("hero")
	# A normal skill, a buffered form and a full-energy flourish are
	# separate animations. Only a committed form owns this timeline.
	var form_active:String = str(accent.get("form_active",""))
	var linked:bool = is_hero and action=="skill_a" and actor.has("form") \
		and key==("hero" if form_active=="blade" else "hero_"+form_active)
	if action == "attack":
		action = "attack" + str(clampi(int(accent.get("combo",1)),1,4 if is_hero else 3))
	elif action == "air_attack":
		action = "air_attack2" if int(accent.get("air_combo",1)) >= 2 else "air_attack1"
	elif action == "skill_b" and is_hero and accent.get("arcade",false):
		action = "flourish"
	elif action == "dead" and actor.has("collapse"):
		action = "collapse"
	if not is_hero and action in ["wind","attack1"] and accent.has("action"):
		var family:String = TELEGRAPH.get(str(accent.action),"")
		var clip:String = ("tell_" if action=="wind" else "release_") + family
		if actor.has(clip):
			action = clip
	if action == "attack1" and not is_hero and accent.has("action"):
		match str(accent.action):
			"volley","sweep","flurry","hook": action = "attack2"
			"quake","slam","bash": action = "heavy" if actor.has("heavy") else "attack1"
			"rally","seal","mend","altar","storm","walls": action = "assist" if actor.has("assist") else "attack2"
	var seq:Array = actor.form if linked else actor.get(action,actor.idle)
	var n:int = seq.size()
	var i:int = floori(maxf(0.0,elapsed)*12.0)
	var wind:float = float(accent.get("wind_max",0))
	var duration:float = float(accent.get("pose_len",0))
	var altitude:float = maxf(0.0,float(accent.get("z",0.0)))
	if action == "idle":
		i = floori(elapsed*5.0)
	elif action == "run" and is_hero and actor.has("form"):
		i = floori(elapsed*float(STRIDE_FPS.get(key,12.0)))
	elif is_hero and IMPACT.has(action) and wind>0.0 and duration>wind:
		var contact:int = int(actor.form_contact if linked else IMPACT[action])
		# Windup and recovery are two different clocks. Haste, the heavy
		# school and an early hit-confirm all still meet the impact frame.
		if elapsed < wind:
			i = floori(elapsed / wind * contact)
		elif action.begins_with("attack") and n==6 and (accent.get("confirmed",false) or key=="hero_bow") and float(accent.get("link_at",0))>wind:
			# The first recoil key carries the shoulder past impact. The next
			# is the hand-off to the following stroke, not a reset to idle.
			# A fast chain must show both before a queued press can commit.
			# Always use the same clock for a bow: a projectile catching up to
			# the target must not change a release pose already on screen.
			var link:float = minf(duration,float(accent.link_at))
			var beat:float = (elapsed-wind)/(link-wind)
			if elapsed>=lerpf(link,duration,.27): i=n-1
			elif beat>=(.68 if key=="hero_bow" else .62): i=contact+2
			elif beat>=(.38 if key=="hero_bow" else .26): i=contact+1
			else: i=contact
		elif action=="attack4" and n==8:
			# A grounded rising finish. Wind and hitstop are simulation time;
			# transfer weight first, then linger at the highest extension.
			var q:float = (elapsed-wind)/(duration-wind)
			i = contact
			if q>=.79: i+=4
			elif q>=.57: i+=3
			elif q>=.31: i+=2
			elif q>=.12: i+=1
		else:
			i = contact + floori((elapsed - wind) / (duration - wind) * (n - contact))
	elif action == "jump":
		# If a chase swing ends mid-flight, t starts over, jump_time does
		# not. Do not replay the takeoff crouch while descending.
		var age:float = float(accent.get("jump_time",elapsed))
		var flight:float = duration + maxf(0.0,age - elapsed)
		i = floori(age / (flight if flight>0 else .54) * n)
	elif action == "hit" and not is_hero and duration>0.0 and accent.get("stun",0.0)>0:
		# Compression and release fit the actual reaction, not a fixed fps.
		i = floori(elapsed / duration * n)
	elif action == "launched":
		i = floori(elapsed / (duration if duration>0 else .56) * n)
		if accent.get("slam",false):
			i = n-2 if altitude>32.0 else n-1
	elif action == "land":
		i = floori(elapsed / (duration if duration>0 else .117) * n)
	elif action == "collapse":
		i = floori(elapsed * 20.0)
		if altitude>0.0:
			i = clampi(i,2 if altitude>28.0 else 0,n-2)
	elif (action == "wind" or action.begins_with("tell_")) and wind>0.0:
		i = clampi(floori((1.0-float(accent.get("wind",0))/wind)*n),0,n-1)
	elif action.begins_with("release_"):
		i = floori(elapsed * (8.0 if accent.get("action","")=="ride" else 12.0))
	elif action == "dead":
		i = n-1
	elif action == "dodge":
		i = floori(elapsed*19.0)
	elif action.begins_with("attack"):
		var speed:float = 12.0 if key == "hero_heavy" else 18.0
		i = floori(elapsed*speed)
		if accent.has("action") and not is_hero:
			i += 2 # Telegraph was already shown before impact.
	elif action == "skill_a":
		i = floori(elapsed*(15.0 if key == "hero_heavy" else 19.0))
	elif action == "skill_b":
		i = floori(elapsed*(13.5 if key == "hero_heavy" else 16.0))
	elif action == "combo":
		i = floori(elapsed*8.0)
	elif action == "parry":
		i = floori(elapsed*18.0)
	if action in LOOPS:
		i = posmod(i,n)
	return seq[clampi(i,0,n-1)]

func _blit(node:CanvasItem, frame:Array, where:Vector2, scale:Vector2, tint:Color) -> void:
	if frame.size() < 7:
		return
	var tex:Texture2D = _page(frame[0])
	if tex == null:
		return
	var box := Rect2(frame[1],frame[2],frame[3],frame[4])
	var draw_box := Rect2(Vector2(frame[5],frame[6]),box.size)
	node.draw_set_transform(where.round(),0.0,scale)
	node.draw_texture_rect_region(tex,draw_box,box,tint,false,false)
	node.draw_set_transform(Vector2.ZERO)

func render(node:CanvasItem, point:Vector2, id:String, pose:String, elapsed:float, face:int, accent:Dictionary={}) -> void:
	var frame:Array = frame_data(id,pose,elapsed,accent)
	if frame.is_empty():
		return
	var alpha:float = clampf(float(accent.get("opacity",1)),0.0,1.0)
	var s:float = float(accent.get("scale",1.0))
	var a:Dictionary = _index[resolve(id,accent)]
	# The battle owns gravity. Keep the footprint fixed to its original lane
	# and move only the drawn body. Never mutate combat coordinates here.
	var z:float = maxf(0.0,float(accent.get("z",0.0)))
	var lift:float = clampf(z / 66.0,0.0,1.0)
	if pose=="dead" and accent.has("uid") and z<=0.0:
		alpha *= 1.0 - smoothstep(.235,.342,elapsed)
	if not accent.get("no_shadow",false):
		var width:float = 1.0 - .33*lift
		if pose=="land" or (pose=="dead" and z<=0.0):
			width += .36 * (1.0 - smoothstep(0.0,.12,elapsed) if pose=="land" else smoothstep(.04,.20,elapsed))
		var foot_x:float = roundf(float(a.get("shade",15))*s*width)
		var shadow:Color = Color(0.12,0.078,0.135,0.30*alpha*(1.0-.29*lift))
		var anchor:Vector2 = point.round()
		node.draw_rect(Rect2(anchor.x-foot_x,anchor.y-2,foot_x*2,4),shadow)
		for y in [-3,2]:
			node.draw_rect(Rect2(anchor.x-foot_x*0.67,anchor.y+y,foot_x*1.34,1),shadow)
		node.draw_rect(Rect2(anchor.x-foot_x*0.61,anchor.y-1,foot_x*1.22,2),shadow)
	var tint:Color = Color(1,1,1,alpha)
	var flash:float = float(accent.get("flash",0.0))
	if flash > 0.0:
		# A blocked tap must not look like a stagger. Preserve the enemy's
		# active pose and hue under a short cool glint, then release to ink.
		var glint := Color(2.14,1.70,1.32,alpha)
		if id=="hero": glint=Color(2.1,.87,.76,alpha)
		elif accent.get("flash_surface","") in ["guard","armor"]:
			glint=Color(1.01,1.38,1.69,alpha)
		elif accent.get("flash_surface","")=="object":
			glint=Color(1.56,1.32,1.12,alpha)
		tint=tint.lerp(glint,smoothstep(0.0,.048,flash))
	elif float(accent.get("inv",0.0)) > 0.0 and posmod(floori(elapsed*16.0),2):
		tint = Color(0.84,1,1.15,0.70*alpha)
	elif pose == "wind" and accent.get("red",false):
		tint = Color(1.65,0.82,0.78,alpha)
	elif pose == "dead":
		tint = Color(0.69,0.62,0.64,0.72*alpha)
	var pivot := point - Vector2(0,z)
	var sizing := Vector2(-s if face < 0 else s,s)
	if id != "hero" and FormEnemy.draw(node,self,pivot,sizing,tint,id,pose,elapsed,accent,frame):
		return
	_blit(node,frame,pivot,sizing,tint)

func portrait(node:CanvasItem, rect:Rect2, id:String, mood:String="normal") -> void:
	if id == "旁白" or (not _index.has(id) and not NAME_ALIASES.has(id)):
		return # Environmental and minor voices play over the actual scene
	var key:String = resolve(id)
	var view:Dictionary = _index.get(key,{})
	if not view.has("portraits"):
		render(node,Vector2(rect.get_center().x,rect.end.y),key,"idle",0,1,{"scale":minf(1.5,rect.size.y/60.0),"no_shadow":true})
		return
	var f:int = 0
	if mood in ["angry","fierce","excited","strong","mad","angry_face","battle","激奋","愤怒","怒","激昂","急","怒目"]:
		f = 1
	elif mood in ["sad","solemn","somber","down","heavy","grave","serious","soft","沉重","哀伤","悲","忧","低落","哀","默"]:
		f = 2
	var s:float = minf(rect.size.x/128.0,rect.size.y/96.0)
	_blit(node,view.portraits[f],Vector2(rect.get_center().x,rect.end.y),Vector2(s,s),Color.WHITE)

## Web/native callers can preload a chapter's pages while a title or chapter card is shown.
func warm(ids:Array) -> void:
	for id in ids:
		var actor:Dictionary = _index.get(resolve(str(id)),{})
		if not actor.is_empty():
			_page(actor.idle[0][0])
			if actor.has("jump"):
				_page(actor.jump[0][0])
			if actor.has("form"):
				_page(actor.form[0][0])
			if actor.has("portraits"):
				_page(actor.portraits[0][0])
