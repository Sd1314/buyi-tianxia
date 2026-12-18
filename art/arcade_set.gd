extends RefCounted
## 关隘路标。只读战场；在山川卷之后、人物之前绘制。
## 红绳和朱旗代表实际的拦截线，青旗只标已开放的出口。
const INK := Color("#33212a")
const BRASS := Color("#cc873c")
const SUN := Color("#ffe7a2")
const VERMILION := Color("#b4382d")
const JADE := Color("#13716b")
const MINT := Color("#8af5c5")
const SHADE := Color(0.10,0.06,0.09,0.36)
const SCREEN := 640

# A defense wave can start at the same trigger as its predecessor. Don't
# advertise a new room during this short intermission.
static func can_advance(b) -> bool:
	if b == null or b.player.is_empty() or b.won or b.lost or b.active:
		return false
	if b.ready_exit:
		return b.exit_x > float(b.player.x)+1.0
	var next := int(b.wave)+1
	return next >= 0 and next < b.total_waves and next < b._triggers.size() and float(b._triggers[next]) > float(b.player.x)+0.01

static func render(n: CanvasItem, b, camera_x: float, t: float, theme: String) -> void:
	if b == null or b.player.is_empty() or b.won or b.lost:
		return
	var cx := roundi(camera_x)
	var cool := theme in ["river","docks","snow","shrine"]
	if b.active and b.wave >= 0:
		var stop := roundi(b.right_bound)-cx
		if stop >= -22 and stop < SCREEN+32:
			_gate(n,stop,t,true,cool)
		return
	if not can_advance(b):
		return
	var dest := roundi(b.exit_x if b.ready_exit else b._triggers[b.wave+1])-cx
	if b.ready_exit and dest >= -22 and dest < SCREEN+32:
		_gate(n,dest,t,false,cool)
	# Waystones in perspective on the far side of the road, outside both
	# thumbs' normal areas. Do not pin a false checkpoint to the screen edge.
	var px := roundi(b.player.x)-cx
	var tip := mini(dest-12,mini(px+118,SCREEN-30))
	if tip > px+30:
		for k in range(3):
			var a := posmod(floori(t*7.0)-k,4)
			var tint := MINT if b.ready_exit else SUN
			_chevron(n,tip-20+k*10,212,tint if a < 2 else (JADE if b.ready_exit else BRASS))

static func _box(n: CanvasItem, x: int, y: int, w: int, h: int, color: Color) -> void:
	n.draw_rect(Rect2(x,y,w,h),color)

static func _chevron(n: CanvasItem, x: int, y: int, tint: Color) -> void:
	for i in range(-2,3):
		var u := x-2*absi(i)
		_box(n,u-1,y+i*2-1,7,4,INK)
	for i in range(-2,3):
		_box(n,x-2*absi(i),y+i*2,4,2,tint)

static func _gate(n: CanvasItem, x: int, t: float, locked: bool, cool: bool) -> void:
	var wood := Color("#52606a") if cool else Color("#854c30")
	var light := Color("#a5bbb5") if cool else Color("#e2a462")
	var flag := VERMILION if locked else JADE
	var gleam := Color("#ff8d55") if locked else MINT
	var wave := roundi(sin(t*5.0))
	# Back standard with a bronze finial, a wind-split hem and a stitched seal.
	_box(n,x-8,201,21,4,SHADE)
	_box(n,x-3,146,6,57,INK)
	_box(n,x-2,147,3,55,wood)
	_box(n,x-2,151,1,47,light)
	_box(n,x-4,146,8,3,INK)
	_box(n,x-2,144,4,4,BRASS)
	_box(n,x-1,142,2,4,SUN)
	_box(n,x-25,151,31,4,INK)
	_box(n,x-24,152,29,1,BRASS)
	_box(n,x-22,154,19,24,INK)
	_box(n,x-21,154,17,23,flag)
	_box(n,x-20,155,15,1,gleam)
	_box(n,x-20,174,15,1,BRASS)
	for i in range(3):
		var tail := x-21+6*i
		_box(n,tail+wave,177,5,5+i%2*3,INK)
		_box(n,tail+wave+1,176,3,5+i%2*3,flag)
	if locked:
		for i in range(-2,3):
			_box(n,x-14+i*2,165+i*2,3,3,SUN)
			_box(n,x-14-i*2,165+i*2,3,3,SUN)
	else:
		_chevron(n,x-11,165,MINT)
	# Recessed sill and a short near-side bollard, never a full-screen veil.
	_box(n,x-2,204,5,94,SHADE)
	if locked:
		_box(n,x-1,203,3,95,Color("#70332ad9"))
		for y in range(205,296,11):
			_box(n,x-1,y,2,7,Color("#d6593ec9"))
			_box(n,x-2,y+6,4,2,Color("#e9ac6dbf"))
	else:
		for i in range(9):
			var y := 205+i*11
			_box(n,x-2,y,5,3,MINT if posmod(i+floori(t*8),5)==0 else Color("#85d5a492"))
		for y in [231,275]:
			_chevron(n,x-9,y,MINT)
	_box(n,x-9,299,21,4,SHADE)
	_box(n,x-5,289,10,13,INK)
	_box(n,x-4,290,8,10,wood)
	_box(n,x-3,291,2,9,light)
	_box(n,x-6,288,12,5,INK)
	_box(n,x-5,289,10,3,flag)
	_box(n,x-4,289,6,1,gleam)
