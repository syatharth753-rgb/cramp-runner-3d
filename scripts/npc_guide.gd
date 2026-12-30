extends Node3D

@export var dialogue_text: String = "Keep gliding!"
@export var show_distance: float = 22.0
@export var bob_amplitude: float = 0.055
@export var bob_speed: float = 2.4

var _anim_time: float = 0.0
var _player: Node3D
var _visual_base_y: float = 0.0

@onready var _visual: Node3D = $Visual
@onready var _speech_label: Label3D = $SpeechLabel


func _ready() -> void:
	_visual_base_y = _visual.position.y
	_speech_label.text = dialogue_text
	_speech_label.visible = false
	_player = get_tree().get_first_node_in_group("player") as Node3D


func _process(delta: float) -> void:
	_anim_time += delta
	_visual.position.y = _visual_base_y + sin(_anim_time * bob_speed) * bob_amplitude

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		return

	var dist: float = global_position.distance_to(_player.global_position)
	_speech_label.visible = dist <= show_distance
	if _speech_label.visible:
		var t: float = clampf((show_distance - dist) / 4.0, 0.0, 1.0)
		_speech_label.modulate.a = t
		_speech_label.outline_modulate.a = t
