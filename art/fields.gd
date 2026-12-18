extends RefCounted
## 山川卷 · 640×360 scenic compositor.
## Called by the parent CanvasItem during _draw. Source plates are baked by
## environment/src/paint.cjs, not repainted from thousands of primitives per tick.

const DIR := "res://art/environment/"
const THEMES := ["village", "home", "forest", "fort", "town", "docks", "river", "shrine", "snow", "field", "capital", "camp"]
const OBJECTS := ["chest", "opened", "signal", "cart", "stone", "lantern", "altar", "crate", "tent", "hearth", "boat", "bell", "rack", "well", "stall", "tree"]
const LAYERS := ["sky","ridge","scene","road","near"]
const VIEWS := {
	"p1":0,"p2":0,"p2ridge":0,"p2ford":0,"p2store":0,"p3":0,"c1m1":633,"c1m2":1150,"c1m3":237,"c1m4":675,
	"c1s1":79,"c1s2":372,"c2m1":0,"c2m2":109,"c2m3":836,"c2m4":342,"c2m5":581,
	"c2s1":433,"c2s2":625,"c2s3":1114,"c3m1":0,"c3m2":33,"c3m3":587,"c3m4":155,
	"c3m5":51,"c3s1":276,"c3s2":1081,"c3s3":778,"c3s4":367,"c4m1":0,"c4m2":154,"c4m3":1791,
	"c4m4":474,"c4m5":174,"c4m6":526,"c4s1":445,"c4s2":866,"c4s3":1098,"c4s4":615,
	"c5m1":35,"c5m2":901,"c5m3":125,"c5m4":773,"c5m5":51,"c5s1":677,"c5s2":274,
	"c5s3":580,"c5s4":1101,"c6m1":0,"c6m2":399,"c6m3":1054,"c6m4":1079,
	"c6s1":422,"c6s2":279,"c6s3":0
}
const PORTS := ["docks","river","home","village"]
const LIU_ROUTES := ["p2ridge","p2ford","p2store"]
const LIU_SCROLL := 0.74
# Fixed world landmarks. The second number is the camera travel fraction at
# which the landmark is centred. Never show a second copy when scenery wraps.
const SIX_MARKS := {
	"c1m1":[0,.35], "c1m2":[0,.65], "c1m3":[0,.19], "c1s2":[0,.47],
	"c2m1":[1,.41], "c2m2":[1,.54], "c2m3":[1,.5], "c2s3":[1,.73],
	"c3m5":[2,.98], "c3s2":[2,.63],
	"c4m1":[3,.33], "c4m2":[3,.72], "c4m3":[3,.36], "c4m6":[3,.83], "c4s1":[3,.44], "c4s2":[3,.72],
	"c5m1":[4,.44], "c5m4":[4,.77], "c5m5":[4,.16], "c5s2":[4,.53],
	"c6m1":[5,.42], "c6m3":[5,.88], "c6m4":[5,1.0]
}
var _six_marks: Texture2D
var _markers: Dictionary = {}
var _weather: Dictionary = {}
var _cache: Dictionary = {}
var _order: Array[String] = []
var _props: Texture2D
var _fx: Texture2D
var _liu_marks: Texture2D
var _liu_plate: Texture2D
var _liu_last := ""

func _init() -> void:
	_props = _texture("props")
	_fx = _texture("effects")
	var anchors := DIR+"anchors.json"
	if FileAccess.file_exists(anchors):
		_markers = JSON.parse_string(FileAccess.get_file_as_string(anchors))
	var levels := "res://world/levels.json"
	if FileAccess.file_exists(levels):
		for level in JSON.parse_string(FileAccess.get_file_as_string(levels)):
			if level is Dictionary:
				_weather[str(level.get("id",""))] = str(level.get("weather","wind"))

static func _texture(name: String) -> Texture2D:
	var p := DIR + name + ".png"
	if ResourceLoader.exists(p, "Texture2D"):
		var tex := ResourceLoader.load(p, "Texture2D") as Texture2D
		if tex != null: return tex
	# A freshly extracted source tree may not have been imported by the editor.
	var img := Image.new()
	var err := img.load_png_from_buffer(FileAccess.get_file_as_bytes(p))
	if err != OK:
		push_error("山川图层未能读取 " + p)
		return null
	return ImageTexture.create_from_image(img)

