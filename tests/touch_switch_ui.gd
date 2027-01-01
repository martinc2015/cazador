extends SceneTree

const Touch = preload("res://touch_controls.gd")
var failures := 0
var switches := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func tap(touch: Control, index: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	touch._input(event)

func run() -> void:
	var touch = Touch.new()
	root.add_child(touch)
	touch.change_requested.connect(func(): switches += 1)
	await process_frame
	for layout in [Vector2(720,640), Vector2(1280,720), Vector2(390,844)]:
		touch.size = layout
		touch.clear()
		var button: Rect2 = touch._switch_rect()
		check(button.position.x == 24 and is_equal_approx(button.end.y,layout.y-24) and button.end.x <= layout.x,"Button fits bottom left")
		var before := switches
		tap(touch, 0, Vector2(300,150), true)
		check(touch.look_id == 0,"Camera owns first finger")
		tap(touch, 1, button.get_center(), true)
		check(switches == before+1 and touch.look_id == 0,"Second finger switches without stealing camera")
		tap(touch, 1, button.get_center(), true)
		check(switches == before+1,"Held touch switches once")
		tap(touch, 1, button.get_center(), false)
		tap(touch, 0, Vector2(300,150), false)
		check(touch.look_id == -1 and touch.switch_id == -1,"Release clears both fingers")
		tap(touch, 2, button.get_center(), true)
		check(switches == before+2 and touch.look_id == -1,"Button never starts camera drag")
		tap(touch, 2, button.get_center(), false)
		touch.hide()
		tap(touch, 3, button.get_center(), true)
		check(switches == before+2,"Hidden control ignores touches")
		touch.show()
		paused = true
		tap(touch, 3, button.get_center(), true)
		check(switches == before+2,"Paused control ignores touches")
		paused = false
	touch.queue_free()
	await process_frame
	print("Touch selector: ", "OK" if failures == 0 else "FAILED")
	quit(1 if failures else 0)
