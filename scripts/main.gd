extends Node3D

signal checkpoint_reached(index: int)
signal course_finished
signal player_wiped_out
signal score_changed(new_score: int)

enum GameState { READY, PLAYING, WIPING_OUT, VICTORY }

const COLLECTIBLE_SCENE: PackedScene = preload("res://scenes/collectible.tscn")
const BOOST_ARC_TIMES: Array[float] = [0.2, 0.4, 0.6, 0.8, 1.0]
const BOOST_ARC_VY: float = 18.0
const BOOST_ARC_GRAVITY_HALF: float = 14.0
const BOOST_ARC_EFF_SPEED: float = 17.5
const BOOST_BONUS_POINTS: int = 100
const WIPEOUT_DURATION: float = 0.8

const TOAST_CYAN := Color(0.28, 0.94, 1.0, 1.0)
const TOAST_RED := Color(0.98, 0.14, 0.24, 1.0)

var state: GameState = GameState.READY
var score: int = 0
var bonus_count: int = 0
var malus_count: int = 0
var run_time: float = 0.0
var current_checkpoint_index: int = 0
var total_checkpoints: int = 3
var current_checkpoint_pos: Vector3 = Vector3(0.0, 0.5, 4.0)
var current_checkpoint_yaw: float = 0.0

var _reached_checkpoints: Dictionary = {}
var _wipeout_seq: int = 0

@onready var _player: CharacterBody3D = $Player
@onready var _hazard_area: Area3D = $Arena/HazardArea
@onready var _checkpoints_root: Node3D = $Checkpoints
@onready var _finish_portal: Area3D = $FinishPortal
@onready var _track_root: Node3D = $Track
@onready var _boost_ramps_root: Node3D = $Track/BoostRamps
@onready var _coral_pillars_mm: MultiMeshInstance3D = $Props/CoralPillars
@onready var _coral_rings_mm: MultiMeshInstance3D = $Props/CoralPillars/RibRings
@onready var _floating_cells_mm: MultiMeshInstance3D = $Props/FloatingCells
@onready var _collectibles_root: Node3D = $Collectibles
@onready var _hud: CanvasLayer = $HUD


func _ready() -> void:
	_apply_procedural_track_materials()
	_populate_coral_pillars()
	_populate_floating_cells()
	_populate_collectibles()
	_setup_checkpoints()
	_setup_boost_ramps()

	_player.set_controls_enabled(false)
	_player.boosted.connect(_on_player_boosted)
	_hazard_area.body_entered.connect(_on_hazard_body_entered)
	_finish_portal.body_entered.connect(_on_finish_body_entered)

	_hud.play_pressed.connect(_on_play_pressed)
	_hud.mute_toggled.connect(_on_hud_mute_toggled)
	_hud.set_muted(AudioManager.is_muted)
	_hud.show_start_panel(true)
	_hud.set_time(0.0)
	_sync_hud_stats()


func _process(delta: float) -> void:
	if state == GameState.PLAYING:
		run_time += delta
		_hud.set_time(run_time)


func _physics_process(_delta: float) -> void:
	# Failsafe against extreme tunneling or leaving HazardArea bounds.
	if state == GameState.PLAYING and _player.global_position.y < -3.0:
		_on_hazard_body_entered(_player)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute"):
		AudioManager.toggle_mute()
		_hud.set_muted(AudioManager.is_muted)
		return

	if event.is_action_pressed("restart"):
		if state == GameState.VICTORY:
			get_tree().reload_current_scene()
			return
		if state == GameState.READY:
			return
		_wipeout_seq += 1
		state = GameState.PLAYING
		_player.respawn_at(current_checkpoint_pos, current_checkpoint_yaw)
		_player.set_controls_enabled(true)
		print("[CrampRunner] Manual restart -> respawn at ", current_checkpoint_pos)


func _on_play_pressed() -> void:
	if state != GameState.READY:
		return
	state = GameState.PLAYING
	_hud.show_start_panel(false)
	_player.set_controls_enabled(true)


