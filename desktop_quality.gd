extends RefCounted
## Conservative initial classification of the active rendering adapter. No
## network or hardware identifier is stored or sent. Unknown/hidden = low.
var seconds := 0.0
var frames := 0
var weak_windows := 0
var warm := 4.0
var target := 60.
var strong_windows := 0
var late := 0
var last_fps := 0.
var last_ms := 0.
var promotion_hold := 0.

static func matches(text: String, pattern: String) -> bool:
	var regex := RegEx.new()
	return regex.compile(pattern) == OK and regex.search(text) != null

static func gpu_name(renderer: String) -> String:
	return renderer.to_upper().replace("(R)", "").replace("(TM)", "").replace("™", "")

static func is_software(gpu: String) -> bool:
	return matches(gpu, "SWIFTSHADER|LLVMPIPE|SOFTPIPE|LAVAPIPE|SWRAST|SOFTWARE|BASIC RENDER|MICROSOFT BASIC|VIRTUALBOX|VMWARE|SVGA3D|VIRGL|WARP( RASTERIZER)?\\b")

# -1 means the model did not identify a class; a vendor or API name isn't a benchmark.
static func gpu_class(gpu: String) -> int:
	if is_software(gpu):
		return 0
	var laptop := matches(gpu, "LAPTOP|MAX-Q|MOBILE")
	if matches(gpu, "RTX *([45]0[89]0|5070 TI)\\b|RX *(7900|9070 XT)\\b") and not laptop:
		return 3
	if matches(gpu, "RTX *(20[789]0|[345]0[6789]0)\\b|RX *([67][6789]00|90[67]0)(?![0-9])|ARC *(B5[78]0|A7[57]0)\\b|APPLE M[1-9] *(PRO|MAX|ULTRA)\\b"):
		return 2
	if matches(gpu, "RTX *[2-5]0[456789]0\\b|GTX *(9[678]0|10[5678]0|16[567]0)\\b|RX *([45][56789]0|5[567]00|6[45]00)(?![0-9])|ARC *([AB][357][0-9]0|1[34]0[VT])|RADEON.*(680M|760M|780M|8[089]0M)|IRIS *XE|APPLE M[1-9]\\b"):
		return 1
	if matches(gpu, "INTEL.*(UHD|HD GRAPHICS|GMA)|GEFORCE *(GT |MX)|RADEON *(R[2457] |VEGA [1-9]\\b)"):
		return 0
	return -1

# x = initial preset, y = highest automatic preset. Manual never uses these limits.
static func limits(renderer: String, threads: int, ram_gib: float, size := Vector2i.ZERO, adapter_type := -1) -> Vector2i:
	var gpu := gpu_name(renderer)
	if adapter_type == RenderingDevice.DEVICE_TYPE_CPU or is_software(gpu):
		return Vector2i.ZERO
	var rank := gpu_class(gpu)
	var ceiling := clampi(rank + 1, 1, 3)
	var initial := maxi(0, rank)
	# A confirmed discrete device with an unlisted model can earn Alto
	# after sustained good windows. A masked vendor name alone cannot.
	if rank < 0 and adapter_type == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		ceiling = 2
	if adapter_type == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU and not matches(gpu, "APPLE M[1-9] *(PRO|MAX|ULTRA)"):
		initial = mini(initial, 1)
		ceiling = mini(ceiling, 2)
	if (threads > 0 and threads <= 2) or (ram_gib > 0. and ram_gib <= 4.):
		return Vector2i.ZERO
	if (threads > 0 and threads < 6) or (ram_gib > 0. and ram_gib < 8.):
		ceiling = mini(ceiling, 1)
	# Ultra is opt-in through the menu or requires positive headroom in Auto.
	if rank < 3 or threads < 8 or ram_gib < 16.:
		ceiling = mini(ceiling, 2)
	initial = mini(initial, ceiling)
	if size.x * size.y > 4200000:
		initial = maxi(0, initial - 1)
	return Vector2i(initial, ceiling)

static func start_level(renderer: String, threads: int, ram_gib: float) -> int:
	return limits(renderer, threads, ram_gib).x

# Two slow windows or five clean windows. Ignore pauses and avoid repeatedly
# testing a tier that just failed. Measurements are wall-clock, not physics dt.
func step(dt: float, current := 1, ceiling := 3) -> int:
	if not is_finite(dt) or dt <= 0.:
		return 0
	if dt >= .85:
		seconds = 0.
		frames = 0
		late = 0
		weak_windows = 0
		strong_windows = 0
		warm = 4.
		return 0
	promotion_hold = maxf(0.,promotion_hold-dt)
	if warm>0.:
		warm -= dt
		return 0
	seconds += dt
	frames += 1
	late += int(dt>1.55/target)
	if seconds<3.:
		return 0
	last_fps = frames/seconds
	last_ms = 1000./last_fps
	var ratio := float(late)/frames
	seconds = 0.
	frames = 0
	late = 0
	weak_windows = weak_windows+1 if last_fps<target*.74 or ratio>.28 else 0
	strong_windows = strong_windows+1 if last_fps>=target*.965 and ratio<.04 else 0
	var down := current > 0 and weak_windows >= 2
	var up := current < ceiling and strong_windows >= 5 and promotion_hold <= 0.
	if not down and not up:
		return 0
	var delta := -1 if down else 1
	if delta<0:
		promotion_hold = 55.
	weak_windows = 0
	strong_windows = 0
	warm = 4.
	return delta

func should_reduce(dt: float) -> bool:
	return step(dt)<0
