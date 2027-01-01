extends Control

const Touch := preload("res://touch_controls.gd")

func _ready() -> void:
	_prepare_display()
	call_deferred("_start_game")

func _prepare_display() -> void:
	get_window().title = "Cazador"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if OS.has_feature("web") and Touch.enabled():
		Engine.max_fps = 60
		get_window().content_scale_size = Vector2i(720, 640)
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND

const SESSION := "res://game_session.tscn"
var pending: Array[String] = []
var entering := false

func _prefetch(quality: int) -> void:
	# Web mounts the district only after Jugar. Native decoding can overlap
	# menu input and scene creation. No scene tree work on worker threads.
	if OS.has_feature("web") or DisplayServer.get_name()=="headless":
		return
	var ram_bytes := OS.get_memory_info().get("physical",0) as int
	var paths: Array[String] = ["res://assets/peatones/atlas.webp",
		"res://assets/peatones/atlas_normal.webp", "res://assets/peatones/atlas_roughness.webp",
		"res://shooter/people/walk.res","res://shooter/mineral.res",
		"res://shooter/asphalt_diff.jpg","res://shooter/asphalt_nor_gl.jpg",
		"res://shooter/asphalt_rough.jpg","res://shooter/wall_normal.png",
		"res://shooter/wall_roughness.png"]
	if quality>=2 and OS.has_feature("windows"):
		paths.append("res://assets/peatones/relieve_hd.webp")
	for lod in ["cerca","medio","lejos"]:
		for i in 40:
			paths.append("res://shooter/people/humano_%02d_%s.res"%[i,lod])
	if ram_bytes>0 and ram_bytes<=8589934592:
		paths = ["res://assets/peatones/atlas.webp"]
	for path in paths:
		if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path)==OK:
			pending.append(path)

func _exit_tree():
	# Release the loader tickets after the scene acquires its own references.
	# A static callable survives the menu being removed by change_scene.
	if not pending.is_empty():
		if not entering:
			_release(pending)
		else:
			get_tree().scene_changed.connect(_release.bind(pending),CONNECT_ONE_SHOT)

static func _release(paths: Array[String]):
	for path in paths:
		ResourceLoader.load_threaded_get(path)
	paths.clear()

func _start_game() -> bool:
	if OS.has_feature("web"):
		var browser := JavaScriptBridge.get_interface("window")
		if Touch.enabled():
			browser.call("cazandoMusic", "start")
		if not ResourceLoader.exists("res://shooter/people/humano_00_cerca.res"):
			var state: Variant = browser.call("cazandoDistrict", "play")
			while state == "loading":
				await get_tree().process_frame
				state = browser.call("cazandoDistrict", "state")
			if state != "ready" or not ProjectSettings.load_resource_pack("/tmp/cazador-district.pck", false):
				browser.call("cazandoMusic", "stop")
				browser.call("cazandoDistrict", "error")
				return false
	entering = true
	var error := get_tree().change_scene_to_file(SESSION)
	if error != OK:
		entering = false
		push_error("No se pudo abrir el distrito: %s" % error_string(error))
		return false
	return true
