extends SceneTree

var failures: Array[String] = []

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pixel/manifest.json"))
	if not (data is Dictionary) or not data.has("assets") or not (data.assets is Array):
		push_error("Invalid pixel manifest")
		quit(1)
		return
	var seen: Dictionary = {}
	var paths: Dictionary = {}
	var expected := ["PLAYER-01","PLAYER-02","PLAYER-03","NESSA","PORTRAIT-NESSA","IVO","PORTRAIT-IVO","TAMSIN","PORTRAIT-TAMSIN","ANIK","PORTRAIT-ANIK","LEDA","PORTRAIT-LEDA","STREET-TILES","OFFICE-TILES","BUS-SHELTER","BUS-TIMETABLE","BUS-TIMETABLE-ANOMALY","BUS-ORDINARY","BUS-ANOMALOUS","BUS-REFLECTION","TICKET-TRAY","SEAT-BAG","OFFICE-DOOR","OFFICE-DESK","OFFICE-CHAIR","OFFICE-CABINET","OFFICE-PRINTER","OFFICE-HERBS","OFFICE-MUG","OFFICE-FORM"]
	for asset in data.assets:
		var id: String = asset.id
		var path: String = asset.path
		check(not seen.has(id), "Duplicate asset ID " + id)
		check(not paths.has(path), "Duplicate asset path " + path)
		seen[id] = true
		paths[path] = true
		check(path.begins_with("res://assets/pixel/") and path.ends_with(".svg"), "Asset path " + path)
		var texture := ResourceLoader.load(path) as Texture2D
		if texture == null:
			check(false, "Cannot load " + path)
			continue
		var w: int = int(asset.width)
		var h: int = int(asset.height)
		check(texture.get_size() == Vector2(w,h), "Dimensions " + id)
		var img := texture.get_image()
		if img == null or img.is_empty():
			check(false, "Empty image " + id)
			continue
		if img.is_compressed():
			check(img.decompress() == OK, "Decompression " + id)
		img.convert(Image.FORMAT_RGBA8)
		var visible := false
		var clear := false
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var alpha := img.get_pixel(x,y).a
				visible = visible or alpha > 0.0
				clear = clear or alpha == 0.0
		check(visible, "Invisible asset " + id)
		if asset.kind != "tile_atlas":
			check(clear, "Expected transparency " + id)
		var regions: Dictionary = {}
		for region in asset.get("regions", []):
			var a: Array = region.rect
			var bounds := Rect2i(int(a[0]),int(a[1]),int(a[2]),int(a[3]))
			check(not regions.has(region.id), "Duplicate region " + id)
			regions[region.id] = bounds
			check(bounds.has_area() and Rect2i(0,0,w,h).encloses(bounds), "Region bounds " + id)
			if asset.kind == "tile_atlas":
				check(bounds.size == Vector2i(16,16) and bounds.position.x % 16 == 0 and bounds.position.y % 16 == 0, "Tile grid " + id)
		if asset.kind == "character_sheet":
			check(w == 48 and h == 96 and int(asset.frame_width) == 16 and int(asset.frame_height) == 24, "Character dimensions " + id)
			check(regions.size() == 12, "Frame count " + id)
			if img.get_size() != Vector2i(48,96):
				continue
			var facing := ["down","left","right","up"]
			for row in range(4):
				check(int(asset.rows[facing[row]]) == row, "Facing row " + id)
				var unique: Array[PackedByteArray] = []
				for col in range(3):
					var rect := Rect2i(col*16,row*24,16,24)
					check(regions.get(facing[row] + "_" + str(col)) == rect, "Frame region " + id)
					var frame := img.get_region(rect)
					check(frame.get_used_rect().has_area(), "Empty frame " + id)
					var bytes := frame.get_data()
					check(not unique.has(bytes), "Duplicate frame " + id)
					unique.append(bytes)
		if asset.kind == "portrait":
			check(w == 96 and h == 96, "Portrait dimensions " + id)
	for id in expected:
		check(seen.has(id), "Missing ID " + id)
	check(seen.size() == expected.size(), "Unexpected asset count")
	print("Pixel asset validation: ", seen.size(), " assets; ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)
