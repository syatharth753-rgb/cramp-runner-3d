@tool
class_name PadMeshBuilder
extends Node3D

@export_group("Pad Body")
@export_range(0.5, 2.0, 0.05) var half_length: float = 1.05:
	set(value):
		half_length = value
		_request_rebuild()
@export_range(8, 48, 2) var len_segs: int = 24:
	set(value):
		len_segs = value
		_request_rebuild()
@export_range(8, 36, 2) var rad_segs: int = 20:
	set(value):
		rad_segs = value
		_request_rebuild()
@export_range(0.25, 0.80, 0.01) var max_half_width: float = 0.44:
	set(value):
		max_half_width = value
		_request_rebuild()
@export_range(0.0, 0.16, 0.005) var waist_pinch: float = 0.08:
	set(value):
		waist_pinch = value
		_request_rebuild()
@export_range(0.02, 0.12, 0.005) var top_center_y: float = 0.060:
	set(value):
		top_center_y = value
		_request_rebuild()
@export_range(0.005, 0.04, 0.002) var edge_half_height: float = 0.0125:
	set(value):
		edge_half_height = value
		_request_rebuild()
@export_range(-0.08, -0.015, 0.005) var bot_center_y: float = -0.035:
	set(value):
		bot_center_y = value
		_request_rebuild()
@export_range(0.35, 1.20, 0.05) var cushion_roundness: float = 0.55:
	set(value):
		cushion_roundness = value
		_request_rebuild()

@export_group("Wings")
@export_range(0.15, 0.65, 0.01) var wing_half_len: float = 0.38:
	set(value):
		wing_half_len = value
		_request_rebuild()
@export_range(0.10, 0.60, 0.01) var wing_extend: float = 0.34:
	set(value):
		wing_extend = value
		_request_rebuild()
@export_range(0.008, 0.05, 0.002) var wing_thickness: float = 0.02:
	set(value):
		wing_thickness = value
		_request_rebuild()
@export_range(0.0, 25.0, 0.5) var wing_droop_deg: float = 8.0:
	set(value):
		wing_droop_deg = value
		_request_rebuild()
@export_range(-0.05, 0.02, 0.002) var wing_base_y: float = -0.015:
	set(value):
		wing_base_y = value
		_request_rebuild()
@export var wing_pink_rim: bool = true:
	set(value):
		wing_pink_rim = value
		_request_rebuild()

@export_group("Hover Glow Rim")
@export_range(-0.06, 0.0, 0.002) var rim_top_y: float = -0.028:
	set(value):
		rim_top_y = value
		_request_rebuild()
@export_range(-0.10, -0.02, 0.002) var rim_bot_y: float = -0.058:
	set(value):
		rim_bot_y = value
		_request_rebuild()
@export_range(0.80, 1.02, 0.01) var rim_inset: float = 0.94:
	set(value):
		rim_inset = value
		_request_rebuild()
@export var rim_glow_color: Color = Color(1.0, 0.30, 0.62, 1.0):
	set(value):
		rim_glow_color = value
		if _rim_mat != null:
			_rim_mat.emission = value
			_rim_mat.albedo_color = value.lightened(0.12)
@export_range(0.0, 5.0, 0.1) var rim_glow_energy: float = 1.6:
	set(value):
		rim_glow_energy = value
		if _rim_mat != null:
			_rim_mat.emission_energy_multiplier = value

@export_group("Textures")
@export_range(64, 512, 64) var tex_size: int = 256:
	set(value):
		tex_size = value
		_request_rebuild()
@export_range(0.0, 3.0, 0.05) var normal_scale: float = 1.35:
	set(value):
		normal_scale = value
		_request_rebuild()
@export_range(0.5, 6.0, 0.1) var normal_strength: float = 3.2:
	set(value):
		normal_strength = value
		_request_rebuild()

var _rim_mat: StandardMaterial3D = null


func _ready() -> void:
	rebuild()


func _request_rebuild() -> void:
	if is_node_ready():
		rebuild()


func set_hover_glow(color: Color, energy: float = 2.0) -> void:
	if _rim_mat != null:
		_rim_mat.emission = color
		_rim_mat.albedo_color = color.lightened(0.12)
		_rim_mat.emission_energy_multiplier = energy


func reset_hover_glow() -> void:
	set_hover_glow(rim_glow_color, rim_glow_energy)


func rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	var top_mat := _build_top_surface_material()
	var bot_mat := _build_bottom_surface_material()
	var wing_mat := _build_wing_material()
	_rim_mat = _build_hover_rim_material()

	var pad_mesh := _build_pad_array_mesh()
	pad_mesh.surface_set_material(0, top_mat)
	pad_mesh.surface_set_material(1, bot_mat)

	var pad_node := MeshInstance3D.new()
	pad_node.name = "PadBody"
	pad_node.mesh = pad_mesh
	add_child(pad_node)

	var left_wing := MeshInstance3D.new()
	left_wing.name = "LeftWing"
	left_wing.mesh = _build_wing_mesh(-1.0)
	left_wing.material_override = wing_mat
	left_wing.position = Vector3(0.0, wing_base_y, 0.0)
	add_child(left_wing)

	var right_wing := MeshInstance3D.new()
	right_wing.name = "RightWing"
	right_wing.mesh = _build_wing_mesh(1.0)
	right_wing.material_override = wing_mat
	right_wing.position = Vector3(0.0, wing_base_y, 0.0)
	add_child(right_wing)

	var rim_node := MeshInstance3D.new()
	rim_node.name = "HoverGlowRim"
	rim_node.mesh = _build_hover_rim_mesh()
	rim_node.material_override = _rim_mat
	rim_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rim_node)


func _pad_half_width(u: float) -> float:
	var uc: float = clampf(u, -1.0, 1.0)
	return maxf(0.008, sqrt(maxf(0.0, 1.0 - pow(uc, 4.0))) * (max_half_width - waist_pinch * exp(-pow(uc / 0.42, 2.0))))


func _cushion_factor(u: float, s: float) -> float:
	var cross: float = pow(maxf(0.0, 1.0 - s * s), cushion_roundness)
	var lengthwise: float = pow(maxf(0.0, 1.0 - u * u), 0.35)
	return cross * lengthwise


func _planar_uv(x: float, z: float) -> Vector2:
	return Vector2(
		clampf((x / (max_half_width * 2.0)) + 0.5, 0.0, 1.0),
		clampf((z / (half_length * 2.0)) + 0.5, 0.0, 1.0)
	)


