@tool
class_name LightingEnvironment extends Node2D
## Owns ambient illumination on the map's canvas without changing receiver materials.

@export var outdoorAmbient := Color(0.90, 0.88, 0.82)
@export var indoorAmbient := Color(0.30, 0.34, 0.42)

var _ambient: CanvasModulate
var _corrections: Node2D

func _ready() -> void:
	refreshLighting()

## Recreates temporary ambient lighting after configuration or mask changes.
func refreshLighting() -> void:
	if not is_inside_tree():
		return
	if _ambient == null:
		_ambient = CanvasModulate.new()
		_ambient.name = "OutdoorAmbient"
		add_child(_ambient)
	_ambient.color = Color(outdoorAmbient.r, outdoorAmbient.g, outdoorAmbient.b, 1.0)
	if _corrections != null:
		_corrections.free()
	_corrections = Node2D.new()
	_corrections.name = "AmbientCorrections"
	add_child(_corrections)

func _addCorrection(maskTexture: Texture2D, center: Vector2, dimensions: Vector2) -> void:
	var delta := indoorAmbient - outdoorAmbient
	for subtract: bool in [false, true]:
		var signValue := -1.0 if subtract else 1.0
		var difference := Color(maxf(delta.r * signValue, 0.0), maxf(delta.g * signValue, 0.0), maxf(delta.b * signValue, 0.0), 1.0)
		if difference.r == 0.0 and difference.g == 0.0 and difference.b == 0.0:
			continue
		var light := PointLight2D.new()
		light.texture = maskTexture
		light.color = difference
		light.energy = 1.0
		# Ambient correction should stay uniform for flat normal-map receivers too.
		light.height = 1000000.0
		light.blend_mode = Light2D.BLEND_MODE_SUB if subtract else Light2D.BLEND_MODE_ADD
		light.shadow_enabled = false
		light.range_z_min = RenderingServer.CANVAS_ITEM_Z_MIN
		light.range_z_max = RenderingServer.CANVAS_ITEM_Z_MAX
		light.position = center
		light.scale = dimensions / Vector2(maskTexture.get_size())
		_corrections.add_child(light)
