extends RefCounted
## Score is a parallel view of the combat facts. It never grants a reward,
## affects a narrative choice, or prevents advancing from an easy-mode run.
static func score(stats: Dictionary, elapsed: float, health_ratio: float, planned: float) -> Dictionary:
	var hits := maxi(0,int(stats.get("max_chain",0)))
	var crowd := mini(1200,int(stats.get("kills",0))*90)
	var chain := mini(1000,hits*30)
	var technique := mini(500,65*int(stats.get("parries",0))+55*int(stats.get("perfect",0))+35*int(stats.get("breaks",0))+55*int(stats.get("air_hits",0)))
	var pace := roundi(550.0*clampf(1.1-elapsed/maxf(planned,22.0)*.55,0,.8))
	var clean := roundi(300.0*clampf(health_ratio,0,1))
	var retries := maxi(0,int(stats.get("revives",0)))
	var score_ := maxi(0,crowd+chain+technique+pace+clean-min(400,retries*120))
	var grade := "B"
	if score_>=1950 and hits>=7 and retries==0: grade="S"
	elif score_>=1150: grade="A"
	elif score_<660: grade="C"
	return {"score":score_,"grade":grade,"chain":hits,"time":elapsed,
		"crowd":crowd,"chain_score":chain,"technique":technique,"pace":pace,"clean":clean,
		"parries":int(stats.get("parries",0)),"perfect":int(stats.get("perfect",0)),"breaks":int(stats.get("breaks",0))}

static func record(state: Dictionary, stage: String, evaluation: Dictionary) -> bool:
	if not state.get("arcade_best") is Dictionary: state.arcade_best = {}
	var key := "%s:%d" % [stage,clampi(int(state.get("difficulty",1)),0,2)]
	var before: Dictionary = state.arcade_best.get(key,{})
	if int(evaluation.score)<=int(before.get("score",-1)): return false
	state.arcade_best[key] = {"score":evaluation.score,"grade":evaluation.grade,"chain":evaluation.chain}
	return true
