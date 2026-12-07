@tool
class_name PropertyLight extends Node2D
## Attachable native light; flicker multiplies rather than edits the configured energy.

const DEFAULT_TEXTURE: Texture2D = preload("res://Resources/Lighting/RadialLight.tres")

@export var enabled := true:
	set(value):
		enabled = value
		_apply()
@export var color := Color.WHITE:
	set(value):
		color = value
		_apply()
@export var energy := 0.8:
	set(value):
		energy = maxf(value, 0.0)
		_apply()
@export var texture: Texture2D:
	set(value):
		texture = value
		_apply()
## Native texture_scale: the shared radial texture is 256 pixels across at size 1.
@export_range(0.01, 16.0, 0.01, "or_greater") var size := 1.0:
	set(value):
		size = maxf(value, 0.01)
		_apply()
## Height in pixels, used by normal-map receivers.
@export var lightHeight := 32.0:
	set(value):
		lightHeight = maxf(value, 0.0)
		_apply()
@export var flickerEnabled := false:
	set(value):
		flickerEnabled = value
		_apply()
@export_range(0.0, 1.0) var flickerAmount := 0.05:
	set(value):
		flickerAmount = clampf(value, 0.0, 1.0)
@export var flickerSpeed := 2.0:
	set(value):
		flickerSpeed = maxf(value, 0.0)

var _noise := FastNoiseLite.new()
var _phase := 0.0
var _elapsed := 0.0

func _ready() -> void:
	if get_node_or_null("PointLight2D") == null:
		var light := PointLight2D.new()
		light.name = "PointLight2D"
		light.shadow_enabled = true
		add_child(light)
	_noise.seed = randi()
	_noise.frequency = 1.0
	_phase = randf() * 10000.0
	_apply()

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or get_tree().paused or not enabled or not flickerEnabled:
		return
	_elapsed += delta
	var light := get_node_or_null("PointLight2D") as PointLight2D
	if light != null:
		light.energy = energy * (1.0 + _noise.get_noise_1d(_phase + _elapsed * flickerSpeed) * flickerAmount)

func _apply() -> void:
	var light := get_node_or_null("PointLight2D") as PointLight2D if is_inside_tree() else null
	if light == null:
		return
	light.enabled = enabled
	light.color = color
	light.energy = energy
	light.texture = texture if texture != null else DEFAULT_TEXTURE
	light.texture_scale = size
	light.height = lightHeight
	set_process(not Engine.is_editor_hint() and enabled and flickerEnabled)
