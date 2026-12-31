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

func _start_game() -> bool:
	if OS.has_feature("web"):
		var browser := JavaScriptBridge.get_interface("window")
		if Touch.enabled():
			browser.call("cazandoMusic", "start")
		if not ResourceLoader.exists("res://assets/peatones/humano_00_cerca.res"):
			var state: Variant = browser.call("cazandoDistrict", "play")
			while state == "loading":
				await get_tree().process_frame
				state = browser.call("cazandoDistrict", "state")
			if state != "ready" or not ProjectSettings.load_resource_pack("/tmp/cazador-district.pck", false):
				browser.call("cazandoMusic", "stop")
				browser.call("cazandoDistrict", "error")
				return false
	var error := get_tree().change_scene_to_file("res://game_session.tscn")
	if error != OK:
		push_error("No se pudo abrir el distrito: %s" % error_string(error))
		return false
	return true
