extends RefCounted
## Keep the fight in frame. A light step and hit recoil should move a fighter,
## not drag the floor and all his opponents through the viewport.
const VIEW_W := 640.0
const LEAD_LEFT := 185.0
const LEAD_RIGHT := 309.0
const CHASE := 11.5

static func advance(previous: float, hero: float, stage_width: float, dt: float) -> float:
	var limit := maxf(0.0,stage_width-VIEW_W)
	var current := clampf(previous,0.0,limit)
	var in_view := hero-current
	if in_view>=LEAD_LEFT and in_view<=LEAD_RIGHT:
		return current
	var desired := clampf(hero-(LEAD_LEFT if in_view<LEAD_LEFT else LEAD_RIGHT),0.0,limit)
	return lerpf(current,desired,1.0-exp(-CHASE*clampf(dt,0.0,0.06)))

## A single directed kick and return; no per-frame noise. Overlapping contacts
## select the strongest active response instead of adding shake for a crowd.
static func with_contact(base: float, stage_width: float, contacts: Array) -> float:
	var offset := 0.0
	var magnitude := 0.0
	for ev: Dictionary in contacts:
		if ev.get("type","")!="hit" or ev.get("source","")!="hero":
			continue
		var age := float(ev.get("age",1.0))
		if age<0.0 or age>=.11: continue
		var weapon := str(ev.get("weapon",""))
		var strength := 0.0
		match str(ev.get("impact","")):
			"execute": strength = 3.0
			"break","slam": strength = 2.5
			"heavy","launch": strength = 2.0
			"light":
				if weapon=="heavy" and int(ev.get("combo",0))>=3: strength = 1.0
		if weapon=="bow" and ev.get("action","")=="attack":
			strength = minf(strength,1.0)
		var u := age/.11
		var pulse := strength*(1.0-u)*(1.0-u)
		if pulse>magnitude:
			magnitude = pulse
			offset = pulse*signf(float(ev.get("face",1)))
	return roundf(clampf(base+offset,0.0,maxf(0.0,stage_width-VIEW_W)))
