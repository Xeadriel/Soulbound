@tool
class_name IndoorMask extends TileMapLayer
## Painted cells mark shelter; the visible marker never becomes gameplay geometry.

signal shelterChanged(changedCells: Array[Vector2i])

var _cells: Dictionary[Vector2i, bool] = {}
var _queued := false

func _ready() -> void:
	collision_enabled = false
	navigation_enabled = false
	visible = Engine.is_editor_hint()
	changed.connect(_queueChanges)
	_queueChanges()

func _queueChanges() -> void:
	if not _queued:
		_queued = true
		_publishChanges.call_deferred()

func _update_cells(coords: Array[Vector2i], _forcedCleanup: bool) -> void:
	# Godot 4.4 does not emit changed for set_cell/erase_cell. This callback does.
	if not coords.is_empty():
		_queueChanges()

func _publishChanges() -> void:
	_queued = false
	var current: Dictionary[Vector2i, bool] = {}
	var modified: Array[Vector2i] = []
	for cell: Vector2i in get_used_cells():
		current[cell] = true
		if not _cells.has(cell):
			modified.append(cell)
	for cell: Vector2i in _cells:
		if not current.has(cell):
			modified.append(cell)
	_cells = current
	if not modified.is_empty():
		shelterChanged.emit(modified)

## The cache assumes an orthogonal square grid when rasterizing shelter cells.
func isSupported() -> bool:
	return tile_set != null and tile_set.tile_shape == TileSet.TILE_SHAPE_SQUARE and tile_set.tile_layout == TileSet.TILE_LAYOUT_STACKED and tile_set.tile_size.x == tile_set.tile_size.y and tile_set.tile_size.x > 0
