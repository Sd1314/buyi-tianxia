extends RefCounted

const KEYMAP := {
	KEY_J:"attack", KEY_Z:"attack", KEY_SPACE:"jump",
	KEY_SHIFT:"dodge", KEY_L:"dodge", KEY_X:"dodge",
	KEY_K:"skill_a", KEY_U:"skill_b", KEY_I:"assist", KEY_O:"combo", KEY_Q:"parry", KEY_C:"parry",
	KEY_TAB:"swap", KEY_H:"heal", KEY_V:"item", KEY_E:"interact", KEY_ESCAPE:"pause", KEY_ENTER:"confirm",
	KEY_W:"north", KEY_UP:"north", KEY_S:"south", KEY_DOWN:"south",
	KEY_A:"west", KEY_LEFT:"west", KEY_D:"east", KEY_RIGHT:"east"
}
const PAD := {
	JOY_BUTTON_X:"attack", JOY_BUTTON_A:"jump", JOY_BUTTON_B:"skill_a", JOY_BUTTON_Y:"skill_b",
	JOY_BUTTON_LEFT_SHOULDER:"parry", JOY_BUTTON_RIGHT_SHOULDER:"assist",
	JOY_BUTTON_RIGHT_STICK:"combo", JOY_BUTTON_BACK:"swap", JOY_BUTTON_START:"pause",
	JOY_BUTTON_LEFT_STICK:"interact", JOY_BUTTON_DPAD_UP:"north", JOY_BUTTON_DPAD_DOWN:"south",
	JOY_BUTTON_DPAD_LEFT:"west", JOY_BUTTON_DPAD_RIGHT:"east"
}
const TRIGGERS := {JOY_AXIS_TRIGGER_RIGHT:"dodge", JOY_AXIS_TRIGGER_LEFT:"heal"}
const DIRECTIONS := ["north","south","west","east"]
const STICK_TRAVEL := 29.0
const STICK_NEUTRAL := 4.75
const STICK_RETURN := 3.75
const RIM_INNER := 19.0
const RIM_OUTER := 41.0
const ROLL_ACTIONS := ["attack","jump","dodge"]

var held: Dictionary = {}
var pressed: Dictionary = {}
var contacts: Dictionary = {}
var stick_index := -10
var stick := Vector2.ZERO
var stick_home := Vector2(85,280)
var pad_move := Vector2.ZERO
var touch_rects := {}
var last_device := "keyboard"
var _pad_axes := {}
# Re-arm the item only when this stick returns to neutral. This latch is
# deliberately independent of reset(): resuming while tilted must not spend.
var _item_tilt := {}
var _feedback_until := {}
var _origin := Vector2.ZERO
var _attack_axis := Vector2.ZERO
var _cancel_charge := false
var _rolled_dodge := {}

func _init() -> void:
	Input.joy_connection_changed.connect(_pad_connection)

func reset() -> void:
	held.clear()
	pressed.clear()
	contacts.clear()
	touch_rects.clear()
	_pad_axes.clear()
	_feedback_until.clear()
	pad_move = Vector2.ZERO
	stick_index = -10
	stick = Vector2.ZERO
	_attack_axis = Vector2.ZERO
	_cancel_charge = false
	_rolled_dodge.clear()

func _pad_connection(device: int, connected: bool) -> void:
	if connected: return
	var prefix := "j%d:" % device
	for action in held.keys():
		for source: String in held[action].keys():
			if source.begins_with(prefix): set_action(action,source,false)
		if not _down(action):
			pressed.erase(action)
			_feedback_until.erase(action)
	_pad_axes.erase(device)
	_item_tilt.erase(device)
	_refresh_pad()

func _down(action: String) -> bool:
	return not held.get(action,{}).is_empty()

func feedback(action: String) -> bool:
	# A quick tap can start and end between two render frames.
	return _down(action) or int(_feedback_until.get(action,0))>Time.get_ticks_msec()

func set_action(action: String, source: String, down: bool) -> void:
	var group: Dictionary = held.get(action,{})
	if down:
		if group.is_empty() and action not in DIRECTIONS:
			pressed[action] = true
			if action=="attack":
				_attack_axis = move_axis()
			_feedback_until[action] = Time.get_ticks_msec()+90
		group[source] = true
		held[action] = group
	else:
		group.erase(source)
		if group.is_empty(): held.erase(action)

func _refresh_pad() -> void:
	pad_move = Vector2.ZERO
	for v: Vector2 in _pad_axes.values():
		if v.length_squared()>pad_move.length_squared(): pad_move=v

func key_event(ev: InputEvent) -> void:
	if ev is InputEventKey:
		if ev.echo: return
		var code := int(ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode)
		if KEYMAP.has(code):
			set_action(KEYMAP[code],"k"+str(code),ev.pressed)
			if ev.pressed: last_device = "keyboard"
	elif ev is InputEventJoypadButton and PAD.has(ev.button_index):
		set_action(PAD[ev.button_index],"j%d:%d" % [ev.device,ev.button_index],ev.pressed)
		if ev.pressed: last_device = "pad"
	elif ev is InputEventJoypadMotion:
		if ev.axis==JOY_AXIS_RIGHT_Y:
			# Keep all four D-pad directions free for movement and R3 for
			# the team finisher. Only a deliberate upward flick spends an
			# item; re-arm on return, not when the 1 s cooldown expires.
			var source := "j%d:quick" % ev.device
			if ev.axis_value>=-.30:
				if _item_tilt.erase(ev.device): set_action("item",source,false)
			elif ev.axis_value<-.80 and not _item_tilt.has(ev.device):
				_item_tilt[ev.device] = true
				if not _down("combo"):
					set_action("item",source,true)
					last_device="pad"
		elif TRIGGERS.has(ev.axis):
			var action: String = TRIGGERS[ev.axis]
			var source := "j%d:t%d" % [ev.device,ev.axis]
			var was_down: bool = held.get(action,{}).has(source)
			# Hysteresis prevents analog noise near the trigger threshold from
			# consuming two dodge charges or two potions.
			var down: bool = ev.axis_value>(.32 if was_down else .60)
			if down!=was_down:
				set_action(action,source,down)
				if down: last_device="pad"
		elif ev.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
			var axis: Vector2 = _pad_axes.get(ev.device,Vector2.ZERO)
			axis[0 if ev.axis==JOY_AXIS_LEFT_X else 1] = ev.axis_value
			_pad_axes[ev.device] = axis
			_refresh_pad()
			if axis.length()>.25: last_device="pad"

