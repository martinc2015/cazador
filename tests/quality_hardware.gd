extends SceneTree
## Run independently of gameplay: godot --headless --script tests/quality_hardware.gd
const G := preload("res://graphics.gd")
const D := preload("res://desktop_quality.gd")
const M := preload("res://mobile_quality.gd")

func _initialize() -> void:
	quit(0 if verify() else 1)

static func check(results: Array, ok: bool, label: String) -> void:
	results.append(ok)
	if not ok:
		push_error("Auto gráfico: " + label)

static func verify() -> bool:
	var results := []
	for row in [
		["ANGLE (AMD, AMD Radeon RX 6600 XT Direct3D11)", 8, 8., 2],
		["NVIDIA GeForce RTX 4060", 12, 8., 2], ["NVIDIA GeForce RTX 5090", 16, 32., 3],
		["NVIDIA GeForce RTX 5090 Laptop GPU", 16, 32., 2], ["Intel(R) Arc(TM) B580 Graphics", 12, 16., 2], ["Intel(R) Arc(TM) A770 Graphics", 12, 16., 2],
		["NVIDIA GeForce GTX 1650", 8, 8., 1], ["AMD Radeon(TM) 780M Graphics", 12, 16., 1],
		["Intel(R) Arc(TM) 140V GPU", 8, 16., 1], ["Intel(R) UHD Graphics 620", 16, 32., 0],
		["WebKit WebGL", 16, 32., 0], ["Apple GPU", 8, 16., 0], ["AMD Radeon Graphics", 16, 32., 0],
		["RTX 4060", 4, 16., 1], ["RTX 4060", 12, 4., 0], ["RTX 4060", 0, 0., 2]
	]:
		check(results, D.start_level(row[0], row[1], row[2]) == row[3], "PC: %s / %s hilos / %s GiB" % [row[0],row[1],row[2]])
	for gpu in ["ANGLE (Google, Vulkan: SwiftShader Device)", "llvmpipe (LLVM 18)", "Microsoft Basic Render Driver"]:
		check(results, D.limits(gpu, 32, 64.) == Vector2i.ZERO and M.limits(gpu, 8, 8.) == Vector2i.ZERO, "software: " + gpu)
	check(results, D.limits("WebGL",12,16.).y == 1, "GPU oculta no sube a Alto")
	check(results, D.limits("NVIDIA RTX 4090",16,32.,Vector2i.ZERO,RenderingDevice.DEVICE_TYPE_CPU) == Vector2i.ZERO, "backend de CPU")
	check(results, D.limits("Apple M4 Pro",12,24.,Vector2i.ZERO,RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU).x == 2, "memoria unificada no equivale a básica")
	check(results, D.limits("Vendor",12,16.,Vector2i.ZERO,RenderingDevice.DEVICE_TYPE_DISCRETE_GPU) == Vector2i(0,2), "dedicada sin modelo sube sólo por rendimiento")
	check(results, D.limits("RTX 4060",12,16.,Vector2i(1120,630)).x == 2 and D.limits("RTX 4060",12,16.,Vector2i(3840,2160)).x == 1, "presupuesto de ventana y 4K")
	for row in [
		["Adreno (TM) 740",8,8.,3], ["ANGLE (Qualcomm, Adreno (TM) 840, OpenGL ES)",8,8.,3],
		["Mali-G57 MC2",8,8.,1], ["Adreno (TM) 610",8,8.,1], ["Mali-G610 MC6",8,8.,2],
		["Immortalis-G720 MC12",8,8.,3], ["Adreno 740",8,4.,2], ["Adreno 740",8,2.,0],
		["Adreno 740",8,0.,3], ["Apple A17 Pro GPU",6,0.,3], ["Apple GPU",0,0.,1],
		["",8,8.,2], ["WebGL",4,4.,1], ["Mali-400 MP",8,8.,0]
	]:
		check(results, M.start_tier(row[1], row[2], row[0]) == row[3], "móvil: %s / %s hilos / %s GiB" % [row[0],row[1],row[2]])
	check(results, M.limits("Apple GPU",8,8.).y == 2 and M.limits("Mali-G57",8,8.).y == 2, "sin ascenso a Alto por RAM e hilos")
	check(results, M.limits("Adreno 740",8,8.,Vector2i(1440,3200)) == Vector2i(2,3), "carga inicial móvil QHD")
	var desktop := D.new()
	var tier := 1
	for i in 1900:
		tier += desktop.step(1./60., tier, 1)
	check(results, tier == 1, "techo de escritorio aun con cuadros rápidos")
	for i in 320:
		tier += desktop.step(1./30., tier, 1)
	check(results, tier == 0, "caída sostenida en escritorio")
	for i in 1200:
		tier += desktop.step(1./60., tier, 1)
	check(results, tier == 0, "enfriamiento de escritorio")
	for i in 2400:
		tier += desktop.step(1./60., tier, 1)
	check(results, tier == 1, "recuperación de escritorio")
	var mobile := M.new()
	mobile.tier = 3
	for i in 320:
		mobile.update_frame(1./30.)
	check(results, mobile.tier == 2, "caída sostenida en móvil")
	for i in 1200:
		mobile.update_frame(1./60.)
	check(results, mobile.tier == 2, "no rebote inmediato en móvil")
	mobile.update_frame(5.)
	check(results, mobile.tier == 2 and mobile.warm == M.WARMUP, "pestaña suspendida no es un cuadro lento")
	for i in 2000:
		mobile.update_frame(1./60.)
	check(results, mobile.tier == 3, "recuperación estable móvil")
	var settings := G.new()
	settings.config_path = "user://auto-hardware-%s.cfg" % OS.get_process_id()
	for touch in [false, true]:
		settings.touch_web = touch
		settings.section = "web_touch" if touch else "windows"
		settings.level = 3
		check(results, settings.save_level() == OK and settings.save_scale(.85) == OK, "elección manual guardada")
		check(results, settings.read_level() == 3 and not settings.is_auto() and is_equal_approx(settings.render_scale,.85), "manual y escala no pisados")
		check(results, settings.enable_auto() == OK and settings.is_auto() and settings.read_level() == settings.level, "Auto reversible")
	DirAccess.remove_absolute(settings.config_path)
	print("AUTO HARDWARE: %d/%d" % [results.count(true), results.size()])
	return not results.has(false)
