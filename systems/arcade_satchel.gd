extends RefCounted
## A save-local satchel, separate from the original medicine pouch.
## Each encounter receipt is stable across retry, reload and chapter select.
const ORDER := ["heal","rage","frost","flame","ward"]
const CAP := 3
const STOCK := {"heal":9,"rage":10,"frost":12,"flame":12,"ward":11}

static func amount(s: Dictionary, id: String) -> int:
	var bag: Variant = s.get("arsenal_items",{})
	if not bag is Dictionary or id not in ORDER: return 0
	var count: Variant = bag.get(id,0)
	return clampi(int(count),0,CAP) if count is int or count is float else 0

static func add(s: Dictionary, id: String, count: int = 1) -> bool:
	if id not in ORDER or count<=0 or amount(s,id)>=CAP: return false
	if not s.get("arsenal_items") is Dictionary: s.arsenal_items={}
	s.arsenal_items[id]=mini(CAP,amount(s,id)+count)
	return true

static func buy(s: Dictionary, id: String) -> bool:
	if not STOCK.has(id) or int(s.get("coin",0))<STOCK[id] or not add(s,id): return false
	s.coin=int(s.coin)-int(STOCK[id])
	return true

static func spend(s: Dictionary, id: String) -> bool:
	var current := amount(s,id)
	if current<=0: return false
	s.arsenal_items[id]=current-1
	return true

static func selected(s: Dictionary) -> String:
	var id := str(s.get("arsenal_quick",""))
	if amount(s,id)>0: return id
	for entry in ORDER:
		if amount(s,entry)>0: return entry
	return ""

static func choose(s: Dictionary, id: String) -> bool:
	if amount(s,id)<=0: return false
	s.arsenal_quick=id
	return true

static func claimed(s: Dictionary,key: String) -> bool:
	return s.get("arsenal_claimed") is Dictionary and s.arsenal_claimed.get(key,false)==true

static func mark(s: Dictionary,key: String) -> void:
	if key.is_empty(): return
	if not s.get("arsenal_claimed") is Dictionary: s.arsenal_claimed={}
	s.arsenal_claimed[key]=true
