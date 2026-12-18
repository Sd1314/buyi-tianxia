extends RefCounted
## Only the stage copy for this trip receives this exchange. Never infer a
## route from lifetime clears or notes: both roads can be crossed on replay.
const Liu := preload("res://systems/liu_route.gd")

static func prepare(stage: Dictionary, state: Dictionary) -> void:
	var id := str(stage.get("id",""))
	if id not in [Liu.CELLAR,"p3"]: return
	var route := str(state.get(Liu.ROUTE,""))
	if route not in [Liu.RIDGE,Liu.FORD]: return
	var table: Dictionary = stage.get("liu_lines",{})
	var before: Array = table.get(route,[]).duplicate(true)
	if id=="p3" and state.get(Liu.VISIT,false)==true:
		before.append_array(table.get(Liu.CELLAR,[]))
	if before.is_empty(): return
	var opening: Array = stage.get("opening",[])
	if opening.slice(0,before.size())==before: return
	stage.opening = before+opening
