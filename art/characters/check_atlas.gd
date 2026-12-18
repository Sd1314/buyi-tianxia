extends SceneTree
## Run manually: godot --headless --path . --script res://art/characters/check_atlas.gd
const Actors = preload("res://art/actors.gd")
class Proof extends Node2D:
	var wardrobe = Actors.new()
	var number:int=0
	var status:int=0
	func verify_arcade() -> void:
		for arm in ["blade","spear","heavy","bow"]:
			var key:String = wardrobe.resolve("hero",{"weapon":arm})
			var parts:Dictionary = wardrobe._index[key]
			for pose in Actors.IMPACT:
				var action:String = str(pose)
				var call_name := "attack" if action.begins_with("attack") else action
				if action.begins_with("air_attack"): call_name = "air_attack"
				if action=="flourish": call_name = "skill_b"
				var args:Dictionary = {"weapon":arm,"combo":int(action.right(1)),"air_combo":int(action.right(1)),
					"arcade":action=="flourish","wind_max":.072,"pose_len":.24}
				var hit:int = Actors.IMPACT[action]
				assert(parts.has(action) and parts[action].size()>hit)
				assert(wardrobe.frame_data("hero",call_name,.071,args) == parts[action][hit-1])
				assert(wardrobe.frame_data("hero",call_name,.072,args) == parts[action][hit])
				assert(wardrobe.frame_data("hero",call_name,.24,args) == parts[action].back())
				for facing in [-1,1]:
					wardrobe.render(self,Vector2(220,220),"hero",call_name,.072,facing,args)
			var ascent := {"weapon":arm,"z":58,"pose_len":.54,"jump_time":.27}
			var descent := {"weapon":arm,"z":24,"pose_len":.12,"jump_time":.42}
			assert(wardrobe.frame_data("hero","jump",.27,ascent) == parts.jump[3])
			assert(wardrobe.frame_data("hero","jump",0,descent) == parts.jump[5])
			assert(wardrobe.frame_data("hero","land",0,descent) == parts.land[0])
		for key in wardrobe._index:
			var parts:Dictionary = wardrobe._index[key]
			if not parts.has("collapse"): continue
			assert(wardrobe.frame_data(key,"dead",.28,{"z":0}) == parts.land[0])
			assert(wardrobe.frame_data(key,"launched",.07,{"z":42,"slam":true}) == parts.launched[-2])
			assert(wardrobe.frame_data(key,"land",.15,{"pose_len":.17}) == parts.land[-1])
			for move in Actors.TELEGRAPH:
				var group:String = Actors.TELEGRAPH[move]
				if not parts.has("tell_"+group): continue
				var args:Dictionary = {"action":move,"wind":.1,"wind_max":1.0}
				assert(wardrobe.frame_data(key,"wind",.9,args) == parts["tell_"+group][-1])
				assert(wardrobe.frame_data(key,"attack",0,args) == parts["release_"+group][0])
		status=1
	func _draw() -> void:
		status=-1 # If a debug assertion exits this call, quit with a failure.
		var atlas:Dictionary = wardrobe._index
		assert(atlas.has("hero"))
		for key in atlas:
			var meta:Dictionary = atlas[key]
			assert(meta.has("idle"))
			for kind in meta:
				if typeof(meta[kind]) != TYPE_ARRAY: continue
				for data in meta[kind]:
					var sheet:Texture2D = wardrobe._page(str(data[0]))
					assert(sheet != null, "Missing " + str(data[0]))
					assert(data[1]>=0 and data[2]>=0 and data[3]>0 and data[4]>0)
					assert(data[1]+data[3]<=sheet.get_width() and data[2]+data[4]<=sheet.get_height(),str([key,kind,data]))
					if kind!="portraits":
						assert(data[6]+data[4] <= 2.01, "anchor" + str([key,kind,data]))
					number += 1
			for dir in [-1,1]:
				for test in ["idle","run","attack","charge","heavy","dodge","hit","down","parry","skill_a","skill_b","assist","combo","wind","broken","dead","jump","air_attack","launched","land"]:
					wardrobe.render(self, Vector2(120,150),str(key),test,.25,dir,{"combo":4,"flash":.03,"wind":.1,"wind_max":.8,"z":42 if test in ["jump","air_attack","launched"] else 0})
			for mood in ["default","fierce","sad"]:
				wardrobe.portrait(self,Rect2(100,10,130,96),str(key),mood)
		verify_arcade()
		if status>0: print("CAST_ATLAS_OK  rigs=",atlas.size()," frames checked including aliases=",number," pages=",wardrobe._pages.size()," combat timings checked")
	func _process(_dt:float)->void:
		if status!=0: get_tree().quit(0 if status>0 else 1)
func _initialize()->void:
	root.add_child(Proof.new())
