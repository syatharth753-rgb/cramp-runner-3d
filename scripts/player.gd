extends CharacterBody3D

signal jumped
signal landed(impact_speed: float)
signal boosted

@export var SPEED: float = 14.0
@export var ACCEL: float = 10.0
@export var AIR_DRAG: float = 0.8
@export var TURN_SPEED: float = 2.8
@export var GRAVITY: float = 28.0
@export var JUMP_VELOCITY: float = 11.5
@export var BOOST_VELOCITY: float = 18.0
@export var BOOST_FORWARD: float = 20.0
@export var COYOTE_TIME: float = 0.15
@export var JUMP_BUFFER: float = 0.12
@export var FLIP_DURATION: float = 0.95
@export var MAX_BANK_ANGLE: float = deg_to_rad(22.0)

const BASE_FOV: float = 70.0
const BOOST_FOV: float = 78.0
const AIR_CONTROL_FACTOR: float = 0.35
const BANK_SMOOTH_SPEED: float = 10.0
const RESPAWN_INVULN_TIME: float = 1.0
const SPEED_TRAIL_THRESHOLD: float = 15.0
const HEAVY_LAND_THRESHOLD: float = 14.0

var controls_enabled: bool = true
var invulnerable: bool = false

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _invulnerable_timer: float = 0.0
var _boost_trail_timer: float = 0.0
var _anim_time: float = 0.0
var _was_on_floor: bool = false
var _hoverboard_base_y: float = 0.18
var _string_base_positions: Array[Vector3] = []
var _flash_meshes: Array[MeshInstance3D] = []
var _invuln_overlay_mat: StandardMaterial3D
var _invuln_overlay_active: bool = false

var _flip_tween: Tween
var _fov_tween: Tween
var _shake_tween: Tween

@onready var _visual_root: Node3D = $VisualRoot
@onready var _hoverboard: Node3D = $VisualRoot/Hoverboard
@onready var _speed_trail: CPUParticles3D = $VisualRoot/Hoverboard/SpeedTrail
@onready var _trailing_string: Node3D = $VisualRoot/Avatar/TrailingString
@onready var _spring_arm: SpringArm3D = $SpringArm3D
@onready var _camera: Camera3D = $SpringArm3D/Camera3D


func _ready() -> void:
	_hoverboard_base_y = _hoverboard.position.y
	_camera.fov = BASE_FOV
	_spring_arm.add_excluded_object(get_rid())
	_cache_trailing_string()
	_setup_invuln_flash()


func _physics_process(delta: float) -> void:
	_anim_time += delta

	if _invulnerable_timer > 0.0:
		_invulnerable_timer = maxf(0.0, _invulnerable_timer - delta)
		invulnerable = _invulnerable_timer > 0.0

	if _boost_trail_timer > 0.0:
		_boost_trail_timer = maxf(0.0, _boost_trail_timer - delta)

	var turn_input: float = 0.0
	var throttle_input: float = 0.0
	if controls_enabled:
		turn_input = Input.get_axis("move_right", "move_left")
		throttle_input = Input.get_axis("move_back", "move_forward")
		if turn_input != 0.0:
			rotate_y(turn_input * TURN_SPEED * delta)

	if is_on_floor():
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if controls_enabled and Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	var forward_dir: Vector3 = -global_transform.basis.z
	forward_dir.y = 0.0
	if forward_dir.length_squared() > 0.0001:
		forward_dir = forward_dir.normalized()

	var horiz: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var target_horiz: Vector3 = forward_dir * (throttle_input * SPEED)

	if is_on_floor():
		var ground_blend: float = 1.0 - exp(-ACCEL * delta)
		horiz = horiz.lerp(target_horiz, ground_blend)
	else:
		var horiz_speed: float = horiz.length()
		if horiz_speed > SPEED:
			var drag_blend: float = 1.0 - exp(-AIR_DRAG * delta)
			var dragged_speed: float = lerpf(horiz_speed, SPEED, drag_blend)
			horiz = horiz.normalized() * dragged_speed
		elif controls_enabled and absf(throttle_input) > 0.01:
			var air_blend: float = 1.0 - exp(-ACCEL * AIR_CONTROL_FACTOR * delta)
			horiz = horiz.lerp(target_horiz, air_blend)

	velocity.x = horiz.x
	velocity.z = horiz.z

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and controls_enabled:
		velocity.y = JUMP_VELOCITY
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		AudioManager.play_sfx("jump")
		jumped.emit()
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta

	var pre_move_vy: float = velocity.y
	move_and_slide()

	if is_on_floor() and not _was_on_floor:
		var impact: float = maxf(0.0, -pre_move_vy)
		landed.emit(impact)
		if impact > HEAVY_LAND_THRESHOLD:
			var strength: float = clampf((impact / 28.0) * 0.24, 0.08, 0.28)
			shake_camera(strength, 0.22)
	_was_on_floor = is_on_floor()

	_update_visuals(delta, turn_input)


