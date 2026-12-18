extends RefCounted
## The coauthored form rows are immutable; a fighter has a transient confirm
## only for their own currently committed second or third basic attack.
const WEAPONS := ["blade","spear","heavy","bow"]
const WINDOW := .34
static var rows := {}

static func data(weapon: String) -> Dictionary:
	if weapon not in WEAPONS: return {}
	if rows.has(weapon): return rows[weapon]
	var path := "res://combat/forms/"+weapon+".gd"
	if not ResourceLoader.exists(path): return {}
	var source := load(path) as Script
	if source == null: return {}
	var row: Variant = source.get_script_constant_map().get("DATA",{})
	if row is Dictionary and row.has_all(["name","power","delay","recovery","launcher"]):
		rows[weapon]=row
		return row
	return {}
