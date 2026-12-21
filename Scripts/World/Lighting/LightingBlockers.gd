@tool
class_name LightingBlockers extends Node2D
## Generated outside source subtrees so disabling a door can remove only its shadow.

var _warned: Dictionary[int, bool] = {}

class SourceEntry extends RefCounted:
	var source: Node2D
	var visibilitySource: Node2D
	var holder: Node2D
	var signature: Array = []
	var resources: Array[Resource] = []
	var dirty := true
	var cells := PackedByteArray()

var _entries: Dictionary[int, SourceEntry] = {}
var _tilePollElapsed := 0.0

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_onNodeAdded)
	get_tree().node_removed.connect(_onNodeRemoved)
	_initialize.call_deferred()

func _initialize() -> void:
	if not is_inside_tree():
		return
	# Reentry does not run _ready again; discard old holders after the tree unlocks.
	for child: Node in get_children():
		child.free()
	for entry: SourceEntry in _entries.values():
		entry.holder = null
	refreshBlockers()

func _exit_tree() -> void:
	get_tree().node_added.disconnect(_onNodeAdded)
	get_tree().node_removed.disconnect(_onNodeRemoved)
	for id: int in _entries:
		_disconnectResources(id)
		var source := _entries[id].source
		if is_instance_valid(source) and source is TileMapLayer and source.changed.is_connected(_markDirty.bind(id)):
			source.changed.disconnect(_markDirty.bind(id))
	_entries.clear()

func _physics_process(delta: float) -> void:
	_tilePollElapsed += delta
	if _tilePollElapsed >= 0.1:
		_tilePollElapsed = 0.0
		# Vanilla 4.4 TileMapLayer has no cell-edit signal. Compare native packed data
		# periodically; only changed layers require collision extraction.
		for entry: SourceEntry in _entries.values():
			if is_instance_valid(entry.source) and entry.source is TileMapLayer:
				var cells: PackedByteArray = entry.source.tile_map_data
				if cells != entry.cells:
					entry.cells = cells
					entry.dirty = true
	for id: int in _entries.keys():
		_syncEntry(id)

## Explicitly reconciles collisions beneath the environment's map root.
func refreshBlockers() -> void:
	if not is_inside_tree():
		return
	_scan(_mapRoot())
	for id: int in _entries.keys():
		_entries[id].dirty = true
		if _entries[id].source is TileMapLayer:
			_entries[id].cells = _entries[id].source.tile_map_data
		_syncEntry(id)

func _mapRoot() -> Node:
	var parent := get_parent()
	return parent.get_parent() if parent is LightingEnvironment else parent

func _excludedSubtree(node: Node) -> bool:
	return node == self or node is Character or node is CanvasLayer or node is SlippyBoxPushPuzzle

func _scan(node: Node) -> void:
	if _excludedSubtree(node):
		return
	if node is PhysicsBody2D or node is TileMapLayer:
		_register(node)
	for child: Node in node.get_children():
		_scan(child)

func _onNodeAdded(node: Node) -> void:
	if node is PhysicsBody2D or node is TileMapLayer:
		_registerDeferred.call_deferred(node)

func _registerDeferred(node: Node) -> void:
	if is_instance_valid(node) and node.is_inside_tree() and _belongsToMap(node):
		_register(node)

func _belongsToMap(node: Node) -> bool:
	var root := _mapRoot()
	var ancestor := node
	while ancestor != null:
		if _excludedSubtree(ancestor):
			return false
		if ancestor == root:
			return true
		ancestor = ancestor.get_parent()
	return false

func _register(source: Node2D) -> void:
	var id := source.get_instance_id()
	if _entries.has(id) or source is IndoorMask:
		return
	var entry := SourceEntry.new()
	entry.source = source
	# Doors hide their collision helpers even when the door itself is visible.
	entry.visibilitySource = source
	var ancestor := source.get_parent()
	while ancestor != null and ancestor != _mapRoot():
		if ancestor is WorldObject:
			entry.visibilitySource = ancestor
			break
		ancestor = ancestor.get_parent()
	_entries[id] = entry
	if source is TileMapLayer:
		if not source.changed.is_connected(_markDirty.bind(id)):
			source.changed.connect(_markDirty.bind(id))

func _onNodeRemoved(node: Node) -> void:
	var id := node.get_instance_id()
	if _entries.has(id):
		_removeEntry(id)

func _removeEntry(id: int) -> void:
	var entry := _entries[id]
	_disconnectResources(id)
	if is_instance_valid(entry.source) and entry.source is TileMapLayer and entry.source.changed.is_connected(_markDirty.bind(id)):
		entry.source.changed.disconnect(_markDirty.bind(id))
	_entries.erase(id)
	_warned.erase(id)
	if is_instance_valid(entry.holder):
		entry.holder.queue_free()

func _markDirty(id: int) -> void:
	if _entries.has(id):
		_entries[id].dirty = true