func _build_pad_array_mesh() -> ArrayMesh:
	var st_top := SurfaceTool.new()
	st_top.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_bot := SurfaceTool.new()
	st_bot.begin(Mesh.PRIMITIVE_TRIANGLES)

	var top_grid: Array = []
	var bot_grid: Array = []
	var uv_grid: Array = []

	for i in range(len_segs + 1):
		var u_raw: float = -1.0 + 2.0 * (float(i) / float(len_segs))
		var u: float = clampf(u_raw, -0.996, 0.996)
		var z: float = u_raw * half_length
		var hw: float = maxf(_pad_half_width(u), 0.012)

		var top_row: Array[Vector3] = []
		var bot_row: Array[Vector3] = []
		var uv_row: Array[Vector2] = []
		for j in range(rad_segs + 1):
			var s: float = -1.0 + 2.0 * (float(j) / float(rad_segs))
			var x: float = s * hw
			var c: float = _cushion_factor(u, s)
			var y_top: float = lerpf(edge_half_height, top_center_y, c)
			var y_bot: float = lerpf(-edge_half_height, bot_center_y, c)
			top_row.append(Vector3(x, y_top, z))
			bot_row.append(Vector3(x, y_bot, z))
			uv_row.append(_planar_uv(x, z))
		top_grid.append(top_row)
		bot_grid.append(bot_row)
		uv_grid.append(uv_row)

	# Surface 0: Top shell (CW winding viewed from +Y).
	for i in range(len_segs):
		for j in range(rad_segs):
			var p00: Vector3 = top_grid[i][j]
			var p01: Vector3 = top_grid[i][j + 1]
			var p10: Vector3 = top_grid[i + 1][j]
			var p11: Vector3 = top_grid[i + 1][j + 1]

			var uv00: Vector2 = uv_grid[i][j]
			var uv01: Vector2 = uv_grid[i][j + 1]
			var uv10: Vector2 = uv_grid[i + 1][j]
			var uv11: Vector2 = uv_grid[i + 1][j + 1]

			st_top.set_uv(uv00); st_top.add_vertex(p00)
			st_top.set_uv(uv01); st_top.add_vertex(p01)
			st_top.set_uv(uv11); st_top.add_vertex(p11)

			st_top.set_uv(uv00); st_top.add_vertex(p00)
			st_top.set_uv(uv11); st_top.add_vertex(p11)
			st_top.set_uv(uv10); st_top.add_vertex(p10)

	# Surface 1: Bottom cushion (CW winding viewed from -Y).
	for i in range(len_segs):
		for j in range(rad_segs):
			var p00: Vector3 = bot_grid[i][j]
			var p01: Vector3 = bot_grid[i][j + 1]
			var p10: Vector3 = bot_grid[i + 1][j]
			var p11: Vector3 = bot_grid[i + 1][j + 1]

			var uv00: Vector2 = uv_grid[i][j]
			var uv01: Vector2 = uv_grid[i][j + 1]
			var uv10: Vector2 = uv_grid[i + 1][j]
			var uv11: Vector2 = uv_grid[i + 1][j + 1]

			st_bot.set_uv(uv00); st_bot.add_vertex(p00)
			st_bot.set_uv(uv11); st_bot.add_vertex(p11)
			st_bot.set_uv(uv01); st_bot.add_vertex(p01)

			st_bot.set_uv(uv00); st_bot.add_vertex(p00)
			st_bot.set_uv(uv10); st_bot.add_vertex(p10)
			st_bot.set_uv(uv11); st_bot.add_vertex(p11)

	# Surface 1: Side edge wrap connecting top and bottom rims cleanly.
	for i in range(len_segs):
		var v0: float = float(i) / float(len_segs)
		var v1: float = float(i + 1) / float(len_segs)

		# Left edge (j = 0, outward -X)
		var lt0: Vector3 = top_grid[i][0]
		var lt1: Vector3 = top_grid[i + 1][0]
		var lb0: Vector3 = bot_grid[i][0]
		var lb1: Vector3 = bot_grid[i + 1][0]

		st_bot.set_uv(Vector2(0.0, v0)); st_bot.add_vertex(lt0)
		st_bot.set_uv(Vector2(0.0, v1)); st_bot.add_vertex(lt1)
		st_bot.set_uv(Vector2(1.0, v1)); st_bot.add_vertex(lb1)

		st_bot.set_uv(Vector2(0.0, v0)); st_bot.add_vertex(lt0)
		st_bot.set_uv(Vector2(1.0, v1)); st_bot.add_vertex(lb1)
		st_bot.set_uv(Vector2(1.0, v0)); st_bot.add_vertex(lb0)

		# Right edge (j = rad_segs, outward +X)
		var rt0: Vector3 = top_grid[i][rad_segs]
		var rt1: Vector3 = top_grid[i + 1][rad_segs]
		var rb0: Vector3 = bot_grid[i][rad_segs]
		var rb1: Vector3 = bot_grid[i + 1][rad_segs]

		st_bot.set_uv(Vector2(0.0, v0)); st_bot.add_vertex(rt0)
		st_bot.set_uv(Vector2(1.0, v1)); st_bot.add_vertex(rb1)
		st_bot.set_uv(Vector2(0.0, v1)); st_bot.add_vertex(rt1)

		st_bot.set_uv(Vector2(0.0, v0)); st_bot.add_vertex(rt0)
		st_bot.set_uv(Vector2(1.0, v0)); st_bot.add_vertex(rb0)
		st_bot.set_uv(Vector2(1.0, v1)); st_bot.add_vertex(rb1)

	# Front (-Z) and rear (+Z) tip end caps so mesh is watertight.
	for j in range(rad_segs):
		var ft0: Vector3 = top_grid[0][j]
		var ft1: Vector3 = top_grid[0][j + 1]
		var fb0: Vector3 = bot_grid[0][j]
		var fb1: Vector3 = bot_grid[0][j + 1]
		st_bot.set_uv(Vector2(0.0, 0.0)); st_bot.add_vertex(ft0)
		st_bot.set_uv(Vector2(1.0, 1.0)); st_bot.add_vertex(fb1)
		st_bot.set_uv(Vector2(1.0, 0.0)); st_bot.add_vertex(ft1)
		st_bot.set_uv(Vector2(0.0, 0.0)); st_bot.add_vertex(ft0)
		st_bot.set_uv(Vector2(0.0, 1.0)); st_bot.add_vertex(fb0)
		st_bot.set_uv(Vector2(1.0, 1.0)); st_bot.add_vertex(fb1)

		var bt0: Vector3 = top_grid[len_segs][j]
		var bt1: Vector3 = top_grid[len_segs][j + 1]
		var bb0: Vector3 = bot_grid[len_segs][j]
		var bb1: Vector3 = bot_grid[len_segs][j + 1]
		st_bot.set_uv(Vector2(0.0, 0.0)); st_bot.add_vertex(bt0)
		st_bot.set_uv(Vector2(1.0, 0.0)); st_bot.add_vertex(bt1)
		st_bot.set_uv(Vector2(1.0, 1.0)); st_bot.add_vertex(bb1)
		st_bot.set_uv(Vector2(0.0, 0.0)); st_bot.add_vertex(bt0)
		st_bot.set_uv(Vector2(1.0, 1.0)); st_bot.add_vertex(bb1)
		st_bot.set_uv(Vector2(0.0, 1.0)); st_bot.add_vertex(bb0)

	st_top.generate_normals()
	st_top.generate_tangents()
	var mesh: ArrayMesh = st_top.commit()

	st_bot.generate_normals()
	st_bot.commit(mesh)
	return mesh


