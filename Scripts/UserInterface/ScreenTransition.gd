class_name ScreenTransition extends CanvasLayer
## Covers the viewport independently of camera movement during travel.

## Time for each half of the white return through the north door.
@export var fadeSeconds := 0.25
## Death and temple retries use a slower fade in both directions.
@export var deathFadeSeconds := 0.5

var _duration: float
@onready var _overlay: ColorRect = $White

## Callers can reposition the world once the screen is completely covered.
func fadeTo(color: Color, seconds: float) -> void:
	_overlay.color = color
	_duration = seconds
	await create_tween().tween_property(_overlay, "modulate:a", 1.0, _duration).finished

## Match the reveal time to the fade that covered the camera jump.
func reveal() -> void:
	await create_tween().tween_property(_overlay, "modulate:a", 0.0, _duration).finished