func _disconnectResources(id: int) -> void:
	for resource: Resource in _entries[id].resources:
		if resource.changed.is_connected(_markDirty.bind(id)):
			resource.changed.disconnect(_markDirty.bind(id))
	_entries[id].resources.clear()

func _signature(source: Node2D) -> Array:
	if source is TileMapLayer:
		return [source.tile_set, source.enabled, source.collision_enabled]
	var signature: Array = [source.collision_layer]
	for ownerId: int in source.get_shape_owners():
		signature.append_array([ownerId, source.is_shape_owner_disabled(ownerId), source.shape_owner_get_transform(ownerId)])
		for index in range(source.shape_owner_get_shape_count(ownerId)):
			signature.append(source.shape_owner_get_shape(ownerId, index))
	return signature

func _syncEntry(id: int) -> void:
	var entry := _entries[id]
	var source := entry.source
	if not is_instance_valid(source) or not source.is_inside_tree():
		_removeEntry(id)
		return
	var signature := _signature(source)
	if entry.dirty or signature != entry.signature:
		entry.dirty = false
		entry.signature = signature
		_disconnectResources(id)
		for value: Variant in signature:
			if value is Resource and not entry.resources.has(value):
				entry.resources.append(value)
				if not value.changed.is_connected(_markDirty.bind(id)):
					value.changed.connect(_markDirty.bind(id))
		if source is TileMapLayer or _eligibleLayer(source.collision_layer):
			if entry.holder == null:
				entry.holder = Node2D.new()
				entry.holder.name = "Source_" + str(id)
				add_child(entry.holder)
		if entry.holder != null:
			for child: Node in entry.holder.get_children():
				child.free()
			_populate(source, entry.holder)
	if entry.holder != null:
		entry.holder.global_transform = source.global_transform
		entry.holder.visible = entry.visibilitySource.is_visible_in_tree() and _collisionActive(source)

func _collisionActive(source: Node2D) -> bool:
	# can_process() also returns false during pause, which must preserve shadows.
	var ancestor: Node = source
	while ancestor != null and ancestor.process_mode == Node.PROCESS_MODE_INHERIT:
		ancestor = ancestor.get_parent()
	var disabled := ancestor != null and ancestor.process_mode == Node.PROCESS_MODE_DISABLED
	if source is PhysicsBody2D:
		return not disabled or source.disable_mode != CollisionObject2D.DISABLE_MODE_REMOVE
	return true

func _eligibleLayer(layer: int) -> bool:
	var supported := PhysicsLayers.bit(PhysicsLayers.PLAYER) | PhysicsLayers.bit(PhysicsLayers.OBSTACLE)
	var excluded := PhysicsLayers.bit(PhysicsLayers.CAMERA_BORDER) | PhysicsLayers.bit(PhysicsLayers.PUZZLE)
	return layer & supported != 0 and layer & excluded == 0

func _populate(source: Node2D, holder: Node2D) -> void:
	if source is PhysicsBody2D:
		if not _eligibleLayer(source.collision_layer):
			return
		for ownerId: int in source.get_shape_owners():
			if source.is_shape_owner_disabled(ownerId):
				continue
			var transform: Transform2D = source.shape_owner_get_transform(ownerId)
			for index in range(source.shape_owner_get_shape_count(ownerId)):
				var shape: Shape2D = source.shape_owner_get_shape(ownerId, index)
				var polygons := LightingBlockerGeometry.shapePolygons(shape)
				if polygons.is_empty() and not _warned.has(source.get_instance_id()):
					_warned[source.get_instance_id()] = true
					push_warning("Lighting skips unsupported/infinite collision shape on %s; use a finite collision shape for shadows." % source.get_path())
				for points: PackedVector2Array in polygons:
					_addPolygon(holder, transform * points)
	elif source is TileMapLayer:
		if not source.enabled or not source.collision_enabled or source.tile_set == null or source is IndoorMask:
			return
		for cell: Vector2i in source.get_used_cells():
			var data: TileData = source.get_cell_tile_data(cell)
			if data == null:
				continue
			for layer in range(source.tile_set.get_physics_layers_count()):
				if not _eligibleLayer(source.tile_set.get_physics_layer_collision_layer(layer)):
					continue
				for index in range(data.get_collision_polygons_count(layer)):
					var points := data.get_collision_polygon_points(layer, index)
					for i in range(points.size()):
						var point := points[i]
						if source.is_cell_transposed(cell):
							point = Vector2(point.y, point.x)
						if source.is_cell_flipped_h(cell):
							point.x = -point.x
						if source.is_cell_flipped_v(cell):
							point.y = -point.y
						points[i] = source.map_to_local(cell) + point
					_addPolygon(holder, points)

func _addPolygon(parent: Node2D, points: PackedVector2Array) -> void:
	if points.size() < 2:
		return
	var polygon := OccluderPolygon2D.new()
	polygon.polygon = points
	polygon.closed = points.size() > 2
	polygon.cull_mode = OccluderPolygon2D.CULL_DISABLED
	var occluder := LightOccluder2D.new()
	occluder.occluder = polygon
	parent.add_child(occluder)
