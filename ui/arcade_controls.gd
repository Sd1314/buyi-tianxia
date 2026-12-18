extends RefCounted
## 横屏街机控件。所有视觉状态共用同一份触区，不按文案长度排版。
## The action cluster and the movement thumb are mirrored, not the pause key.
const NORMAL := {
	"attack": Rect2(555,275,68,68), "jump": Rect2(486,284,62,62),
	"dodge": Rect2(563,209,60,60), "parry": Rect2(425,290,54,54),
	"skill_a": Rect2(430,225,54,58), "skill_b": Rect2(492,214,62,62),
	"interact": Rect2(13,150,60,46), "heal": Rect2(78,150,56,46),
	"swap": Rect2(13,100,55,45), "assist": Rect2(73,100,53,45),
	"combo": Rect2(131,100,61,45), "pause": Rect2(576,7,54,49)
}
const LARGE := {
	"attack": Rect2(557,276,72,72), "jump": Rect2(481,278,70,70),
	"dodge": Rect2(561,202,68,68), "parry": Rect2(409,281,66,66),
	"skill_a": Rect2(410,205,67,68), "skill_b": Rect2(484,202,70,70),
	"interact": Rect2(10,148,74,52), "heal": Rect2(89,148,68,52),
	"swap": Rect2(10,93,58,51), "assist": Rect2(72,93,58,51),
	"combo": Rect2(134,93,62,51), "pause": Rect2(566,5,65,54)
}
const BADGES := {
	"attack": ["J","X"], "jump": ["空格","A"], "dodge": ["L","RT"],
	"parry": ["Q","LB"], "skill_a": ["K","B"], "skill_b": ["U","Y"],
	"assist": ["I","RB"], "heal": ["H","LT"], "swap": ["Tab","Back"],
	"interact": ["E","L3"], "combo": ["O","R3"], "pause": ["Esc","Start"],
	"item": ["V","R↑"]
}
const PRIMARY := ["attack","jump","dodge"]
const SMALL := ["interact","heal","swap","assist","combo","pause","item"]
const FILL := Color("#181a1bc4")
const PAPER := Color("#ffeecd")
const GOLD := Color("#ffcd7e")
const TEAL := Color("#9feae0")

static func layout(player: Dictionary, settings: Dictionary, reserve_name := "", quick_item: Dictionary = {}) -> Dictionary:
	var boxes: Dictionary = (LARGE if settings.get("touch_large",false) else NORMAL).duplicate()
	if str(player.get("alt_weapon","")).is_empty(): boxes.erase("swap")
	if int(player.get("pots",0)) <= 0: boxes.erase("heal")
	if str(player.get("assist_name","")).is_empty() and reserve_name.is_empty(): boxes.erase("assist")
	if float(player.get("bond",0)) < 99.9: boxes.erase("combo")
	# A satchel shortcut never replaces medicine or a companion. Its bottom
	# edge stays above y=202, where the floating stick starts accepting taps.
	if int(quick_item.get("count",0))>0 and not str(quick_item.get("name","")).is_empty():
		boxes.item = Rect2(165,148,64,52) if settings.get("touch_large",false) else Rect2(142,150,58,50)
	if settings.get("left_hand",false):
		for action in boxes:
			if action == "pause": continue
			var r: Rect2 = boxes[action]
			r.position.x = 640.0-r.end.x
			boxes[action] = r
	return boxes