func _build_wing_mesh(side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var z_segs: int = 12
	var x_segs: int = 6
	var base_half_t: float = wing_thickness * 0.5
	var droop_slope: float = tan(deg_to_rad(wing_droop_deg))

	var top_grid: Array = []
	var bot_grid: Array = []

	for i in range(z_segs + 1):
		var tz: float = float(i) / float(z_segs)
		var z: float = lerpf(-wing_half_len, wing_half_len, tz)
		var u: float = z / half_length
		var base_hw: float = _pad_half_width(u)
		var profile: float = pow(maxf(0.0, sin(tz * PI)), 0.55)
		var x_inner: float = base_hw * 0.80
		var x_outer: float = base_hw + wing_extend * profile

		var top_row: Array[Vector3] = []
		var bot_row: Array[Vector3] = []
		for j in range(x_segs + 1):
			var tx: float = float(j) / float(x_segs)
			var mag_x: float = lerpf(x_inner, x_outer, tx)
			var dist_out: float = maxf(0.0, mag_x - x_inner)
			# Subtle curved droop and tip thickness taper.
			var drop_y: float = -dist_out * droop_slope * lerpf(0.7, 1.15, tx)
			var half_t: float = base_half_t * lerpf(1.0, 0.65, tx)
			var x: float = side * mag_x
			top_row.append(Vector3(x, drop_y + half_t, z))
			bot_row.append(Vector3(x, drop_y - half_t, z))
		top_grid.append(top_row)
		bot_grid.append(bot_row)

	for i in range(z_segs):
		for j in range(x_segs):
			var t00: Vector3 = top_grid[i][j]
			var t01: Vector3 = top_grid[i][j + 1]
			var t10: Vector3 = top_grid[i + 1][j]
			var t11: Vector3 = top_grid[i + 1][j + 1]

			var b00: Vector3 = bot_grid[i][j]
			var b01: Vector3 = bot_grid[i][j + 1]
			var b10: Vector3 = bot_grid[i + 1][j]
			var b11: Vector3 = bot_grid[i + 1][j + 1]

			var uv00 := Vector2(float(j) / x_segs, float(i) / z_segs)
			var uv01 := Vector2(float(j + 1) / x_segs, float(i) / z_segs)
			var uv10 := Vector2(float(j) / x_segs, float(i + 1) / z_segs)
			var uv11 := Vector2(float(j + 1) / x_segs, float(i + 1) / z_segs)

			if side > 0.0:
				st.set_uv(uv00); st.add_vertex(t00)
				st.set_uv(uv01); st.add_vertex(t01)
				st.set_uv(uv11); st.add_vertex(t11)
				st.set_uv(uv00); st.add_vertex(t00)
				st.set_uv(uv11); st.add_vertex(t11)
				st.set_uv(uv10); st.add_vertex(t10)

				st.set_uv(uv00); st.add_vertex(b00)
				st.set_uv(uv11); st.add_vertex(b11)
				st.set_uv(uv01); st.add_vertex(b01)
				st.set_uv(uv00); st.add_vertex(b00)
				st.set_uv(uv10); st.add_vertex(b10)
				st.set_uv(uv11); st.add_vertex(b11)
			else:
				st.set_uv(uv00); st.add_vertex(t00)
				st.set_uv(uv11); st.add_vertex(t11)
				st.set_uv(uv01); st.add_vertex(t01)
				st.set_uv(uv00); st.add_vertex(t00)
				st.set_uv(uv10); st.add_vertex(t10)
				st.set_uv(uv11); st.add_vertex(t11)

				st.set_uv(uv00); st.add_vertex(b00)
				st.set_uv(uv01); st.add_vertex(b01)
				st.set_uv(uv11); st.add_vertex(b11)
				st.set_uv(uv00); st.add_vertex(b00)
				st.set_uv(uv11); st.add_vertex(b11)
				st.set_uv(uv10); st.add_vertex(b10)

	# Outer curved rim edge (uv.x = 1.0 picks up pink border if enabled).
	for i in range(z_segs):
		var ot0: Vector3 = top_grid[i][x_segs]
		var ot1: Vector3 = top_grid[i + 1][x_segs]
		var ob0: Vector3 = bot_grid[i][x_segs]
		var ob1: Vector3 = bot_grid[i + 1][x_segs]
		if side > 0.0:
			st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ot0)
			st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(ob1)
			st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(ot1)
			st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ot0)
			st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ob0)
			st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(ob1)
		else:
			st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ot0)
			st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(ot1)
			st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(ob1)
			st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ot0)
			st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(ob1)
			st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ob0)

	st.generate_normals()
	return st.commit()