func _on_hud_mute_toggled(muted: bool) -> void:
	AudioManager.set_muted(muted)


func _on_player_boosted() -> void:
	score += BOOST_BONUS_POINTS
	bonus_count += 1
	score_changed.emit(score)
	_sync_hud_stats()
	_hud.show_toast("BONUS!", TOAST_CYAN)
	AudioManager.play_sfx("boost")


func _sync_hud_stats() -> void:
	_hud.update_stats(score, current_checkpoint_index + 1, total_checkpoints, bonus_count, malus_count)


func _setup_checkpoints() -> void:
	var idx: int = 0
	for child in _checkpoints_root.get_children():
		if child is Area3D:
			var cp := child as Area3D
			var cp_index: int = idx
			if cp_index == 0:
				var marker := cp.get_node("RespawnPoint") as Marker3D
				current_checkpoint_index = 0
				current_checkpoint_pos = marker.global_position
				current_checkpoint_yaw = marker.global_rotation.y
				_reached_checkpoints[cp_index] = true
				_set_checkpoint_ring_reached(cp)
			cp.body_entered.connect(func(body: Node3D) -> void: _on_checkpoint_entered(body, cp, cp_index))
			idx += 1
	total_checkpoints = maxi(idx, 1)


func _setup_boost_ramps() -> void:
	for child in _boost_ramps_root.get_children():
		if child.has_signal("ramp_triggered"):
			var ramp_name: String = child.name
			child.ramp_triggered.connect(func() -> void:
				print("[CrampRunner] BoostRamp triggered: ", ramp_name))


func _populate_collectibles() -> void:
	var lane_items: Array = [
		[Vector3(0.0, 1.0, 1.5), false],
		[Vector3(0.0, 1.0, -1.0), false],
		[Vector3(0.0, 1.0, -3.5), false],
		[Vector3(0.0, 0.8, -28.0), false],
		[Vector3(1.2, 1.0, -43.3), false],
		[Vector3(-1.0, 1.0, -56.0), false],
		[Vector3(1.0, 1.0, -68.1), false],
		[Vector3(1.0, 2.0, -79.4), true],
		[Vector3(2.0, 2.0, -91.9), false],
		[Vector3(10.0, 2.0, -91.9), false],
		[Vector3(18.0, 1.75, -91.9), true],
		[Vector3(26.0, 1.25, -91.9), false],
		[Vector3(35.0, 1.0, -91.9), false],
		[Vector3(45.0, 1.0, -78.4), false],
		[Vector3(47.0, 1.2, -61.9), false],
		[Vector3(49.0, 1.4, -46.0), true],
		[Vector3(47.0, 1.2, -30.5), false],
		[Vector3(45.0, 1.0, -17.5), false],
	]
	for item in lane_items:
		_spawn_collectible(item[0], item[1])

	for child in _boost_ramps_root.get_children():
		if child is Node3D:
			var ramp := child as Node3D
			var launch_dir: Vector3 = -ramp.global_transform.basis.z
			launch_dir.y = 0.0
			launch_dir = launch_dir.normalized()
			var lip_origin: Vector3 = ramp.global_position + launch_dir * 2.4 + Vector3(0.0, 1.6, 0.0)
			for i in range(BOOST_ARC_TIMES.size()):
				var t: float = BOOST_ARC_TIMES[i]
				var pos: Vector3 = lip_origin + launch_dir * (BOOST_ARC_EFF_SPEED * t)
				pos.y = lip_origin.y + BOOST_ARC_VY * t - BOOST_ARC_GRAVITY_HALF * t * t
				_spawn_collectible(pos, i == 2)


func _spawn_collectible(pos: Vector3, is_blue: bool) -> void:
	var c := COLLECTIBLE_SCENE.instantiate() as Area3D
	c.position = pos
	c.set("is_blue_cell", is_blue)
	c.collected.connect(_on_collectible_collected)
	_collectibles_root.add_child(c)