func _plates(theme: String) -> Array:
	if _cache.has(theme): return _cache[theme]
	var result: Array = []
	for layer in LAYERS:
		result.append(_texture(theme+"_"+layer))
	if _order.size() >= 3:
		_cache.erase(_order.pop_front())
	_order.append(theme)
	_cache[theme] = result
	return result

static func _scroll(n: CanvasItem, tex: Texture2D, offset: int, y: int, tint: Color) -> void:
	var w := tex.get_width()
	var h := tex.get_height()
	var u := posmod(offset,w)
	var span := mini(640,w-u)
	n.draw_texture_rect_region(tex,Rect2(0,y,span,h),Rect2(u,0,span,h),tint)
	if span < 640:
		n.draw_texture_rect_region(tex,Rect2(span,y,640-span,h),Rect2(0,0,640-span,h),tint)

func _sprite(n: CanvasItem, x: float, y: float, fx_row: int, frame: int, scale: float, ax: int, ay: int, tint := Color.WHITE) -> void:
	var sz := roundi(scale*64.0)
	n.draw_texture_rect_region(_fx, Rect2(roundi(x-ax*scale),roundi(y-ay*scale),sz,sz),Rect2(posmod(frame,8)*64,fx_row*64,64,64),tint)

func _ambient(n: CanvasItem, theme: String, offset: int, t: float) -> void:
	for a in _markers.get(theme,[]):
		var ox := int(a[1])
		var x := posmod(ox-offset+69,1920)-69
		if x > 702: continue
		var y := int(a[2])
		var z := float(a[3])
		var f := floori(t*10.0)+ox
		match a[0]:
			"fire": _sprite(n,x,y,0,f,z,32,60)
			"red","yellow": _sprite(n,x,y,1 if a[0]=="red" else 2,floori(t*7.0)+ox,z,7,8)
			"smoke","mist":
				var puff := fposmod(t*0.4+ox*0.197,1.0)
				if a[0] == "mist":
					_sprite(n,x+sin(t)*12.0,y-6,3,f,.68,32,32,Color(2,2,2,.54))
				else:
					_sprite(n,x-20.0*puff,y-4-30.0*puff,3,floori(t*4.0)+ox,z*(0.42+puff),32,32,Color(1,1,1,1.0-puff))

func _prop(n: CanvasItem, p: Dictionary, cx: int, t: float, tint: Color) -> void:
	var x := roundi(float(p.get("x",0)))-cx
	if x < -56 or x > 696: return
	var y := roundi(float(p.get("y",202)))
	var kind := str(p.get("kind",""))
	if kind == "chest" and p.get("opened",false): kind = "opened"
	var idx := OBJECTS.find(kind)
	if idx == -1: return
	n.draw_texture_rect_region(_props,Rect2(x-56,y-74,112,80),Rect2(112*(idx%8),80*floori(float(idx)/8.0),112,80),tint)
	if kind == "hearth": _sprite(n,x,y-4,0,floori(t*12.0)+x+cx,.41,32,60)
	if kind == "chest":
		_sprite(n,x+9,y-18+roundi(sin(t*2.7)*2.0),5,floori(t*7.0),.72,32,32)
		if sin(t*2.0) > .1: _sprite(n,x-10,y-12,5,floori(t*9.0),.38,32,32)

