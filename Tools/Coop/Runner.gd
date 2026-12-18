extends Node

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_valid_identifier() or args[0] == "Runner":
		get_tree().quit(2)
		return
	var script := load("res://Tools/Coop/%s.gd" % args[0]) as Script
	if script == null or not script.can_instantiate():
		get_tree().quit(1)
		return
	var test = script.new()
	add_child(test)
	await test.run()
	test.queue_free()
	get_tree().quit()
