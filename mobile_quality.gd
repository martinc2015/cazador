extends RefCounted
## Tier 0 is economy. 1/2/3 are low/medium/high respectively.
const Desktop := preload("res://desktop_quality.gd")
const WARMUP := 4.0
const PROMOTION_HOLD := 45.0
const WINDOW := 3.0
var target := 60.
var ceiling := 3
var tier := 1
var warm := WARMUP
var seconds := 0.0
var frames := 0
var slow := 0
var weak_windows := 0
var strong_windows := 0

var promotion_hold := 0.0

# Unlike CPU threads and browser memory buckets, the active GPU model can
# distinguish phones with similar SoCs on paper but very different renderers.
static func gpu_class(gpu: String) -> int:
	if Desktop.is_software(gpu) or Desktop.matches(gpu, "ADRENO *[234][0-9]{2}\\b|MALI[- ]*(4[0-9]{2}|T[0-9]{3})\\b"):
		return 0
	if Desktop.matches(gpu, "ADRENO *(5[0-9]{2}|6[012][0-9])\\b|MALI[- ]*G(3[12]|5[127])\\b|POWERVR.*(GE8|GE9|ROGUE GE)"):
		return 1
	if Desktop.matches(gpu, "ADRENO *(7[345][0-9]|8[0-9]{2})\\b|IMMORTALIS[- ]*G(715|720|925)\\b|APPLE (A1[78]|M[1-9])\\b"):
		return 3
	if Desktop.matches(gpu, "ADRENO *(6[3456789][0-9]|7[012][0-9])\\b|MALI[- ]*G(6[0-9]{1,2}|7[0-9]{1,2})\\b|APPLE A1[456]\\b"):
		return 2
	return -1

static func limits(renderer: String, threads: int, ram: float, size := Vector2i.ZERO) -> Vector2i:
	var gpu := Desktop.gpu_name(renderer)
	if Desktop.is_software(gpu) or (ram > 0. and ram <= 2.) or (threads > 0 and threads <= 2):
		return Vector2i.ZERO
	var rank := gpu_class(gpu)
	var initial := rank if rank >= 0 else (2 if threads >= 6 and ram >= 4. else 1)
	var ceiling := clampi(rank + 1, 1, 3) if rank >= 0 else 2
	# No GPU evidence for High: never infer it from eight threads/eight GB.
	if rank < 3:
		ceiling = mini(ceiling, 2)
	if (ram > 0. and ram < 4.) or (threads > 0 and threads <= 4):
		ceiling = mini(ceiling, 1)
	elif ram > 0. and ram < 6.:
		ceiling = mini(ceiling, 2)
	initial = mini(initial, ceiling)
	if size.x * size.y > 3500000:
		initial = maxi(0, initial - 1)
	return Vector2i(initial, ceiling)

static func start_tier(threads: int, ram: float, renderer := "") -> int:
	return limits(renderer, threads, ram).x

func reset_window() -> void:
	seconds = 0.0
	frames = 0
	slow = 0

func update_frame(dt: float) -> bool:
	if not is_finite(dt) or dt <= 0.0:
		return false
	if dt >= 0.85:
		# Tab was likely hidden. Don't score a stall on first frame back.
		warm = WARMUP
		weak_windows = 0
		strong_windows = 0
		reset_window()
		return false
	promotion_hold = maxf(0., promotion_hold - dt)
	if warm > 0.0:
		warm -= dt
		return false
	seconds += dt
	frames += 1
	slow += int(dt > 1.8/target)
	if seconds < WINDOW:
		return false
	var fps := float(frames) / seconds
	var late := float(slow) / frames
	weak_windows = weak_windows + 1 if fps < target*.683 or late > 0.33 else 0
	strong_windows = strong_windows + 1 if fps >= target*.90 and late < 0.07 else 0
	reset_window()
	var previous := tier
	if tier > 0 and (weak_windows >= 2):
		tier -= 1
		promotion_hold = PROMOTION_HOLD
	elif tier < ceiling and strong_windows >= 5 and promotion_hold <= 0.:
		tier += 1
	if tier == previous:
		return false
	weak_windows = 0
	strong_windows = 0
	warm = 2.0
	return true
