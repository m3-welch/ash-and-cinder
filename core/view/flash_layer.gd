class_name FlashLayer
extends Node2D
## A full-screen white flash (super start, parry), its opacity already scaled by the flash
## setting (BR-FX-03). One drawing node; draws nothing when no flash is running.

var opacity_pct: int = 0
var frames_left: int = 0


func flash(pct: int, frames: int) -> void:
	if pct >= opacity_pct or frames_left <= 0:
		opacity_pct = clampi(pct, 0, 100)
		frames_left = maxi(frames_left, frames)
	queue_redraw()


func advance() -> void:
	if frames_left > 0:
		frames_left -= 1
		if frames_left == 0:
			opacity_pct = 0
		queue_redraw()


func _draw() -> void:
	if frames_left <= 0 or opacity_pct <= 0:
		return
	draw_rect(Rect2(Vector2.ZERO, Vector2(ScreenScale.NATIVE)), Color(1, 1, 1, opacity_pct / 100.0))
