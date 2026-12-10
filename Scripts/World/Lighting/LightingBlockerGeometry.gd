@tool
class_name LightingBlockerGeometry extends RefCounted
## Converts finite collision shapes into two-sided native shadow contours.

const CURVE_SEGMENTS := 32

static func shapePolygons(shape: Shape2D) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	if shape is RectangleShape2D:
		var half: Vector2 = shape.size / 2.0
		result.append(PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]))
	elif shape is CircleShape2D or shape is CapsuleShape2D:
		var points := PackedVector2Array()
		var radius: float = shape.radius
		var offset: float = maxf(shape.height / 2.0 - radius, 0.0) if shape is CapsuleShape2D else 0.0
		for i in range(CURVE_SEGMENTS):
			var angle := TAU * i / CURVE_SEGMENTS
			var point := Vector2(cos(angle), sin(angle)) * radius
			point.y += offset if point.y >= 0.0 else -offset
			points.append(point)
		result.append(points)
	elif shape is ConvexPolygonShape2D:
		result.append(shape.points)
	elif shape is SegmentShape2D:
		result.append(PackedVector2Array([shape.a, shape.b]))
	elif shape is ConcavePolygonShape2D:
		var segments: PackedVector2Array = shape.segments
		for i in range(0, segments.size() - 1, 2):
			result.append(PackedVector2Array([segments[i], segments[i + 1]]))
	return result