static func render(n, controller, p: Dictionary, battle, settings: Dictionary, guide, props: Array, visible := true, quick_item: Dictionary = {}, device_near := false, form_name := "", sky := false, bridge := "", air_focus := "") -> void:
	controller.touch_rects = layout(p,settings,str(battle.reserve_name),quick_item)
	if not visible: return
	var near := false
	var pos := Vector2(p.x,p.y)
	for prop in props:
		if prop.get("kind","") == "chest" and not prop.get("opened",false) and pos.distance_to(Vector2(prop.x,prop.y))<49.0:
			near = true
			break
	var jump_chain := float(p.get("jump_window",0.0))>0.0
	var air := float(p.get("z",0.0))>0.0 or float(p.get("vz",0.0))>0.0
	var air_hits := int(p.get("air_combo",0))
	var charge := float(p.get("charge",0.0))
	var confirm: float = battle.normal_link_progress() if settings.get("guide",true) and battle.has_method("normal_link_progress") and not air and charge<=0.0 else 0.0
	var energy := float(p.get("energy",0))
	var burst := energy>=99.9 and float(p.get("skill_b_cd",0))<=0.0
	var names := {
		"attack": "普攻", "jump": "追跳" if jump_chain else "跳跃", "dodge": "闪避",
		"skill_a": form_name if form_name!="" else str(p.get("skill_a","武技")), "skill_b": ("落地绝技" if bridge=="landing" else "接绝技") if bridge!="" else ("必杀" if burst else str(p.get("skill_b","绝技"))),
		"parry": "弹反", "swap": "换武", "pause": "暂停", "combo": "合击",
		"heal": "药 ×%d" % int(p.get("pots",0)), "assist": "援护", "interact": "拾取" if near else ("机关" if device_near else "交互"),
		"item": str(quick_item.get("name",""))
	}
	if air:
		names.attack = "追斩" if air_hits==0 else ("砸落" if air_hits==1 else "普攻")
	elif charge>0:
		names.attack = "重击" if charge>=.99 else "蓄力"
	elif confirm>0.0:
		names.attack = "续击"
	var device: String = controller.last_device
	for id: String in controller.touch_rects:
		var rect: Rect2 = controller.touch_rects[id]
		var cost := float(p.get(id+"_cost",0.0)) if id.begins_with("skill_") else 0.0
		var cd := float(p.get(("pot" if id=="heal" else id)+"_cd",0.0))
		if id=="skill_a" and sky: 
			cost=14.0
			cd=0.0
		if id=="item": cd=float(quick_item.get("cool",p.get("arsenal_cd",0.0)))
		if id=="dodge" and int(p.get("dodges",0))>0: cd=0.0
		var dim := cd>0.0 or energy<cost or (air and (id=="jump" or (id=="attack" and air_hits>=2)))
		var key := str(BADGES[id][1 if device=="pad" else 0]) if device!="touch" else ""
		var status := ""
		if cd>0: status = "%.1f" % maxf(.1,cd)
		elif id=="item": status = "×%d" % int(quick_item.count)
		elif cost>0: status = "满气" if burst and id=="skill_b" else "%d气" % int(cost)
		elif id=="dodge": status = "●".repeat(clampi(int(p.get("dodges",0)),0,2))
		var detail := key if status.is_empty() else (status if key.is_empty() else key+" "+status)
		var lit: bool = (id==air_focus and not dim) or id==guide.focus or id=="combo" or (id=="interact" and (near or device_near)) or (id=="jump" and jump_chain) or (id=="skill_a" and form_name!="") or (id=="skill_b" and (burst or bridge!="")) or (id=="attack" and air and air_hits<2)
		var down: bool = controller.feedback(id)
		_button(n,rect,id,names[id],detail,down,lit,dim,charge if id=="attack" else 0.0,confirm if id=="attack" else 0.0)
		if id==guide.focus: guide.render_focus(n,rect)
	_joystick(n,controller,guide)

