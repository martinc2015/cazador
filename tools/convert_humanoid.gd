extends SceneTree
## Offline conversion: GLB STYLE FABRIC OUTPUT (fabric -1 reads authored UV2).
const Converter = preload("res://tools/humanoid_converter.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3 or not args[1].is_valid_int() or not args[2].is_valid_int():
		printerr("usage: <glb> <style 0..39> <fabric 0..6, -1 for authored UV2> [output directory]")
		quit(1)
		return
	var output := args[3] if args.size() > 3 else "user://generated"
	var result := Converter.new().convert(args[0], int(args[1]), int(args[2]), output)
	if not result.ok:
		printerr(result.error)
	quit(0 if result.ok else 1)
