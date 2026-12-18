extends SceneTree
# Run from game root: godot --headless --path . --script res://art/environment/src/check_six.gd
# Inspects actual remade widths, imported PNG coverage and real headless draw calls.
# Not a device screenshot or physical GPU benchmark.
const DB := preload("res://world/catalog.gd")
const Art := preload("res://art/fields.gd")
var brush := Art.new()
var layer := Node2D.new()

func _initialize() -> void:
	root.add_child(layer)
	layer.draw.connect(check)
	layer.queue_redraw()
	timeout.call_deferred()

func timeout() -> void:
	for i in range(8): await process_frame
	push_error("Six scenic checks did not finish")
	quit(1)

func check() -> void:
	var db := DB.new()
	var pixels := Image.new()
	assert(pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(Art.DIR+"six_marks.png")) == OK)
	assert(pixels.get_size() == Vector2i(1152,448))
	var content := {}
	var seen := 0
	for id in Art.SIX_MARKS:
		var level: Dictionary = db.levels[id]
		assert(level.chapter > 0)
		var spec: Array = Art.SIX_MARKS[id]
		var motif := int(spec[0])
		assert(motif+1 == int(level.chapter))
		var cx := roundi((level.width-640.0)*float(spec[1]))
		assert(cx>=0 and cx<=level.width-640.0)
		brush.render(layer,cx,level.theme,1.6,level.width,id,level.props)
		assert(brush._six_marks.get_size() == Vector2(1152,448))
		seen += 1
		if content.has(motif): continue
		var left := (motif%3)*384
		var top := floori(motif/3.0)*224
		var count := 0
		for y in range(68,185):
			for x in range(left,left+384):
				if pixels.get_pixel(x,top+y).a>.8: count+=1
		assert(count>=7800,"Landmark hidden behind the top HUD or road: %d, coverage %d" % [motif,count])
		content[motif] = count
	assert(content.size()==6)
	for id in ["p1","p2","p2ridge","p2store","p2ford","p3"]:
		var level: Dictionary = db.levels[id]
		brush.render(layer,0,level.theme,0,level.width,id,level.props)
		assert(brush._six_marks==null)
	print("SIX SCENERY PASS: %d maps, six motifs (alpha > .8 at y=68–184): "%seen,content)
	quit()
