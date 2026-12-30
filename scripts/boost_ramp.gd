extends Area3D

signal ramp_triggered

@export var cooldown_time: float = 0.35

var _cooldown_remaining: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _cooldown_remaining > 0.0:
		_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)


func _on_body_entered(body: Node3D) -> void:
	if _cooldown_remaining > 0.0:
		return
	if body.is_in_group("player") or body.has_method("apply_boost"):
		_cooldown_remaining = cooldown_time
		var launch_dir: Vector3 = global_transform.basis.z * -1.0
		launch_dir.y = 0.0
		if launch_dir.length_squared() > 0.0001:
			launch_dir = launch_dir.normalized()
		body.apply_boost(launch_dir)
		ramp_triggered.emit()