func _on_collectible_collected(points: int, _pos: Vector3) -> void:
	score += points
	score_changed.emit(score)
	_sync_hud_stats()
	AudioManager.play_sfx("collect")


func _populate_coral_pillars() -> void:
	var pillar_specs: Array = [
		[Vector3(-12.5, -2.0, 3.0), 1.6, 18.0],
		[Vector3(-15.5, -2.0, -5.0), 1.2, 13.0],
		[Vector3(12.0, -2.0, -1.0), 1.7, 20.0],
		[Vector3(15.0, -2.0, -14.0), 1.3, 15.0],
		[Vector3(-12.5, -2.0, -18.0), 1.8, 22.0],
		[Vector3(-11.0, -2.0, -35.0), 1.5, 19.0],
		[Vector3(11.5, -2.0, -40.0), 1.6, 17.0],
		[Vector3(-11.5, -2.0, -52.0), 1.9, 24.0],
		[Vector3(12.0, -2.0, -61.0), 1.4, 16.0],
		[Vector3(-10.5, -2.0, -74.0), 1.7, 21.0],
		[Vector3(11.5, -2.0, -82.0), 1.5, 18.0],
		[Vector3(16.0, -2.0, -102.5), 1.8, 24.0],
		[Vector3(28.0, -2.0, -103.5), 1.4, 19.0],
		[Vector3(18.0, -2.0, -80.5), 1.3, 16.0],
		[Vector3(31.0, -2.0, -81.0), 1.6, 20.0],
		[Vector3(58.5, -2.0, -82.0), 1.9, 25.0],
		[Vector3(60.0, -2.0, -56.0), 1.6, 20.0],
		[Vector3(35.0, -2.0, -58.0), 1.5, 18.0],
		[Vector3(34.0, -2.0, -35.0), 1.8, 22.0],
		[Vector3(59.0, -2.0, -28.0), 1.5, 19.0],
		[Vector3(33.5, -2.0, 1.0), 1.7, 23.0],
		[Vector3(58.0, -2.0, 4.0), 1.6, 21.0],
		[Vector3(32.5, -2.0, 22.0), 2.0, 26.0],
		[Vector3(59.5, -2.0, 21.0), 1.8, 24.0],
	]

	var pillar_mesh := CylinderMesh.new()
	pillar_mesh.top_radius = 0.72
	pillar_mesh.bottom_radius = 1.15
	pillar_mesh.height = 1.0
	pillar_mesh.radial_segments = 10
	pillar_mesh.rings = 1

	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.92, 0.44, 0.56, 1.0)
	pillar_mat.roughness = 0.68
	pillar_mat.emission_enabled = true
	pillar_mat.emission = Color(0.55, 0.14, 0.28, 1.0)
	pillar_mat.emission_energy_multiplier = 0.28
	pillar_mesh.material = pillar_mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = pillar_mesh
	mm.instance_count = pillar_specs.size()

	var ring_transforms: Array[Transform3D] = []
	for i in range(pillar_specs.size()):
		var base_pos: Vector3 = pillar_specs[i][0]
		var rad_scale: float = pillar_specs[i][1]
		var h: float = pillar_specs[i][2]
		var t := Transform3D()
		t.basis = Basis.from_scale(Vector3(rad_scale, h, rad_scale))
		t.origin = base_pos + Vector3(0.0, h * 0.5, 0.0)
		mm.set_instance_transform(i, t)

		for k in range(3):
			var frac: float = 0.22 + float(k) * 0.26
			var ring_scale: float = rad_scale * lerpf(1.12, 0.85, frac)
			var rt := Transform3D()
			rt.basis = Basis.from_scale(Vector3(ring_scale, 1.0, ring_scale))
			rt.origin = base_pos + Vector3(0.0, h * frac, 0.0)
			ring_transforms.append(rt)

	_coral_pillars_mm.multimesh = mm

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.72
	ring_mesh.outer_radius = 1.08
	ring_mesh.rings = 10
	ring_mesh.ring_segments = 6

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.98, 0.62, 0.72, 1.0)
	ring_mat.roughness = 0.58
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.75, 0.24, 0.42, 1.0)
	ring_mat.emission_energy_multiplier = 0.35
	ring_mesh.material = ring_mat

	var ring_mm := MultiMesh.new()
	ring_mm.transform_format = MultiMesh.TRANSFORM_3D
	ring_mm.mesh = ring_mesh
	ring_mm.instance_count = ring_transforms.size()
	for i in range(ring_transforms.size()):
		ring_mm.set_instance_transform(i, ring_transforms[i])

	_coral_rings_mm.multimesh = ring_mm


