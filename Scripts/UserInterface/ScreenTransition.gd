class_name ScreenTransition extends CanvasLayer
## Covers the viewport independently of camera movement during travel.

## Time for each half of the transition.
@export var fadeSeconds := 0.25

## Callers can reposition the world once the screen is completely covered.
func fadeToWhite() -> void:
	await create_tween().tween_property($White, "modulate:a", 1.0, fadeSeconds).finished

## Reveal the destination before returning control to the players.
func fadeFromWhite() -> void:
	await create_tween().tween_property($White, "modulate:a", 0.0, fadeSeconds).finished