func _air(n: CanvasItem, kind: String, cx: int, t: float) -> void:
	var count := 18
	if kind=="snow": count = 90
	elif kind=="rain": count = 96
	elif kind=="ashes": count = 43
	var tt := floorf(t*24.0)/24.0
	for i in range(count):
		var pos_x := float(i*389)-cx*(0.27+float(i%7)*.12)
		var pos_y := float(i*131)
		var layer := float(i%4)*.15+.52
		var sz := 2 if i%4==0 else 1
		match kind:
			"rain":
				var x := roundi(fposmod(pos_x-tt*145.0*layer,662.0))-10
				var y := roundi(fposmod(pos_y+tt*439.0*layer,338.0))-10
				n.draw_line(Vector2(x,y),Vector2(x-2,y+6+sz),Color(.77,.84,.9,.26),1.0)
				if i%5 == 0 and y>175:
					n.draw_rect(Rect2(x,216+i%68,3,1),Color(.78,.84,.84,.38))
			"snow":
				var x := roundi(fposmod(pos_x-tt*25.0*layer+14.0*sin(tt*1.2+i*1.17),654.0))-5
				var y := roundi(fposmod(pos_y+tt*45.0*layer,321.0))-5
				n.draw_rect(Rect2(x,y,sz,sz),Color(.98,.97,.91,layer*.83))
			"ashes":
				var x := roundi(fposmod(pos_x-tt*21.0*layer+sin(i*4+tt)*13.0,657.0))-6
				var y := roundi(fposmod(pos_y-tt*32.0*layer,232.0))-7
				n.draw_rect(Rect2(x,y,sz,sz),Color(1,.52+layer*.25,.30,.52+sin(tt*4+i)*.31))
			"fireflies":
				var x := roundi(fposmod(pos_x+tt*5.0+sin(i*7+tt*.73)*13.0,648.0))-4
				var y := 74+roundi(fposmod(pos_y+sin(tt+i)*11.0,140.0))
				_sprite(n,x,y,5,floori(t*4.0)+i,.44,32,32,Color(.89,1,.68,.43+.4*sin(tt*2+i)))
			_:
				var x := roundi(fposmod(pos_x+tt*28.0*layer+sin(i*3+tt)*9.0,668.0))-10
				var y := roundi(fposmod(pos_y+tt*19.0*layer+cos(i+tt*.61)*8.0,221.0))
				var c := Color(.98,.75,.65,.84) if kind=="petals" else Color(.90,.76,.38,.59)
				n.draw_rect(Rect2(x,y,sz+1,1),c)
				if i%2: n.draw_rect(Rect2(x+1,y+1,sz,1),c)

func render(node: CanvasItem, camera_x: float, theme: String, t: float, width: float, stage_id: String, props: Array = []) -> void:
	# The peaceful return is a deliberate visual rhyme with the burning village.
	if theme not in THEMES: theme = "home"
	if stage_id == "c1s1": theme = "home"
	var data := _plates("docks" if stage_id=="p2store" else theme)
	var x := clampi(roundi(camera_x),0,maxi(0,roundi(width)-640))
	var base := int(VIEWS.get(stage_id,0))
	var back := roundi(x*.24)+roundi(base*.26)
	var mid := roundi(x*.79)+base
	var weather := str(_weather.get(stage_id,{"village":"ashes","snow":"snow","home":"petals","camp":"fireflies"}.get(theme,"wind")))
	var tint := Color.WHITE
	if stage_id == "c2m5": tint = Color(.53,.59,.76)
	elif stage_id == "c6m4": tint = Color(1,.92,.85)
	elif weather == "rain": tint = Color(.78,.85,.92)
	elif weather == "snow" and theme!="snow": tint = Color(.86,.94,1.0)
	if stage_id == "title": mid = 0
	node.draw_texture(data[0], Vector2.ZERO,tint)
	if theme not in ["capital","shrine","fort"] and weather not in ["rain","snow"]:
		for i in range(3):
			var bx := 738-roundi(fposmod(23.0*t+i*23.0+146.0+back*.38,896.0))
			var by := 64+i*i*3+roundi(sin(t*.8+i*.7)*5.0)
			_sprite(node,bx,by,4,floori(t*6.0)+i,.33 if i==1 else .48,32,32,Color(1,1,1,.72))
	_scroll(node,data[1],back,0,tint)
	if stage_id not in LIU_ROUTES:
		_scroll(node,data[2],mid,0,tint)
		_ambient(node,theme,mid,t)
	if stage_id in ["p1","p2","p2ridge","p2ford","p2store","p3"]:
		_liu_scenery(node,stage_id,x,width,t,tint)
	elif _liu_marks != null:
		_liu_plate = null
		_liu_marks = null
		_liu_last = ""
	if stage_id in SIX_MARKS:
		_six_scenery(node,stage_id,x,width,t,tint)
	elif _six_marks != null:
		_six_marks = null
	# Let damp silt, green canopy shade and lantern light tint only the walking
	# lane; never alter the colours of fighter silhouettes or hazard markers.
	var floor_tint := tint
	match stage_id:
		"p2ridge": floor_tint = Color(.89,1,.96)
		"p2ford": floor_tint = Color(.68,.86,1.04)
		"p2store": floor_tint = Color(.86,.79,.78)
	_scroll(node,data[3],x,186,floor_tint)
	_scroll(node,data[4],roundi(x*1.12),280,tint)
	for prop in props:
		if prop is Dictionary: _prop(node,prop,x,t,tint)
	_air(node,weather,x,t)