static func _button(n, rect: Rect2, id: String, title: String, detail: String, down: bool, lit: bool, dim: bool, charge: float, confirm := 0.0) -> void:
	var primary := id in PRIMARY
	var compact := id in SMALL
	var r := rect.grow(-3 if primary else (-4 if compact else -5))
	var edge := Color("#d6b885aa")
	var ink := PAPER
	var fill := FILL
	match id:
		"attack":
			fill = Color("#963f29df")
			edge = Color("#ffb073")
		"jump":
			fill = Color("#205158d6")
			edge = Color("#91d6ce")
		"dodge":
			fill = Color("#41362dca")
			edge = Color("#e6be84dc")
		"item":
			fill = Color("#17433bdb")
			edge = TEAL
	if dim:
		fill = Color("#171817a8")
		ink = Color("#d0c3a9b5")
		edge = Color("#aa9e826b")
	if lit:
		fill = Color("#80501be0")
		edge = Color("#ffdc84")
		ink = Color("#fff3ca")
	if down:
		fill = Color("#df994dec")
		edge = Color("#fff0af")
		ink = Color("#22180e")
	if primary:
		var center := r.get_center()
		var radius := r.size.x*0.5
		n.draw_circle(center+Vector2(0,2),radius,Color("#0a090966"))
		n.draw_circle(center,radius,fill)
		n.draw_arc(center,radius,0,TAU,32,edge,2 if lit or down else 1.4)
		n.draw_arc(center,radius-3.5,PI*1.16,PI*1.84,16,Color(edge,.64),1.1)
		if charge>0: n.draw_arc(center,radius+2,-PI*.5,TAU*charge-PI*.5,32,GOLD,3)
		if confirm>0.0: n.draw_arc(center,radius+1.5,-PI*.5,TAU*confirm-PI*.5,32,TEAL,2.5)
	else:
		var cut := 5.0 if compact else 9.0
		var x := r.position.x
		var y := r.position.y
		var right := r.end.x
		var low := r.end.y
		var poly := PackedVector2Array([Vector2(x+cut,y),Vector2(right,y),Vector2(right,low-cut),Vector2(right-cut,low),Vector2(x,low),Vector2(x,y+cut)])
		n.draw_colored_polygon(poly,fill)
		poly.append(poly[0])
		n.draw_polyline(poly,edge,2 if lit or down else 1)
	var size := (19 if id=="attack" else 16) if primary else (13 if compact else 14)
	while size>10 and n.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>r.size.x-4: size-=1
	var title_box := r
	if not detail.is_empty(): title_box.size.y-=13
	n.centered(title_box,title,size,ink)
	if not detail.is_empty():
		var foot := Rect2(r.position.x,r.get_center().y+4.0,r.size.x,14)
		var small := 10
		if n.font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,small).x>foot.size.x-3: small=9
		n.centered(foot,detail,small,ink if down else (GOLD if lit else Color("#ebd7b5dc")))

static func _joystick(n, controller, guide) -> void:
	var center: Vector2 = controller.stick_home if controller.stick_index!=-10 else n.fixed_stick()
	var axis: Vector2 = controller.stick if controller.stick_index!=-10 else controller.move_axis()
	var rim := TEAL if guide.focus=="move" else Color("#d6ba8fb3")
	n.draw_circle(center,38,Color("#14131277"))
	n.draw_arc(center,37,0,TAU,32,rim,1.4)
	for i in range(4):
		var d := Vector2.from_angle(i*PI*.5)
		var s := d.orthogonal()
		var tip := center+d*33.0
		var active := axis.dot(d)>.12
		n.draw_polyline(PackedVector2Array([tip-d*5.0-s*4.0,tip,tip-d*5.0+s*4.0]),TEAL if active else rim,2.5 if active else 1.8)
	if axis.length_squared()>.01:
		var angle := axis.angle()
		n.draw_arc(center,37.0,angle-.27,angle+.27,10,TEAL,2.6)
	var knob := center+axis*23.0
	n.draw_circle(knob,15,Color("#543a26ae"))
	n.draw_circle(knob,12,Color("#e1bd84c4") if axis.length_squared()>.01 else Color("#c8a16c8f"))
	n.draw_arc(knob,14,0,TAU,24,rim,1.5)
	if guide.focus=="move":
		guide.render_focus(n,Rect2(center-Vector2(44,44),Vector2(88,88)))
