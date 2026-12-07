@tool
class_name LightingBlockers extends Node2D
## Generated outside source subtrees so disabling a door can remove only its shadow.

var _warned: Dictionary[int, bool] = {}

func _ready() -> void:
	refreshBlockers.call_deferred()

## Explicitly reconciles collisions beneath the environment's map root.
func refreshBlockers() -> void:
	for child: Node in get_children():
		child.free()
	if not is_inside_tree():
		return
	_scan(_mapRoot())

func _mapRoot() -> Node:
	var parent := get_parent()
	return parent.get_parent() if parent is LightingEnvironment else parent

func _scan(node: Node) -> void:
	if node == self or node is Character or node is CanvasLayer:
		return
	if node is PhysicsBody2D or node is TileMapLayer:
		_buildSource(node)
	for child: Node in node.get_children():
		_scan(child)

func _eligibleLayer(layer: int) -> bool:
	var supported := PhysicsLayers.bit(PhysicsLayers.PLAYER) | PhysicsLayers.bit(PhysicsLayers.OBSTACLE) | PhysicsLayers.bit(PhysicsLayers.PUZZLE)
	return layer & supported != 0 and layer & PhysicsLayers.bit(PhysicsLayers.CAMERA_BORDER) == 0

func _buildSource(source: Node2D) -> void:
	var holder := Node2D.new()
	holder.name = "Source_" + str(source.get_instance_id())
	if source is PhysicsBody2D:
		if not _eligibleLayer(source.collision_layer):
			holder.free()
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
			holder.free()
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
	if holder.get_child_count() == 0:
		holder.free()
		return
	add_child(holder)
	holder.global_transform = source.global_transform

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
