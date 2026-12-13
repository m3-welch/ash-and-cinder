class_name ScreenScale
extends RefCounted
## Whole-number scaling of the 384x216 native view (BR-VID-01). Pure: the result depends only
## on the window size. The space left over is filled by the frame (BR-VID-02).

const NATIVE: Vector2i = Vector2i(384, 216)

## Largest whole number that fits, at least 1.
var factor: int = 1
## The scaled game area inside the window (centred; may be larger than a tiny window).
var area: Rect2i = Rect2i(Vector2i.ZERO, NATIVE)


static func for_window(window: Vector2i) -> ScreenScale:
	var s := ScreenScale.new()
	var fit_w: int = Fx.floor_div(window.x, NATIVE.x)
	var fit_h: int = Fx.floor_div(window.y, NATIVE.y)
	s.factor = maxi(1, mini(fit_w, fit_h))
	var size: Vector2i = NATIVE * s.factor
	var offset := Vector2i((window.x - size.x) >> 1, (window.y - size.y) >> 1)
	s.area = Rect2i(offset, size)
	return s