func _populate_floating_cells() -> void:
	var cell_count: int = 30
	var rng := RandomNumberGenerator.new()
	rng.seed = 47021

	var cell_mesh := SphereMesh.new()
	cell_mesh.radius = 1.0
	cell_mesh.height = 2.0
	cell_mesh.radial_segments = 12
	cell_mesh.rings = 8

	var cell_mat := StandardMaterial3D.new()
	cell_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cell_mat.albedo_color = Color(0.94, 0.14, 0.26, 0.56)
	cell_mat.roughness = 0.14
	cell_mat.metallic = 0.08
	cell_mat.emission_enabled = true
	cell_mat.emission = Color(0.85, 0.08, 0.2, 1.0)
	cell_mat.emission_energy_multiplier = 0.45
	cell_mesh.material = cell_mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cell_mesh
	mm.instance_count = cell_count

	for i in range(cell_count):
		var angle: float = (TAU / float(cell_count)) * float(i) + rng.randf_range(-0.14, 0.14)
		var radius: float = rng.randf_range(76.0, 114.0)
		var pos := Vector3(cos(angle) * radius, rng.randf_range(6.0, 28.0), sin(angle) * radius)
		var s: float = rng.randf_range(1.1, 3.6)
		var t := Transform3D()
		t.basis = Basis.from_scale(Vector3(s, s * rng.randf_range(0.7, 1.0), s))
		t.origin = pos
		mm.set_instance_transform(i, t)

	_floating_cells_mm.multimesh = mm


func _on_checkpoint_entered(body: Node3D, cp: Area3D, cp_index: int) -> void:
	if not _is_player(body):
		return
	var marker := cp.get_node("RespawnPoint") as Marker3D
	current_checkpoint_pos = marker.global_position
	current_checkpoint_yaw = marker.global_rotation.y
	if cp_index > current_checkpoint_index:
		current_checkpoint_index = cp_index
	if not _reached_checkpoints.has(cp_index):
		_reached_checkpoints[cp_index] = true
		_set_checkpoint_ring_reached(cp)
		AudioManager.play_sfx("checkpoint")
		checkpoint_reached.emit(cp_index)
	_sync_hud_stats()


func _set_checkpoint_ring_reached(cp: Area3D) -> void:
	var ring := cp.get_node_or_null("RingVisual") as MeshInstance3D
	if ring == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.78, 0.88, 0.78)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.35
	mat.emission_enabled = true
	mat.emission = Color(0.18, 0.72, 0.86, 1.0)
	mat.emission_energy_multiplier = 0.45
	ring.material_override = mat


func _on_hazard_body_entered(body: Node3D) -> void:
	if not _is_player(body) or state != GameState.PLAYING:
		return
	if "invulnerable" in body and body.invulnerable:
		return

	state = GameState.WIPING_OUT
	_wipeout_seq += 1
	var my_seq: int = _wipeout_seq

	_player.set_controls_enabled(false)
	malus_count += 1
	_sync_hud_stats()
	_hud.show_toast("MALUS!", TOAST_RED)
	_hud.play_wipeout(WIPEOUT_DURATION)
	_player.shake_camera(0.32, 0.38)
	AudioManager.play_sfx("malus")
	player_wiped_out.emit()

	await get_tree().create_timer(WIPEOUT_DURATION).timeout
	if not is_inside_tree() or my_seq != _wipeout_seq or state != GameState.WIPING_OUT:
		return

	_player.respawn_at(current_checkpoint_pos, current_checkpoint_yaw)
	_player.set_controls_enabled(true)
	state = GameState.PLAYING


