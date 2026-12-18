extends RefCounted
## A short, passive hand-off between story beats, not another results screen.
## The caller owns the timer, the current scene and all navigation.
const DURATION := 1.50
# Deliberately clear of the story buttons and either handedness of the fight pad.
const MAP_RECT := Rect2(454,42,108,50)
const GOLD := Color("#efc07b")
const IVORY := Color("#fff1cf")
const BRONZE := Color("#896e49")

static func render(n, from_title: String, next_title: String, result: Dictionary, remaining: float, go_map: Callable) -> void:
	if remaining <= 0.0: return
	var progress := clampf(1.0 - remaining / DURATION, 0.0, 1.0)
	# Keep the field and its actors in view. Only the ink strip carries type.
	n.block(Rect2(0,27,640,82),Color("#130f0a69"))
	n.block(Rect2(0,30,640,74),Color("#181914f4"))
	n.block(Rect2(0,30,640,1),BRONZE)
	n.block(Rect2(0,103,640,1),BRONZE)

	# Vermilion seal and two readouts from the same evaluation as the full recap.
	var grade := str(result.get("grade","B"))
	n.block(Rect2(55,42,50,50),Color("#943a2a"))
	n.draw_rect(Rect2(57,44,46,46),Color("#ffc886"),false,1.0)
	n.centered(Rect2(56,41,48,49),grade,33,GOLD if grade in ["A","S"] else IVORY)
	n.label(118,62,_title(from_title,"本关告捷"),15,IVORY,133)
	n.label(118,84,"%d 分  ·  %d 连" % [int(result.get("score",0)),int(result.get("chain",0))],13,GOLD,133)

	# Stepped pixel arrow; keep positions stable for a whole glance on mobile.
	for step in range(4):
		n.block(Rect2(250+step*3,56+step*3,4,4),GOLD)
		n.block(Rect2(250+step*3,74-step*3,4,4),GOLD)
	n.label(279,57,"自动进入下一关",13,GOLD,166)
	n.label(278,87,_title(next_title,"下一关"),20,IVORY,166)
	n.but(MAP_RECT,"回行军图",go_map,go_map.is_valid())

	# The marker travels without scrolling a word or moving the hit target.
	var run := roundi(progress*507.0)
	n.block(Rect2(55,101,507,2),BRONZE)
	if run > 0: n.block(Rect2(55,101,run,2),GOLD)
	n.block(Rect2(52+run,100,6,4),IVORY)
	n.block(Rect2(54+run,98,2,8),IVORY)

static func _title(text: String, fallback: String) -> String:
	if text.is_empty(): return fallback
	# Current stage titles are 2–8 characters. Reserve space for future additions.
	return text if text.length() <= 8 else text.left(7) + "…"
