extends RefCounted

const Desktop := preload("res://desktop_quality.gd")
const Mobile := preload("res://mobile_quality.gd")
const MOBILE_SCALE := [0.61, 0.77, 0.92, 1.0]
const LABELS := ["Bajo", "Medio", "Alto", "Ultra"]
enum Field { ATLAS, SHADOW_RANGE, CASCADES, AMBIENT, LAMP_RANGE, MSAA, MIP_BIAS, LOD }
# Shadow atlas, range, cascades, ambient energy, lamp range, MSAA, mip bias,
# and pedestrian distances in metres (near, medium, draw limit).
const WINDOWS := [
	[1024, 42, 0, 0.52, 0, Viewport.MSAA_DISABLED, 0.65, Vector3(6, 18, 48)],
	[2048, 84, 1, 0.44, 44, Viewport.MSAA_2X, 0.0, Vector3(8, 24, 60)],
	[4096, 128, 2, 0.42, 84, Viewport.MSAA_4X, -0.30, Vector3(13, 36, 82)],
	[4096, 144, 2, 0.40, 104, Viewport.MSAA_8X, -0.45, Vector3(16, 42, 96)],
]
const WEB := [
	[0, 0, 0, 0.54, 0, Viewport.MSAA_DISABLED, 1.1, Vector3(4, 13, 39)],
	[1024, 48, 0, 0.48, 28, Viewport.MSAA_2X, 0.35, Vector3(6, 18, 50)],
	[2048, 72, 1, 0.44, 42, Viewport.MSAA_4X, -0.05, Vector3(9, 26, 62)],
	[4096, 96, 2, 0.44, 56, Viewport.MSAA_4X, -0.10, Vector3(12, 32, 74)],
]

const DEFAULT_PATH := "user://graphics.cfg"
const DEFAULT_LEVEL := 0
static var detected_desktop := -1
static var device := {}
var render_scale := 0.0 # zero follows the platform preset
var hardware_changed := false

static func inspect_device() -> Dictionary:
	var data := {"os":OS.get_name(),"renderer":RenderingServer.get_current_rendering_method()}
	if DisplayServer.get_name()=="headless":
		return data
	data.gpu = RenderingServer.get_video_adapter_name()
	data.vendor = RenderingServer.get_video_adapter_vendor()
	data.adapter_type = RenderingServer.get_video_adapter_type()
	data.api = RenderingServer.get_video_adapter_api_version()
	data.display = DisplayServer.screen_get_size()
	data.refresh = DisplayServer.screen_get_refresh_rate()
	data.threads = OS.get_processor_count()
	if OS.has_feature("web"):
		data.threads = int(JavaScriptBridge.eval("Number(navigator.hardwareConcurrency)||0"))
		data.ram_gib = float(JavaScriptBridge.eval("Number(navigator.deviceMemory)||0"))
	else:
		data.cpu = OS.get_processor_name()
		data.ram_gib = float(OS.get_memory_info().get("physical",0))/1073741824.
	# Allocated VRAM is not capacity. Godot does not expose the latter
	# or physical core count consistently on these backends.
	for key in ["threads","ram_gib","refresh"]:
		if data.get(key,0)<=0:
			data.erase(key)
	return data

func frame_target() -> float:
	var target := 60. if web or desktop_start<2 else 120.
	if Engine.max_fps>0:
		target = minf(target,Engine.max_fps)
	if DisplayServer.get_name()!="headless" and DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED:
		target = minf(target,device.get("refresh",target))
	return maxf(1.,target)

func save_scale(value: float) -> Error:
	render_scale = value
	var config := ConfigFile.new()
	config.load(config_path)
	config.set_value(section,"scale",value)
	return config.save(config_path)

static var session_level := -1
var config_path := DEFAULT_PATH
var level := DEFAULT_LEVEL
var web := OS.has_feature("web")
var touch_web := web and preload("res://touch_controls.gd").enabled()
var section := "web_touch" if touch_web else ("web" if web else "windows")
var desktop_auto := true
var desktop_start := DEFAULT_LEVEL
var mobile_auto := true
var mobile_economy := false
var mobile_start := 1
var mobile_ceiling := 3

