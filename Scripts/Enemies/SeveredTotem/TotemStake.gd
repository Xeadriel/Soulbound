extends WorldObject
## The puller uses the ordinary interact action at the stake to impale the tethered head.

signal impaleRequested(playerIndex: int)

func onInteract(playerIndex: int) -> void:
	impaleRequested.emit(playerIndex)

func _draw() -> void:
	draw_circle(Vector2.ZERO, 25, Color("272b26"))
	draw_arc(Vector2.ZERO, 28, 0, TAU, 32, Color("ada378"), 2)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, 6), Vector2(-4, -22), Vector2(0, -44), Vector2(6, -22), Vector2(5, 6)]), Color("d3b286"))
	draw_line(Vector2(-6, -7), Vector2(7, -10), Color("765347"), 4)
