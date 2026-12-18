extends SceneTree
# Run from the game root:
# godot --headless --path . --script res://art/environment/src/check_fields.gd
# Passes real draw calls into Godot's headless canvas. Not a physical screen test.
const Art := preload("res://art/fields.gd")
var seen := 0
var test_node: Node2D
var brush = Art.new()
var data: Array = []
func _initialize() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://world/levels.json"))
	test_node = Node2D.new()
	root.add_child(test_node)
	test_node.draw.connect(frame)
	test_node.queue_redraw()
	watchdog.call_deferred()

func watchdog() -> void:
	for i in range(4): await process_frame
	if seen != data.size()*3+2:
		push_error("没有触发完整的 Canvas 渲染回调")
		quit(1)

func frame() -> void:
	assert(data.size() == 55)
	assert(brush._props.get_size() == Vector2(896,160))
	assert(brush._fx.get_size() == Vector2(512,384))
	assert(brush._markers.size() == 12)
	var types := {}
	var seen_panorama := {}
	for kit in Art.THEMES:
		var screens := [Vector2(640,208),Vector2(1280,208),Vector2(1920,202),Vector2(1024,174),Vector2(1024,80)]
		var layers: Array = brush._plates(kit)
		for k in range(5):
			assert(layers[k].get_size() == screens[k],str(kit,k,layers[k].get_size()))
		assert(brush._cache.size() <= 3)
	for level in data:
		assert(level.theme in Art.THEMES)
		assert(level.id in Art.VIEWS)
		assert(level.id in brush._weather)
		for prop in level.props:
			assert(prop.kind in Art.OBJECTS)
			types[prop.kind]=true
			if prop.kind == "chest" and seen % 2 == 1: prop.opened = true
		for fraction in [0.0, 0.5, 1.0]:
			brush.render(test_node, (level.width-640.0)*fraction, level.theme, float(seen)*0.311, level.width, level.id, level.props)
			if level.id in Art.LIU_ROUTES:
				assert(brush._liu_marks.get_size() == Vector2(768,486))
				assert(brush._liu_last == level.id)
				var key: int = brush._liu_plate.get_instance_id()
				assert(seen_panorama.get(level.id,key) == key)
				seen_panorama[level.id] = key
				# The river, two winch towers and cellar door are unique landmarks.
				# Their strip must never wrap to the beginning before the stage exit.
				assert(roundi((level.width-640.0)*Art.LIU_SCROLL)+640 <= brush._liu_plate.get_width())
				assert(brush._liu_plate.get_height() == 202)
			seen+=1
	assert(seen_panorama.size() == 3)
	for theme in ["camp","village"]:
		brush.render(test_node, 90.0,theme,0.0,1040,"title",[])
		seen+=1
	assert(brush._liu_plate == null and brush._liu_marks == null)
	print("ENV PASS: %d canvases, %d stages, %d scenery sets, %d kinds, 60 base plates + 3 panoramas + 1 moving landmark atlas." % [seen,data.size(),Art.THEMES.size(),types.size()])
	quit()
