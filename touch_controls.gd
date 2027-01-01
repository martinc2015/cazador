extends Control
## The city auto-walks on touch devices; one finger owns the camera until release.
var look_delta := Vector2.ZERO
var look_id := -1
var learned := false
var switch_id := -1
var menu_id := -1
var show_menu_button := false
signal change_requested
signal menu_requested
static func enabled() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches && navigator.maxTouchPoints > 0"))
	return OS.has_feature("android") or OS.has_feature("ios")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(clear)
	visibility_changed.connect(clear)

func clear() -> void:
	look_id = -1
	switch_id = -1
	menu_id = -1
	look_delta = Vector2.ZERO
	queue_redraw()

func _switch_rect() -> Rect2:
	return Rect2(Vector2(24, maxf(0.0, size.y-104)), Vector2(218,80))

# The appearance is small; a larger transparent target is easier to tap.
func _menu_rect() -> Rect2:
	return Rect2(Vector2(maxf(0.0, size.x - 104.0), 12.0), Vector2(92.0, 92.0))

func take_look() -> Vector2:
	var d := look_delta
	look_delta = Vector2.ZERO
	return d

func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			if event.index == menu_id:
				menu_id = -1
				queue_redraw()
				get_viewport().set_input_as_handled()
				if not event.canceled and show_menu_button and _menu_rect().has_point(event.position):
					menu_requested.emit()
				return
			if event.index == switch_id:
				switch_id = -1
				queue_redraw()
			if event.index == look_id:
				look_id = -1
		elif show_menu_button and _menu_rect().has_point(event.position):
			if menu_id == -1 and event.index != look_id and event.index != switch_id:
				menu_id = event.index
				queue_redraw()
		elif _switch_rect().has_point(event.position):
			if switch_id == -1:
				switch_id = event.index
				change_requested.emit()
				queue_redraw()
		elif look_id == -1 and event.index != switch_id and event.index != menu_id:
			look_id = event.index
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == look_id:
			look_delta += event.relative * (720.0 / maxf(480.0, size.x))
			if not learned:
				learned = true
				queue_redraw()
		get_viewport().set_input_as_handled()

func _draw() -> void:
	if show_menu_button:
		_draw_menu_button()
	var rect := _switch_rect()
	var button_style := StyleBoxFlat.new()
	button_style.bg_color = Color("#81562de8") if switch_id != -1 else Color("#101820e8")
	button_style.border_color = Color("#ffba61")
	button_style.set_border_width_all(2)
	button_style.set_corner_radius_all(12)
	draw_style_box(button_style, rect)
	var font := ThemeDB.fallback_font
	var caption := "Cambiar arma"
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	draw_string(font, rect.position + Vector2((rect.size.x-width)*0.5,47), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#ffdfa7"))
	if not learned:
		var hint := "Arrastrá para mirar"
		var origin := Vector2(20, 53)
		draw_string_outline(font, origin, hint, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22, 6, Color("#172330"))
		draw_string(font, origin, hint, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22, Color.WHITE)

func _draw_menu_button() -> void:
	var center := _menu_rect().get_center()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#172330d9") if menu_id != -1 else Color("#10182099")
	style.border_color = Color("#d3e5e9aa")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	draw_style_box(style, Rect2(center - Vector2(29.0, 29.0), Vector2(58.0, 58.0)))
	# Simple return arrow, with an outline that remains legible over light backgrounds.
	var tip := center + Vector2(-14.0, 0.0)
	var tail := center + Vector2(14.0, 0.0)
	var points := PackedVector2Array([center + Vector2(-3.0, -11.0), tip, center + Vector2(-3.0, 11.0)])
	draw_polyline(points, Color("#101820"), 6.0, true)
	draw_line(tip, tail, Color("#101820"), 6.0, true)
	draw_polyline(points, Color("#f0f6f7"), 3.0, true)
	draw_line(tip, tail, Color("#f0f6f7"), 3.0, true)
