extends RefCounted
## Fits the existing heading; guide and counter prompts have priority in fight_ui.
## Gold = cleared, ivory/vermillion = here, hollow = not yet cleared. Never infer
## completion from the scene index: the two Anping routes can be taken either way.
const Acts = preload("res://systems/arcade_acts.gd")
const World = preload("res://world/catalog.gd")
const INK := Color("#221f19")
const PAPER := Color("#fff0cf")
const GOLD := Color("#edc07d")
const BRONZE := Color("#a78e68")
const SEAL := Color("#943e2e")
const ORDINAL := ["","第一关","第二关","第三关","第四关","第五关","第六关","第七关"]

# Only cache immutable scene metadata. The save's live cleared list is read
# every draw, including a chapter replay or a switch between save slots.
static var _cards := {}

static func _card(id: String) -> Dictionary:
	if not _cards.has(id):
		var no := Acts.number_for(id)
		_cards[id] = {} if no == 0 else {
			"label":ORDINAL[no],"name":Acts.title_for(id),"ids":World.main_ids(no-1)
		}
	return _cards[id]

static func render(n, area: Rect2, id: String, title: String, cleared: Array) -> void:
	var card := _card(id)
	if card.is_empty() or area.size.x < 350 or area.size.y < 23:
		n.centered(Rect2(area.position+Vector2(0,1.5),area.size),title,17,PAPER)
		return
	var x := roundi(area.position.x)
	var y := roundi(area.get_center().y)
	# A stepped seal, not an actionable button. The three zones stay fixed
	# while the title, roster, current scene or completion state changes.
	n.block(Rect2(x+1,y-10,45,20),SEAL)
	n.block(Rect2(x,y-8,47,16),SEAL)
	n.centered(Rect2(x,y-12,47,24),card.label,13,PAPER)
	n.centered(Rect2(x+51,y-12,58,24),card.name,13,GOLD)
	n.block(Rect2(x+113,y-6,1,12),BRONZE)
	n.centered(Rect2(x+118,y-11,area.size.x-213,24),title,17,PAPER)

	var ids: Array = card.ids
	var first := roundi(area.end.x)-46-7*(ids.size()-1)
	n.block(Rect2(first,y,14*(ids.size()-1),1),BRONZE)
	for i in ids.size():
		var at := first + i*14
		if ids[i] == id or (ids[i]=="p2" and id in ["p2ridge","p2ford","p2store"]):
			n.block(Rect2(at-5,y-2,11,5),PAPER)
			n.block(Rect2(at-3,y-4,7,9),PAPER)
			n.block(Rect2(at-1,y-6,3,13),PAPER)
			n.block(Rect2(at-2,y-2,5,5),SEAL)
		else:
			var done: bool = ids[i] in cleared
			n.block(Rect2(at-3,y-3,7,7),GOLD if done else BRONZE)
			if not done: n.block(Rect2(at-2,y-2,5,5),INK)
