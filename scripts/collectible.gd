extends Area3D

signal collected(points: int, pos: Vector3)

@export var is_blue_cell: bool = false:
	set(value):
		is_blue_cell = value
		if is_inside_tree():
			_apply_variant_visuals()

@export var red_points: int = 25
@export var blue_points: int = 50
@export var rotate_speed: float = 2.2
@export var bob_amplitude: float = 0.14
@export var bob_speed: float = 3.0

var _anim_time: float = 0.0
var _bob_phase: float = 0.0
var _base_y: float = 0.0
var _is_collected: bool = false

@onready var _visual: Node3D = $Visual
@onready var _outer_disc: MeshInstance3D = $Visual/OuterDisc
@onready var _core_front: MeshInstance3D = $Visual/CoreFront
@onready var _core_back: MeshInstance3D = $Visual/CoreBack


func _ready() -> void:
	_base_y = _visual.position.y
	_bob_phase = (global_position.x * 0.37 + global_position.z * 0.29)
	_apply_variant_visuals()
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _is_collected:
		return
	_anim_time += delta
	_visual.rotation.y += rotate_speed * delta
	_visual.position.y = _base_y + sin(_anim_time * bob_speed + _bob_phase) * bob_amplitude


func _on_body_entered(body: Node3D) -> void:
	if _is_collected:
		return
	if not (body.is_in_group("player") or body.has_method("apply_boost")):
		return

	_is_collected = true
	set_deferred("monitoring", false)
	var pts: int = blue_points if is_blue_cell else red_points
	collected.emit(pts, global_position)

	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3.ONE * 1.45, 0.08) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_visual, "scale", Vector3.ZERO, 0.07) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func _apply_variant_visuals() -> void:
	var outer_mat := StandardMaterial3D.new()
	var core_mat := StandardMaterial3D.new()

	if is_blue_cell:
		outer_mat.albedo_color = Color(0.24, 0.78, 1.0, 1.0)
		outer_mat.roughness = 0.22
		outer_mat.metallic = 0.1
		outer_mat.emission_enabled = true
		outer_mat.emission = Color(0.18, 0.72, 1.0, 1.0)
		outer_mat.emission_energy_multiplier = 1.15

		core_mat.albedo_color = Color(0.08, 0.34, 0.68, 1.0)
		core_mat.roughness = 0.35
		core_mat.emission_enabled = true
		core_mat.emission = Color(0.1, 0.4, 0.78, 1.0)
		core_mat.emission_energy_multiplier = 0.45
	else:
		outer_mat.albedo_color = Color(0.95, 0.16, 0.26, 1.0)
		outer_mat.roughness = 0.24
		outer_mat.metallic = 0.08
		outer_mat.emission_enabled = true
		outer_mat.emission = Color(0.92, 0.12, 0.24, 1.0)
		outer_mat.emission_energy_multiplier = 0.95

		core_mat.albedo_color = Color(0.46, 0.03, 0.09, 1.0)
		core_mat.roughness = 0.38
		core_mat.emission_enabled = true
		core_mat.emission = Color(0.5, 0.04, 0.1, 1.0)
		core_mat.emission_energy_multiplier = 0.3

	_outer_disc.material_override = outer_mat
	_core_front.material_override = core_mat
	_core_back.material_override = core_mat
