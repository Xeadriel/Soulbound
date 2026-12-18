extends CanvasLayer
## F3 toggles counters without platform account details.

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	layer = 99

func _input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		visible = not visible

func _process(_delta: float) -> void:
	if visible:
		var data := NetworkSession.metrics()
		$Stats.text = "%s  epoch %d  RTT %d ms  %d B/s   %d pkt/s   %d entities   %d repairs" % [
			data.role,data.epoch,data.rtt,data.bytes,data.packets,data.entities,data.repairs]
