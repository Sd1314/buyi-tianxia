extends RefCounted

## A short, isolated practice bout. No chapter IDs, story triggers, rewards,
## drops or writes to Profile. Each entry gets its own mutable encounter data.
static func stage() -> Dictionary:
	return {
		"id":"arc_practice", "title":"连招演练 · 校场试锋",
		"chapter":0, "theme":"fort", "solo":true, "objective":"clear",
		"width":1040, "start":205, "start_y":255, "exit":0,
		"triggers":[0, 424, 656],
		"waves":[
			# Within one standing cut. No armour; survives four lights and
			# both airborne follow-ups, so the last slam visibly lands.
			[{"id":"bandit","name":"陪练 · 接招","x":260,"y":255,"hp":123}],
			# Both opponents are inside the full-gauge art at the gate,
			# and survive its first hit but not its shock wave.
			[{"id":"bandit","x":485,"y":241,"hp":56},
			 {"id":"scout","x":524,"y":271,"hp":58}],
			# Finish by applying the sequence under pressure: one guard,
			# one soft target. No time limit or walk to a distant exit.
			[{"id":"bandit","x":716,"y":264,"hp":90},
			 {"id":"brute","x":793,"y":246,"hp":108}]
		]
	}

## Only pass a transient battle profile here, not a save slot. Replace rather
## than mutate equipment arrays that could be shared with the character sheet.
static func tune(profile: Dictionary) -> void:
	profile.merge({
		"level":1, "difficulty":1, "max_hp":180, "defense":0.18,
		"attack":16.0, "atk_bonus":0.0, "energy":72, "pots":2,
		"weapons":["blade","spear"], "companion":"", "reserve":"",
		"forge":{}, "mastery":{}, "nodes":{}, "break_mult":1.0, "speed_mult":1.0
	}, true)
