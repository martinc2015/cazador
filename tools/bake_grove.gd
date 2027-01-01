extends SceneTree
# Offline cache for the fixed-seed district foliage.
func _initialize():
	var start := Time.get_ticks_usec()
	var grove := preload("res://shooter/grove.gd").new().build()
	print("grove ms ",(Time.get_ticks_usec()-start)/1000.)
	var error := ResourceSaver.save(grove,"res://shooter/grove_mesh.res",ResourceSaver.FLAG_COMPRESS)
	quit(error)