func _on_finish_body_entered(body: Node3D) -> void:
	if not _is_player(body) or state == GameState.VICTORY:
		return
	state = GameState.VICTORY
	_wipeout_seq += 1
	_player.set_controls_enabled(false)
	_hud.show_victory(score, bonus_count, malus_count, run_time)
	AudioManager.play_sfx("victory")
	course_finished.emit()


func _is_player(body: Node3D) -> bool:
	return body == _player or body.is_in_group("player")


func _apply_procedural_track_materials() -> void:
	var charcoal_mat := _build_charcoal_crack_material()
	var pink_pad_mat := _build_pink_glow_pad_material()

	var charcoal_groups: Array[Node] = [
		_track_root.get_node("StartPlatform"),
		_track_root.get_node("CrackedIslands"),
		_track_root.get_node("SolidSegments"),
	]
	for group_node in charcoal_groups:
		_assign_material_recursive(group_node, charcoal_mat)

	_assign_material_recursive(_track_root.get_node("PinkGlowPads"), pink_pad_mat)


func _assign_material_recursive(root_node: Node, mat: Material) -> void:
	if root_node is MeshInstance3D:
		(root_node as MeshInstance3D).material_override = mat
	for child in root_node.get_children():
		_assign_material_recursive(child, mat)


func _build_charcoal_crack_material() -> StandardMaterial3D:
	var size: int = 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var base := Color("#353035")
	var dark_seam := Color(0.11, 0.09, 0.11, 1.0)
	var light_speck := Color(0.25, 0.22, 0.25, 1.0)

	for y in range(size):
		for x in range(size):
			var u: float = float(x) / float(size)
			var v: float = float(y) / float(size)
			var c: Color = base
			var grain: float = sin(u * 42.0 + v * 17.0) * cos(v * 39.0 - u * 13.0)
			if grain > 0.45:
				c = base.lerp(light_speck, 0.35)
			var edge_seam: bool = (x < 3 or x >= size - 3 or y < 3 or y >= size - 3)
			var diag1: float = absf((u * 2.0 - 1.0) + (v * 2.0 - 1.0) * 0.55 + sin(v * 12.0) * 0.08)
			var diag2: float = absf((u * 2.0 - 1.0) * 0.45 - (v * 2.0 - 1.0) + cos(u * 11.0) * 0.07)
			if edge_seam or diag1 < 0.04 or diag2 < 0.036:
				c = dark_seam
			img.set_pixel(x, y, c)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.86
	mat.metallic = 0.02
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.22, 0.22, 0.22)
	return mat


func _build_pink_glow_pad_material() -> StandardMaterial3D:
	var w: int = 128
	var h: int = 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var core := Color(0.98, 0.46, 0.68, 1.0)
	var rim := Color(1.0, 0.78, 0.88, 1.0)
	var accent := Color(0.58, 0.92, 1.0, 1.0)

	for y in range(h):
		var ny: float = absf((float(y) / float(h - 1)) * 2.0 - 1.0)
		for x in range(w):
			var nx: float = absf((float(x) / float(w - 1)) * 2.0 - 1.0)
			var c: Color = core
			if ny > 0.82 or nx > 0.86:
				c = rim
			elif absf(ny - 0.52) < 0.06 or absf(sin(nx * 9.0)) < 0.09:
				c = core.lerp(accent, 0.42)
			img.set_pixel(x, y, c)

	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.28
	mat.metallic = 0.06
	mat.emission_enabled = true
	mat.emission_texture = tex
	mat.emission = Color(1.0, 0.35, 0.62, 1.0)
	mat.emission_energy_multiplier = 0.7
	return mat