func _release(index: int) -> bool:
	_rolled_dodge.erase(index)
	if index == stick_index:
		stick_index = -10
		stick = Vector2.ZERO
		return true
	if contacts.has(index):
		set_action(contacts[index],"t"+str(index),false)
		contacts.erase(index)
		return true
	return false

## A thumb on a visible arrow should not need a second drag to start.
## A thumb elsewhere still gets an anchored floating stick. No time filtering:
## reversing or releasing takes effect at the very next simulation sample.
func _stick_at(p: Vector2) -> void:
	var v := p-_origin
	var distance := v.length()
	if distance <= (STICK_NEUTRAL if stick==Vector2.ZERO else STICK_RETURN):
		stick = Vector2.ZERO
		return
	# The contact is a lane control, not a mouse. Reject the small inward arc
	# of a thumb moving horizontally; blend the minor axis back for diagonals.
	var minor := 1 if absf(v.x)>=absf(v.y) else 0
	var tilt := absf(v[minor]/v[1-minor])
	v[minor] *= smoothstep(.18,.36,tilt)
	var amount := clampf((distance-STICK_RETURN)/(STICK_TRAVEL-STICK_RETURN),.14,1.)
	stick = v.normalized()*amount

## Exact button bounds win. Forgive the narrow seam between two large
## actions, but never extend a heal, skill, assist or pause activation area.
func _button_at(p: Vector2) -> String:
	for action in touch_rects:
		if touch_rects[action].has_point(p): return action
	var best := ""
	var distance := INF
	for action in ROLL_ACTIONS:
		var r: Rect2 = touch_rects.get(action,Rect2())
		if not r.has_area() or not r.grow(4).has_point(p): continue
		var d := p.distance_squared_to(r.get_center())
		if d<distance:
			distance=d
			best=action
	return best

func _roll(index: int, p: Vector2) -> void:
	var prior: String=contacts[index]
	if prior not in ROLL_ACTIONS: return
	var next := _button_at(p)
	if next==prior or next not in ROLL_ACTIONS: return
	# Attack -> up to evade / inward to jump. No diagonal jump -> evade
	# shortcuts and no repeat dodge on a shake of the same finger.
	if prior!="attack" and next!="attack": return
	var target: Rect2=touch_rects[next]
	if not target.grow(-10 if next=="dodge" else -8).has_point(p): return
	var source := "t"+str(index)
	set_action(prior,source,false)
	if prior=="attack" and not _down("attack"):
		_cancel_charge = true
		pressed.erase("attack")
		_feedback_until.erase("attack")
	contacts[index] = next
	if next=="dodge":
		# The thumb left attack even when this pointer already spent its
		# dodge. Don't keep building an invisible charge in that case.
		if _rolled_dodge.has(index): return
		_rolled_dodge[index]=true
	set_action(next,source,true)

func screen_event(index: int, p: Vector2, state: int, joystick_area: Rect2) -> bool:
	if state == 0: return _release(index)
	if state == 2:
		if index == stick_index:
			_stick_at(p)
			return true
		if not contacts.has(index): return false
		_roll(index,p)
		return true
	# Some mobile runtimes reuse the index after a missed cancel.
	_release(index)
	var act := _button_at(p)
	if not act.is_empty():
		contacts[index] = act
		if act=="dodge": _rolled_dodge[index]=true
		set_action(act,"t"+str(index),true)
		last_device = "touch" if index>=0 else "keyboard"
		return true
	if joystick_area.has_point(p) and stick_index == -10:
		stick_index = index
		var anchor := Vector2(562 if joystick_area.position.x>320 else 77,283)
		var r := p.distance_to(anchor)
		_origin = anchor if r>=RIM_INNER and r<=RIM_OUTER else p
		# Keep the visual knob clear of screen edges without changing delta.
		stick_home = _origin.clamp(Vector2(45,244),Vector2(595,315))
		_stick_at(p)
		last_device = "touch" if index>=0 else "keyboard"
		return true
	return false

func move_axis() -> Vector2:
	var digital := Vector2(float(_down("east"))-float(_down("west")),float(_down("south"))-float(_down("north")))
	if digital.length_squared()>0: return digital.limit_length()
	if stick.length()>.11: return stick
	if pad_move.length()>.23: return pad_move.limit_length()
	return Vector2.ZERO

func sample() -> Dictionary:
	var move := move_axis()
	var holding := _down("attack")
	var out := {"x":move.x,"y":move.y,"attack":holding,"attack_held":holding}
	# A release and re-press in the same render interval is still a new strike.
	if pressed.get("attack",false):
		out.attack_pressed = true
		out.attack_axis = _attack_axis
	if _cancel_charge:
		out.cancel_charge = true
		_cancel_charge = false
	out.merge(pressed,true)
	pressed.clear()
	return out
