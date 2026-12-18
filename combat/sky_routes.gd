extends RefCounted
## One optional aerial finisher per real pursuit. It spends its own small
## meter cost, not the grounded skill's cooldown (spear can launch with K).
const COST := 14.0
const LAND_WINDOW := .36
const ART_WINDOW := .36
const ARTS := {
	"blade":{"name":"斜月坠","power":1.46,"reach":86.0,"lane":39.0,"break":27.0,"sweep":false,"fall":-605.0},
	"spear":{"name":"穿云落","power":1.40,"reach":115.0,"lane":23.0,"break":25.0,"sweep":false,"fall":-585.0},
	"heavy":{"name":"崩山坠","power":1.72,"reach":89.0,"lane":55.0,"break":39.0,"sweep":true,"fall":-675.0},
	"bow":{"name":"俯星击","power":1.36,"reach":108.0,"lane":44.0,"break":21.0,"sweep":false,"fall":-558.0},
}