func apply_boost(forward_dir: Vector3) -> void:
	var dir: Vector3 = Vector3(forward_dir.x, 0.0, forward_dir.z)
	if dir.length_squared() < 0.0001:
		dir = -global_transform.basis.z
		dir.y = 0.0
	dir = dir.normalized()

	velocity.x = dir.x * BOOST_FORWARD
	velocity.z = dir.z * BOOST_FORWARD
	velocity.y = BOOST_VELOCITY
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_boost_trail_timer = FLIP_DURATION

	if _flip_tween != null and _flip_tween.is_valid():
		_flip_tween.kill()
	_visual_root.rotation.x = 0.0
	_flip_tween = create_tween()
	_flip_tween.tween_property(_visual_root, "rotation:x", TAU, FLIP_DURATION) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_flip_tween.tween_callback(func() -> void: _visual_root.rotation.x = 0.0)

	if _fov_tween != null and _fov_tween.is_valid():
		_fov_tween.kill()
	_fov_tween = create_tween()
	_fov_tween.tween_property(_camera, "fov", BOOST_FOV, 0.16) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fov_tween.tween_property(_camera, "fov", BASE_FOV, 0.55) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	boosted.emit()


func shake_camera(intensity: float = 0.18, duration: float = 0.22) -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()

	var steps: int = 5
	var step_dur: float = duration / float(steps)
	_shake_tween = create_tween()
	for i in range(steps):
		var decay: float = 1.0 - (float(i) / float(steps))
		var amp: float = intensity * decay
		var target_h: float = randf_range(-amp, amp)
		var target_v: float = randf_range(-amp, amp)
		_shake_tween.tween_property(_camera, "h_offset", target_h, step_dur)
		_shake_tween.parallel().tween_property(_camera, "v_offset", target_v, step_dur)
	_shake_tween.tween_property(_camera, "h_offset", 0.0, 0.05)
	_shake_tween.parallel().tween_property(_camera, "v_offset", 0.0, 0.05)


func respawn_at(pos: Vector3, yaw: float) -> void:
	if _flip_tween != null and _flip_tween.is_valid():
		_flip_tween.kill()
	if _fov_tween != null and _fov_tween.is_valid():
		_fov_tween.kill()
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()

	velocity = Vector3.ZERO
	global_position = pos
	rotation = Vector3(0.0, yaw, 0.0)
	_visual_root.rotation = Vector3.ZERO
	_camera.fov = BASE_FOV
	_camera.h_offset = 0.0
	_camera.v_offset = 0.0
	_speed_trail.emitting = false
	_boost_trail_timer = 0.0

	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_was_on_floor = false
	_invulnerable_timer = RESPAWN_INVULN_TIME
	invulnerable = true


func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	if not enabled:
		_jump_buffer_timer = 0.0


func _update_visuals(delta: float, turn_input: float) -> void:
	# Gentle hoverboard bobbing.
	_hoverboard.position.y = _hoverboard_base_y + 0.05 * sin(4.0 * _anim_time)

	# Smooth drift banking roll clamped within ±MAX_BANK_ANGLE.
	var target_bank: float = clampf(turn_input * MAX_BANK_ANGLE, -MAX_BANK_ANGLE, MAX_BANK_ANGLE)
	var bank_blend: float = 1.0 - exp(-BANK_SMOOTH_SPEED * delta)
	_visual_root.rotation.z = lerpf(_visual_root.rotation.z, target_bank, bank_blend)

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	_speed_trail.emitting = horiz_speed > SPEED_TRAIL_THRESHOLD or _boost_trail_timer > 0.0

	# Lightweight sinusoidal trail on the 5 string segments behind the avatar.
	var speed_ratio: float = clampf(horiz_speed / SPEED, 0.0, 1.5)
	var wave_amp: float = 0.035 + 0.065 * speed_ratio
	var wave_freq: float = 3.5 + 3.0 * speed_ratio
	var count: int = _string_base_positions.size()
	for i in range(count):
		var seg := _trailing_string.get_child(i) as Node3D
		var base_pos: Vector3 = _string_base_positions[i]
		var falloff: float = float(i + 1) / float(maxi(count, 1))
		var phase: float = _anim_time * wave_freq - float(i) * 0.75
		seg.position.x = base_pos.x + sin(phase) * wave_amp * falloff
		seg.position.y = base_pos.y + cos(phase * 0.85) * (wave_amp * 0.45) * falloff
		seg.position.z = base_pos.z + speed_ratio * 0.04 * falloff

	# Subtle dark-red flashing tint pulse during post-respawn invulnerability.
	if invulnerable:
		var pulse: float = 0.14 + 0.34 * (0.5 + 0.5 * sin(_anim_time * 18.0))
		_invuln_overlay_mat.albedo_color.a = pulse
		if not _invuln_overlay_active:
			_set_invuln_overlay(true)
	elif _invuln_overlay_active:
		_set_invuln_overlay(false)


func _setup_invuln_flash() -> void:
	_invuln_overlay_mat = StandardMaterial3D.new()
	_invuln_overlay_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_invuln_overlay_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_invuln_overlay_mat.albedo_color = Color(0.55, 0.03, 0.08, 0.0)
	_flash_meshes.clear()
	_collect_meshes(_visual_root)


func _collect_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		_flash_meshes.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_meshes(child)


func _set_invuln_overlay(enabled: bool) -> void:
	_invuln_overlay_active = enabled
	var overlay: Material = _invuln_overlay_mat if enabled else null
	for m in _flash_meshes:
		m.material_overlay = overlay


func _cache_trailing_string() -> void:
	_string_base_positions.clear()
	for child in _trailing_string.get_children():
		if child is Node3D:
			_string_base_positions.append(child.position)