func _init() -> void:
	if device.is_empty():
		device = inspect_device()
	if touch_web:
		var cores: int = device.get("threads",0)
		var ram: float = device.get("ram_gib",0.)
		mobile_start = Mobile.start_tier(cores, ram)
		mobile_ceiling = mobile_start if ram > 0.0 else 3
	else:
		if detected_desktop < 0:
			detected_desktop = _detect_desktop()
		desktop_start = detected_desktop

func _detect_desktop() -> int:
	if DisplayServer.get_name() == "headless":
		return DEFAULT_LEVEL
	var adapter: String = device.gpu
	var cores: int = device.get("threads",0)
	var ram: float = device.get("ram_gib",0.)
	if web and ("WebGL" in adapter or adapter.is_empty()):
		# Some browsers expose only a generic adapter through Godot. Try the
		# standard WebGL extension locally once; release the temporary context.
		var browser_gpu = JavaScriptBridge.eval("""(() => {
			try {
				const gl = document.createElement('canvas').getContext('webgl2');
				if (!gl) return '';
				const debug = gl.getExtension('WEBGL_debug_renderer_info');
				const name = debug ? gl.getParameter(debug.UNMASKED_RENDERER_WEBGL) : '';
				const lose = gl.getExtension('WEBGL_lose_context');
				if (lose) lose.loseContext();
				return name || '';
			} catch (_) { return ''; }
		})()""")
		if browser_gpu is String and not browser_gpu.is_empty():
			adapter = browser_gpu
	device.gpu = adapter
	var tier := Desktop.start_level(adapter,cores,ram)
	if device.adapter_type==RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		tier = mini(tier,1)
	if device.display.x*device.display.y>4200000:
		tier = maxi(0,tier-1)
	return tier

func is_auto() -> bool:
	return mobile_auto if touch_web else desktop_auto

func enable_auto() -> Error:
	if touch_web:
		mobile_auto = true
		mobile_economy = mobile_start == 0
		level = maxi(0,mobile_start - 1)
	else:
		desktop_auto = true
		level = desktop_start
	var config := ConfigFile.new()
	config.load(config_path)
	config.set_value(section,"quality",-1)
	session_level = -1
	return config.save(config_path)

func effective_label() -> String:
	return "Muy bajo" if touch_web and mobile_economy else LABELS[level]

func read_level() -> int:
	var config := ConfigFile.new()
	config.load(config_path)
	var scale_value = config.get_value(section,"scale",0.)
	render_scale = float(scale_value) if scale_value in [0.0,.7,.85,1.] else 0.
	if config_path==DEFAULT_PATH and DisplayServer.get_name()!="headless":
		var signature := hash([device.get("gpu"),device.get("cpu"),device.get("threads"),device.renderer,device.get("display")])
		var previous = config.get_value(section,"hardware",-1)
		hardware_changed = previous!=-1 and previous!=signature
		if previous!=signature:
			config.set_value(section,"hardware",signature)
			config.save(config_path)
	if config_path == DEFAULT_PATH and session_level >= 0:
		if touch_web:
			mobile_auto = false
		else:
			desktop_auto = false
		return session_level
	var fallback := maxi(0,mobile_start-1) if section == "web_touch" else desktop_start
	desktop_auto = true
	if section == "web_touch":
		mobile_auto = true
		mobile_economy = mobile_start == 0
	if config.has_section(section):
		var value = config.get_value(section, "quality", -1)
		if typeof(value) == TYPE_INT and value >= 0 and value < LABELS.size():
			if section == "web_touch":
				mobile_auto = false
				mobile_economy = false
			else:
				desktop_auto = false
			return value
	return fallback

func save_level() -> Error:
	if touch_web:
		mobile_auto = false
	else:
		desktop_auto = false
	var config := ConfigFile.new()
	config.load(config_path)
	config.set_value(section, "quality", level)
	var result := config.save(config_path)
	if config_path == DEFAULT_PATH:
		session_level = level if result != OK else -1
	return result

