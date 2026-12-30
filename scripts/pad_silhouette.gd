extends Control
## Minimalist winged sanitary pad silhouette rendered via custom _draw() primitives.

const FILL_COLOR := Color(1.0, 0.84, 0.90, 0.96)
const WING_COLOR := Color(0.99, 0.72, 0.84, 0.94)
const OUTLINE_COLOR := Color(0.95, 0.36, 0.60, 1.0)
const STITCH_COLOR := Color(0.94, 0.42, 0.64, 0.88)


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var rx: float = minf(size.x, size.y) * 0.23
	var ry: float = minf(size.x, size.y) * 0.44

	# Curved left wing polygon.
	var left_wing := PackedVector2Array([
		c + Vector2(-rx * 0.82, -ry * 0.24),
		c + Vector2(-rx * 1.68, -ry * 0.14),
		c + Vector2(-rx * 1.82, 0.0),
		c + Vector2(-rx * 1.68, ry * 0.14),
		c + Vector2(-rx * 0.82, ry * 0.24),
	])
	draw_colored_polygon(left_wing, WING_COLOR)
	var lw_outline := left_wing.duplicate()
	lw_outline.append(left_wing[0])
	draw_polyline(lw_outline, OUTLINE_COLOR, 3.0, true)

	# Curved right wing polygon.
	var right_wing := PackedVector2Array([
		c + Vector2(rx * 0.82, -ry * 0.24),
		c + Vector2(rx * 1.68, -ry * 0.14),
		c + Vector2(rx * 1.82, 0.0),
		c + Vector2(rx * 1.68, ry * 0.14),
		c + Vector2(rx * 0.82, ry * 0.24),
	])
	draw_colored_polygon(right_wing, WING_COLOR)
	var rw_outline := right_wing.duplicate()
	rw_outline.append(right_wing[0])
	draw_polyline(rw_outline, OUTLINE_COLOR, 3.0, true)

	# Rounded vertical oval pad body (slightly pinched waist).
	var body := PackedVector2Array()
	var segs: int = 36
	for i in range(segs):
		var a: float = (TAU / float(segs)) * float(i)
		var pinch: float = 1.0 - 0.12 * pow(cos(a), 2.0) * (1.0 - absf(sin(a)))
		var p := c + Vector2(cos(a) * rx * pinch, sin(a) * ry)
		body.append(p)
	draw_colored_polygon(body, FILL_COLOR)
	var body_outline := body.duplicate()
	body_outline.append(body[0])
	draw_polyline(body_outline, OUTLINE_COLOR, 3.5, true)

	# Subtle inner stitched oval line (dashed segments).
	var irx: float = rx * 0.58
	var iry: float = ry * 0.68
	var dash_count: int = 20
	for i in range(dash_count):
		var a0: float = (TAU / float(dash_count)) * float(i)
		var a1: float = a0 + (TAU / float(dash_count)) * 0.55
		var p0 := c + Vector2(cos(a0) * irx, sin(a0) * iry)
		var p1 := c + Vector2(cos(a1) * irx, sin(a1) * iry)
		draw_line(p0, p1, STITCH_COLOR, 2.5, true)
