class_name FrameStats
extends RefCounted
## Frame and tick times for playtest builds (PAT-PRF-06): ring buffers of the last 18 000
## frames and ticks (5 minutes at 60 per second), with memory use per frame for the Deck
## budget runs (CSV export). Each frame also records the view time: the time the view's own
## code took that frame (PAT-PRF-11, the 3 ms view budget).

const DEFAULT_CAPACITY: int = 18000

var capacity: int = DEFAULT_CAPACITY

var _frame_usec := PackedInt64Array()
var _mem_static := PackedInt64Array()
var _mem_video := PackedInt64Array()
var _view_usec := PackedInt64Array()
var _frame_count: int = 0
var _tick_usec := PackedInt64Array()
var _tick_count: int = 0


func _init(p_capacity: int = DEFAULT_CAPACITY) -> void:
	capacity = p_capacity
	_frame_usec.resize(capacity)
	_mem_static.resize(capacity)
	_mem_video.resize(capacity)
	_view_usec.resize(capacity)
	_tick_usec.resize(capacity)


func record_frame(
	frame_usec: int, mem_static: int = 0, mem_video: int = 0, view_usec: int = 0
) -> void:
	var i: int = _frame_count % capacity
	_frame_usec[i] = frame_usec
	_mem_static[i] = mem_static
	_mem_video[i] = mem_video
	_view_usec[i] = view_usec
	_frame_count += 1


func record_tick(tick_usec: int) -> void:
	_tick_usec[_tick_count % capacity] = tick_usec
	_tick_count += 1


## Frames kept (at most the capacity).
func frames_kept() -> int:
	return mini(_frame_count, capacity)


func ticks_kept() -> int:
	return mini(_tick_count, capacity)


## Frame times, oldest first.
func frame_times() -> PackedInt64Array:
	return _ordered(_frame_usec, _frame_count)


func tick_times() -> PackedInt64Array:
	return _ordered(_tick_usec, _tick_count)


func frame_average(last: int) -> int:
	return _average(_frame_usec, _frame_count, last)


func frame_worst(last: int) -> int:
	return _worst(_frame_usec, _frame_count, last)


func view_average(last: int) -> int:
	return _average(_view_usec, _frame_count, last)


func view_worst(last: int) -> int:
	return _worst(_view_usec, _frame_count, last)


func tick_average(last: int) -> int:
	return _average(_tick_usec, _tick_count, last)


func tick_worst(last: int) -> int:
	return _worst(_tick_usec, _tick_count, last)


## One row per kept frame: index, frame ms, static memory MB, video memory MB, view ms.
func to_csv() -> String:
	var lines: PackedStringArray = ["frame,frame_ms,mem_static_mb,mem_video_mb,view_ms"]
	var kept: int = frames_kept()
	var first: int = _frame_count - kept
	for n: int in range(kept):
		var i: int = (first + n) % capacity
		(
			lines
			. append(
				(
					"%d,%.3f,%.2f,%.2f,%.3f"
					% [
						first + n,
						_frame_usec[i] / 1000.0,
						_mem_static[i] / 1048576.0,
						_mem_video[i] / 1048576.0,
						_view_usec[i] / 1000.0,
					]
				)
			)
		)
	return "\n".join(lines) + "\n"


func _ordered(ring: PackedInt64Array, count: int) -> PackedInt64Array:
	var kept: int = mini(count, capacity)
	var out := PackedInt64Array()
	out.resize(kept)
	var first: int = count - kept
	for n: int in range(kept):
		out[n] = ring[(first + n) % capacity]
	return out


func _average(ring: PackedInt64Array, count: int, last: int) -> int:
	var n: int = mini(mini(last, count), capacity)
	if n <= 0:
		return 0
	var total: int = 0
	for k: int in range(n):
		total += ring[(count - 1 - k) % capacity]
	return Fx.floor_div(total, n)


func _worst(ring: PackedInt64Array, count: int, last: int) -> int:
	var n: int = mini(mini(last, count), capacity)
	var worst: int = 0
	for k: int in range(n):
		worst = maxi(worst, ring[(count - 1 - k) % capacity])
	return worst