func apply(city, quality: int) -> void:
	level = clampi(quality, 0, LABELS.size()-1)
	var settings: Array = (WEB if web else WINDOWS)[level]
	var viewport: Viewport = city.get_viewport()
	viewport.msaa_3d = settings[Field.MSAA]
	if touch_web:
		viewport.scaling_3d_scale = 0.48 if mobile_economy else MOBILE_SCALE[level]
		viewport.msaa_3d = Viewport.MSAA_2X if level >= 2 else Viewport.MSAA_DISABLED
	if render_scale>0. or not touch_web:
		viewport.scaling_3d_scale = render_scale if render_scale>0. else 1.
	var advanced := not web and RenderingServer.get_current_rendering_method() == "forward_plus"
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if advanced and level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	city.environment.ssao_enabled = advanced and level >= 2
	city.environment.ssao_radius = 1.1
	city.environment.ssao_intensity = 1.6
	city.environment.set("ssao_detail", 0.65)
	city.environment.set("ssao_ao_channel_affect", 0.35)
	# SSIL was measured as costly at 1080p High on RX 6600; keep SSAO as the stable AO.
	city.environment.ssil_enabled = false
	city.environment.set("ssil_radius", 2.0)
	city.environment.set("ssil_intensity", 0.6)
	city.environment.set("ssil_sharpness", 0.6)
	city.environment.glow_enabled = advanced and level >= 1
	city.environment.set_glow_level(1, level >= 1)
	city.environment.set_glow_level(2, level >= 1)
	city.environment.set_glow_level(3, level >= 2)
	city.environment.glow_intensity = 0.24 if level >= 2 else 0.10
	city.environment.glow_strength = 0.78
	city.environment.glow_bloom = 0.02 if level >= 2 else 0.0
	city.environment.glow_hdr_threshold = 1.2
	city.environment.ambient_light_energy = settings[Field.AMBIENT]
	for lamp in city.lamps:
		lamp.visible = settings[Field.LAMP_RANGE] > 0
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = settings[Field.LAMP_RANGE]
		lamp.distance_fade_length = 6.0
		lamp.shadow_enabled = advanced and level >= 2 and settings[Field.LAMP_RANGE] > 0
	city.sun.shadow_enabled = settings[Field.ATLAS] > 0
	city.sun.shadow_bias = 0.035
	city.sun.shadow_normal_bias = 1.2
	city.sun.shadow_blur = 0.9 if level >= 2 else 0.45
	city.sun.directional_shadow_blend_splits = level >= 1
	if city.sun.shadow_enabled:
		RenderingServer.directional_shadow_atlas_set_size(settings[Field.ATLAS], false)
		city.sun.directional_shadow_max_distance = settings[Field.SHADOW_RANGE]
		city.sun.directional_shadow_mode = settings[Field.CASCADES]
	var crowd = city.get_node("Peatones")
	crowd.lod_distances = settings[Field.LOD]
	if touch_web and mobile_economy:
		crowd.lod_distances = Vector3(3.2,8.5,27.0)
	crowd.shared_material.set_shader_parameter("mip_bias", settings[Field.MIP_BIAS])
	var fine := not web and level >= 2 and OS.has_feature("windows")
	crowd.shared_material.set_shader_parameter("fine_detail", fine)
	var relief_path := "res://assets/peatones/relieve_hd.webp" if ResourceLoader.exists("res://assets/peatones/relieve_hd.webp") else "res://assets/peatones/relieve.webp"
	crowd.shared_material.set_shader_parameter("relief", load(relief_path) if fine else null)
	var has_pbr := ResourceLoader.exists("res://assets/peatones/atlas_normal.webp") and ResourceLoader.exists("res://assets/peatones/atlas_roughness.webp")
	crowd.shared_material.set_shader_parameter("use_pbr_maps", has_pbr and level >= 2)
	city.district.configure(city, level, advanced)