func _build_hover_rim_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Closed hourglass contour loop (cosine-spaced near nose/tail for smooth curves).
	var side_segs: int = 24
	var pts: Array[Vector2] = []

	for i in range(side_segs + 1):
		var a: float = float(i) / float(side_segs)
		var u: float = -0.96 * cos(a * PI)
		var hw: float = maxf(_pad_half_width(u), 0.015) * rim_inset
		pts.append(Vector2(hw, u * half_length * rim_inset))

	for i in range(side_segs, -1, -1):
		var a: float = float(i) / float(side_segs)
		var u: float = -0.96 * cos(a * PI)
		var hw: float = maxf(_pad_half_width(u), 0.015) * rim_inset
		pts.append(Vector2(-hw, u * half_length * rim_inset))

	var total: int = pts.size()
	for i in range(total):
		var next: int = (i + 1) % total
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[next]
		var t0 := Vector3(p0.x, rim_top_y, p0.y)
		var t1 := Vector3(p1.x, rim_top_y, p1.y)
		var b0 := Vector3(p0.x, rim_bot_y, p0.y)
		var b1 := Vector3(p1.x, rim_bot_y, p1.y)
		var u0: float = float(i) / float(total)
		var u1: float = float(i + 1) / float(total)

		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b1)
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(t1)

		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t0)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(b0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b1)

	st.generate_normals()
	return st.commit()


