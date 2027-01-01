extends SceneTree
## Independent of gameplay: verify cover bytes, UI ownership and configuration.
func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func run() -> void:
	change_scene_to_file("res://start_menu.tscn")
	await scene_changed
	await process_frame
	var menu := current_scene
	var cover := menu.find_child("ImagenPortada", true, false) as TextureRect
	var play := menu.find_child("Jugar", true, false) as Button
	var settings := menu.find_child("Configuración", true, false) as Button
	if not check(cover != null and cover.texture != null, "Falta la textura de portada"):
		return
	if not check(play != null and settings != null and not play.disabled and not settings.disabled, "Menú incompleto"):
		return
	var source := Image.new()
	if not check(source.load_webp_from_buffer(FileAccess.get_file_as_bytes(menu.COVER_PATH)) == OK, "No existe el WebP original"):
		return
	var displayed := cover.texture.get_image()
	source.convert(Image.FORMAT_RGBA8)
	displayed.convert(Image.FORMAT_RGBA8)
	if not check(source.get_size() == displayed.get_size() and source.get_data() == displayed.get_data(), "Se alteró la portada"):
		return
	settings.pressed.emit()
	if not check(play.disabled and settings.disabled and menu.options.visible, "Configuración no desactiva portada"):
		return
	menu.options.close()
	if not check(not play.disabled and not settings.disabled and not menu.options.visible, "No vuelve al menú"):
		return
	print("PORTADA WEBP, PIXELES Y CONFIGURACION: OK")
	quit()