# The gate at the fork, the sacks in the stronghold and the rotating mill all
# sit behind fighters. Keep their feet north of the 204–297 play strip. No
# atlas page loads on the remaining acts. Only one route strip resident at once.
func _liu_scenery(node: CanvasItem, area: String, x: int, width: float, t: float, tint: Color) -> void:
	if _liu_marks == null:
		_liu_marks = _texture("liu_marks")
	var mid := roundi(x*LIU_SCROLL)
	if area in LIU_ROUTES:
		if _liu_last != area:
			_liu_plate = _texture("liu_"+area.substr(2))
			_liu_last = area
		_scroll(node,_liu_plate,mid,0,tint)
	match area:
		"p1":
			var u := roundi(width)-316-x
			if u>-170 and u<800:
				_liu_detail(node,u,183,Rect2(0,304,302,180),tint)
				_sprite(node,u+73,73,0,floori(t*10),.68,32,60)
				_sprite(node,u+94,81,0,floori(t*10)+2,.48,32,60)
		"p2":
			var u := 1570-x
			if u>-58 and u<700:
				_liu_detail(node,u,185,Rect2(316,304,116,180),tint)
		"p2ridge":
			for u in [315,855,1345,1885]:
				var dx: int = u-mid
				if dx >= -28 and dx<670:
					_sprite(node,dx+sin(t+u)*14.0,165,3,floori(t*8.0)+u,.93,32,32,Color(1.7,2.2,1.9,.62))
		"p2ford":
			for u in [73,1000,1837]:
				var dx: int = u-mid
				if dx >= -50 and dx<690:
					var frame := posmod(floori(t*12.0)+u,8)
					_liu_detail(node,dx,179,Rect2(96*frame,0,96,90),tint)
					# Flecks shedding from the moving paddles, never combat telegraphs.
					for j in range(10):
						var tick := posmod(floori(t*16.0)+j*23+u,14)
						var yo := roundi(sin(PI*tick/14.0)*(j%3+3))
						node.draw_rect(Rect2(dx-19+tick-j*2,180-yo+j%4,2+j%3,1),Color(.69,.85,.84,.72))
		"p2store":
			for u in [446,566]:
				var amount := 0.48 + 0.23*sin(u+t*3.6)
				_sprite(node,u-mid,87,5,floori(t*6.0)+u,.42,32,32,Color(1.0,.78,.37,amount))
		"p3":
			var tower_x := 908-x
			if tower_x>-144 and tower_x<780:
				_liu_detail(node,tower_x,180,Rect2(464,304,266,180),tint)
				_sprite(node,tower_x+7,34,1,floori(t*7.0),.68,7,8)
			var yard := roundi(width)-318-x
			if yard > -384 and yard < 1024:
				_liu_detail(node,yard,185,Rect2(0,96,768,192),tint)

func _liu_detail(node: CanvasItem, x: int, y: int, region: Rect2, tint: Color) -> void:
	var pos := Vector2(x-int(region.size.x*0.5),y-int(region.size.y)+8)
	node.draw_texture_rect_region(_liu_marks,Rect2(pos,region.size),region,tint)

# Baked by art/environment/src/six.cjs. One strip survives a stage change
# only between matching maps. No allocation, label shaping or tiling per tick.
func _six_scenery(n: CanvasItem, area: String, x: int, width: float, t: float, tint: Color) -> void:
	var spec: Array = SIX_MARKS[area]
	var motif := int(spec[0])
	var u := 320+roundi(((width-640.0)*float(spec[1])-x)*.88)
	if u <= -192 or u >= 832: return
	if _six_marks == null:
		_six_marks = _texture("six_marks")
	var region := Rect2(384*(motif%3),224*floori(motif/3.0),384,202)
	n.draw_texture_rect_region(_six_marks,Rect2(u-192,0,384,202),region,tint)
	# Match the lanterns and frost to the existing environmental FX clock.
	match motif:
		0,1,2,3,5:
			var dx := 104
			var dy := 131
			if motif == 1:
				u -= 65
				dx = 60
				dy = 123
			elif motif == 2:
				dx = 81
				dy = 116
			elif motif == 3:
				dx = 89
				dy = 117
			elif motif == 5:
				dx = 96
				dy = 135
			for d in [-1,1]:
				_sprite(n,u+dx*d,dy,5,floori(t*6.0)+d,.52,32,32,Color(1,.77,.41,.35+.19*sin(t*3.2+d)))
		4:
			# A travelling glint around the drum's gilt rim.
			var a := t*1.3
			_sprite(n,u+36*cos(a),138+36*sin(a),5,floori(t*5),.23,32,32,Color(1,.82,.36,.67))
