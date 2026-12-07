@tool
class_name LightingEnvironment extends Node2D
## Owns ambient illumination on the map's canvas without changing receiver materials.

@export var outdoorAmbient := Color(0.90, 0.88, 0.82)
@export var indoorAmbient := Color(0.30, 0.34, 0.42)
@export var indoorMask: IndoorMask

var _ambient: CanvasModulate
var _corrections: Node2D
var _mask: IndoorMask
var _cache := LightingMaskCache.new()
var _chunkNodes: Dictionary[Vector2i, Node2D] = {}
var _lastOutdoor: Color
var _lastIndoor: Color
var _gridSignature: Array = []
var _maskId := 0
var _blockers: LightingBlockers

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	refreshLighting.call_deferred()

func _ready() -> void:
	_blockers = LightingBlockers.new()
	_blockers.name = "Blockers"
	add_child(_blockers)

## Reconciles generated shadows after custom collision changes.
func refreshBlockers() -> void:
	if is_instance_valid(_blockers):
		_blockers.refreshBlockers()

func _process(_delta: float) -> void:
	var maskId := indoorMask.get_instance_id() if _usableMask() else 0
	var grid := _currentGrid()
	if maskId != _maskId or grid != _gridSignature:
		refreshLighting()
	elif outdoorAmbient != _lastOutdoor or indoorAmbient != _lastIndoor:
		_updateColors()
	if is_instance_valid(_mask) and _corrections != null:
		_corrections.global_transform = _mask.global_transform

func _get_configuration_warnings() -> PackedStringArray:
	if not _usableMask():
		return ["Assign IndoorMask for sheltered ambient lighting. Without it, only outdoor ambient applies."]
	if not indoorMask.isSupported():
		return ["IndoorMask needs square tiles on an orthogonal stacked grid."]
	return []

func _usableMask() -> bool:
	if not is_instance_valid(indoorMask) or not indoorMask.is_inside_tree() or not is_inside_tree():
		return false
	var root := get_parent()
	return root != null and (root == indoorMask or root.is_ancestor_of(indoorMask)) and indoorMask.get_canvas() == get_canvas()

func _currentGrid() -> Array:
	if not _usableMask() or indoorMask.tile_set == null:
		return []
	return [indoorMask.tile_set, indoorMask.tile_set.tile_size, indoorMask.tile_set.tile_shape, indoorMask.tile_set.tile_layout]

## Recreates temporary ambient lighting after configuration or mask changes.
func refreshLighting() -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(_mask) and _mask.shelterChanged.is_connected(_onShelterChanged):
		_mask.shelterChanged.disconnect(_onShelterChanged)
	_mask = indoorMask if _usableMask() else null
	_maskId = _mask.get_instance_id() if _mask != null else 0
	_gridSignature = _currentGrid()
	_lastOutdoor = outdoorAmbient
	_lastIndoor = indoorAmbient
	update_configuration_warnings()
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
	_chunkNodes.clear()
	if not is_instance_valid(_mask) or not _mask.isSupported():
		return
	_mask.shelterChanged.connect(_onShelterChanged)
	_corrections.global_transform = _mask.global_transform
	_cache.rebuild(_mask)
	for chunk: Vector2i in _cache.chunks():
		_updateChunk(chunk)

func _onShelterChanged(cells: Array[Vector2i]) -> void:
	if not _usableMask() or not _mask.isSupported():
		refreshLighting()
		return
	for chunk: Vector2i in _cache.updateCells(_mask, cells):
		_updateChunk(chunk)

func _updateChunk(chunk: Vector2i) -> void:
	if _chunkNodes.has(chunk):
		_chunkNodes[chunk].free()
		_chunkNodes.erase(chunk)
	var image := _cache.imageForChunk(chunk)
	if image == null:
		return
	var holder := Node2D.new()
	_corrections.add_child(holder)
	_chunkNodes[chunk] = holder
	var size := Vector2(image.get_size())
	# map_to_local includes the tile-center offset; collision and mask origins agree.
	var origin := _mask.map_to_local(chunk * LightingMaskCache.CHUNK_CELLS) - Vector2(_mask.tile_set.tile_size) / 2.0
	# Native light-atlas filtering samples half a texel beyond a chunk's edge.
	# A black gutter makes neighboring sampling footprints sum to the original mask
	# even when a chunk corner is rotated or falls between screen pixels.
	var padded := Image.create(image.get_width() + 2, image.get_height() + 2, false, Image.FORMAT_L8)
	padded.fill(Color.BLACK)
	padded.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ONE)
	_addCorrection(ImageTexture.create_from_image(padded), origin + size / 2.0, size + Vector2.ONE * 2.0, holder)

func _addCorrection(maskTexture: Texture2D, center: Vector2, dimensions: Vector2, parent: Node2D = null) -> void:
	for subtract: bool in [false, true]:
		var light := PointLight2D.new()
		light.texture = maskTexture
		_colorCorrection(light, subtract)
		light.energy = 1.0
		# Ambient correction should stay uniform for flat normal-map receivers too.
		light.height = 1000000.0
		light.blend_mode = Light2D.BLEND_MODE_SUB if subtract else Light2D.BLEND_MODE_ADD
		light.shadow_enabled = false
		light.range_z_min = RenderingServer.CANVAS_ITEM_Z_MIN
		light.range_z_max = RenderingServer.CANVAS_ITEM_Z_MAX
		light.position = center
		light.scale = dimensions / Vector2(maskTexture.get_size())
		(parent if parent != null else _corrections).add_child(light)

func _colorCorrection(light: PointLight2D, subtract: bool) -> void:
	var delta := indoorAmbient - outdoorAmbient
	var signValue := -1.0 if subtract else 1.0
	var difference := Color(maxf(delta.r * signValue, 0.0), maxf(delta.g * signValue, 0.0), maxf(delta.b * signValue, 0.0), 1.0)
	light.color = difference
	light.enabled = difference.r > 0.0 or difference.g > 0.0 or difference.b > 0.0

func _updateColors() -> void:
	_lastOutdoor = outdoorAmbient
	_lastIndoor = indoorAmbient
	_ambient.color = Color(outdoorAmbient.r, outdoorAmbient.g, outdoorAmbient.b, 1.0)
	for holder: Node2D in _chunkNodes.values():
		for light: PointLight2D in holder.get_children():
			_colorCorrection(light, light.blend_mode == Light2D.BLEND_MODE_SUB)