func _build_top_surface_material() -> StandardMaterial3D:
	var albedo_img := Image.create_empty(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	var rough_img := Image.create_empty(tex_size, tex_size, false, Image.FORMAT_L8)
	var normal_img := Image.create_empty(tex_size, tex_size, false, Image.FORMAT_RGB8)

	var heights := PackedFloat32Array()
	heights.resize(tex_size * tex_size)

	var cotton_base := Color("#F0E8EC")
	var cyan_zone := Color(0.76, 0.90, 0.95, 1.0)
	var pink_channel := Color(0.95, 0.56, 0.72, 1.0)
	var pink_dot := Color(0.92, 0.42, 0.64, 1.0)

	for py in range(tex_size):
		var v: float = float(py) / float(tex_size - 1)
		var u_len: float = v * 2.0 - 1.0
		var pad_hw: float = maxf(_pad_half_width(u_len), 0.02)
		for px in range(tex_size):
			var u: float = float(px) / float(tex_size - 1)
			var x_world: float = (u - 0.5) * (max_half_width * 2.0)
			var nx_pad: float = absf(x_world) / pad_hw
			var edge_dist: float = maxf(nx_pad, absf(u_len))

			# Base cotton micro-weave.
			var weave: float = sin(u * 130.0) * cos(v * 130.0) * 0.015
			var col: Color = cotton_base.darkened(maxf(0.0, -weave) * 0.6)
			var h: float = 0.5 + weave * 1.4
			var rough: float = 0.88

			# Soft cyan central embossed quilted oval core.
			var oval_d: float = sqrt(pow(nx_pad / 0.58, 2.0) + pow(u_len / 0.60, 2.0))
			if oval_d < 1.0:
				var quilt: float = absf(sin(u * 18.0 + v * 12.0) * sin(u * 18.0 - v * 12.0))
				col = cotton_base.lerp(cyan_zone, 0.42 + quilt * 0.14)
				h += 0.12 * quilt
				rough = lerpf(0.88, 0.76, 0.45)

			# Recessed oval perimeter leak-guard groove.
			var groove_mask: float = absf(oval_d - 0.96)
			if groove_mask < 0.075:
				var g: float = 1.0 - groove_mask / 0.075
				col = col.lerp(cyan_zone.darkened(0.18), g * 0.65)
				h -= 0.42 * g
				rough = lerpf(rough, 0.50, g)

			# Wavy pink inner leak-guard side channels.
			var wave_target: float = 0.62 + 0.06 * sin(u_len * 9.5)
			var chan_mask: float = absf(nx_pad - wave_target)
			if absf(u_len) < 0.76 and chan_mask < 0.055:
				var cm: float = 1.0 - chan_mask / 0.055
				col = col.lerp(pink_channel, cm * 0.78)
				h -= 0.52 * cm
				rough = lerpf(rough, 0.50, cm)

			# Dotted pink heat-sealed rim border hugging the pad contour.
			if edge_dist > 0.78 and edge_dist < 0.93:
				var rim_d: float = absf(edge_dist - 0.855)
				var dots: float = sin(v * 74.0) * cos(u * 38.0)
				if rim_d < 0.045 and dots > 0.15:
					var dm: float = 1.0 - rim_d / 0.045
					col = col.lerp(pink_dot, dm * 0.72)
					h -= 0.36 * dm
					rough = lerpf(rough, 0.50, dm)

			albedo_img.set_pixel(px, py, col)
			rough_img.set_pixel(px, py, Color(rough, rough, rough, 1.0))
			heights[py * tex_size + px] = h

	# Finite-difference tangent-space normal map.
	for py in range(tex_size):
		var ym: int = maxi(py - 1, 0)
		var yp: int = mini(py + 1, tex_size - 1)
		for px in range(tex_size):
			var xm: int = maxi(px - 1, 0)
			var xp: int = mini(px + 1, tex_size - 1)
			var hl: float = heights[py * tex_size + xm]
			var hr: float = heights[py * tex_size + xp]
			var hu: float = heights[ym * tex_size + px]
			var hd: float = heights[yp * tex_size + px]
			var n := Vector3(-(hr - hl) * normal_strength, -(hd - hu) * normal_strength, 1.0).normalized()
			normal_img.set_pixel(px, py, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(albedo_img)
	mat.roughness_texture = ImageTexture.create_from_image(rough_img)
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.normal_enabled = true
	mat.normal_scale = normal_scale
	mat.normal_texture = ImageTexture.create_from_image(normal_img)
	return mat


func _build_bottom_surface_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#E8DCE2")
	mat.roughness = 0.85
	mat.metallic = 0.0
	return mat


func _build_wing_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.82
	mat.metallic = 0.0
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.42, 0.68, 1.0)
	mat.emission_energy_multiplier = 0.14

	if wing_pink_rim:
		var img := Image.create_empty(64, 8, false, Image.FORMAT_RGBA8)
		var base_col := Color("#F2DFE8")
		var edge_col := Color("#F47BB0")
		for py in range(8):
			for px in range(64):
				var tx: float = float(px) / 63.0
				var t: float = clampf((tx - 0.74) / 0.26, 0.0, 1.0)
				img.set_pixel(px, py, base_col.lerp(edge_col, t * t))
		mat.albedo_texture = ImageTexture.create_from_image(img)
	else:
		mat.albedo_color = Color("#F2DFE8")

	return mat


func _build_hover_rim_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = rim_glow_color.lightened(0.12)
	mat.roughness = 0.25
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = rim_glow_color
	mat.emission_energy_multiplier = rim_glow_energy
	return mat
