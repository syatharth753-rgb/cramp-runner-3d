extends CanvasLayer

const BASE_ALPHA_NORMAL: float = 0.72
const BASE_ALPHA_PRESSED: float = 1.0
const PRESSED_SCALE: float = 0.92
const DIRECTIONAL_HIT_PADDING: float = 6.0
const ACTION_HIT_PADDING: float = 8.0
const RESTART_HIT_PADDING: float = 4.0

@export var force_show_in_editor: bool = false:
	set(value):
		force_show_in_editor = value
		if is_inside_tree() and not Engine.is_editor_hint():
			_update_visibility()

var _button_entries: Array[Dictionary] = []

@onready var _move_forward_slot: Control = $BottomLeft/MoveForward
@onready var _move_back_slot: Control = $BottomLeft/MoveBack
@onready var _move_left_slot: Control = $BottomLeft/MoveLeft
@onready var _move_right_slot: Control = $BottomLeft/MoveRight
@onready var _jump_slot: Control = $BottomRight/JumpButton
@onready var _restart_slot: Control = $TopRight/RestartButton


func _ready() -> void:
	_setup_button(_move_forward_slot, DIRECTIONAL_HIT_PADDING)
	_setup_button(_move_back_slot, DIRECTIONAL_HIT_PADDING)
	_setup_button(_move_left_slot, DIRECTIONAL_HIT_PADDING)
	_setup_button(_move_right_slot, DIRECTIONAL_HIT_PADDING)
	_setup_button(_jump_slot, ACTION_HIT_PADDING)
	_setup_button(_restart_slot, RESTART_HIT_PADDING)
	_update_visibility()


func _update_visibility() -> void:
	var should_show: bool = force_show_in_editor or _is_touch_environment()
	visible = should_show
	var mode: Node.ProcessMode = Node.PROCESS_MODE_INHERIT if should_show else Node.PROCESS_MODE_DISABLED
	for child: Node in get_children():
		child.process_mode = mode
	if not should_show:
		_reset_button_visuals()


func _is_touch_environment() -> bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()


func _setup_button(slot: Control, hit_padding: float) -> void:
	var button: TouchScreenButton = slot.get_node("TouchButton") as TouchScreenButton
	var visual: Panel = slot.get_node("Visual") as Panel
	var icon: Node2D = slot.get_node_or_null("Icon") as Node2D
	var label: Label = slot.get_node_or_null("Label") as Label

	var normal_style: StyleBox = visual.get_theme_stylebox("panel")
	var pressed_style: StyleBoxFlat = null
	if normal_style is StyleBoxFlat:
		var duplicated: StyleBoxFlat = (normal_style as StyleBoxFlat).duplicate() as StyleBoxFlat
		duplicated.bg_color = Color(
			minf(duplicated.bg_color.r + 0.16, 1.0),
			minf(duplicated.bg_color.g + 0.12, 1.0),
			minf(duplicated.bg_color.b + 0.14, 1.0),
			minf(duplicated.bg_color.a + 0.24, 0.92)
		)
		duplicated.border_color = Color(
			minf(duplicated.border_color.r + 0.1, 1.0),
			minf(duplicated.border_color.g + 0.1, 1.0),
			minf(duplicated.border_color.b + 0.1, 1.0),
			1.0
		)
		pressed_style = duplicated

	# Duplicate shape so resizing one button never mutates shared shapes.
	if button.shape is CircleShape2D:
		button.shape = (button.shape as CircleShape2D).duplicate() as CircleShape2D

	_sync_button_layout(slot, button, visual, icon, label, hit_padding)

	var entry: Dictionary = {
		"slot": slot,
		"button": button,
		"visual": visual,
		"icon": icon,
		"label": label,
		"normal_style": normal_style,
		"pressed_style": pressed_style,
		"hit_padding": hit_padding,
	}
	_button_entries.append(entry)
	_set_button_pressed_visual(entry, false)

	slot.resized.connect(func() -> void: _sync_button_layout(slot, button, visual, icon, label, hit_padding))
	button.pressed.connect(func() -> void: _set_button_pressed_visual(entry, true))
	button.released.connect(func() -> void: _set_button_pressed_visual(entry, false))


func _sync_button_layout(
	slot: Control,
	button: TouchScreenButton,
	visual: Panel,
	icon: Node2D,
	label: Label,
	hit_padding: float
) -> void:
	var center: Vector2 = slot.size * 0.5
	visual.pivot_offset = center
	button.position = center
	if icon != null:
		icon.position = center
	if label != null:
		label.pivot_offset = center
	if button.shape is CircleShape2D:
		var circle: CircleShape2D = button.shape as CircleShape2D
		circle.radius = minf(slot.size.x, slot.size.y) * 0.5 + hit_padding


func _set_button_pressed_visual(entry: Dictionary, is_down: bool) -> void:
	var visual: Panel = entry["visual"] as Panel
	var icon: Node2D = entry["icon"] as Node2D
	var label: Label = entry["label"] as Label
	var target_style: StyleBox = entry["pressed_style"] as StyleBox if is_down else entry["normal_style"] as StyleBox
	var target_alpha: float = BASE_ALPHA_PRESSED if is_down else BASE_ALPHA_NORMAL
	var target_scale: Vector2 = Vector2(PRESSED_SCALE, PRESSED_SCALE) if is_down else Vector2.ONE
	if target_style != null:
		visual.add_theme_stylebox_override("panel", target_style)
	visual.modulate.a = target_alpha
	visual.scale = target_scale
	if icon != null:
		icon.modulate.a = target_alpha
		icon.scale = target_scale
	if label != null:
		label.modulate.a = target_alpha
		label.scale = target_scale


func _reset_button_visuals() -> void:
	for entry: Dictionary in _button_entries:
		_set_button_pressed_visual(entry, false)
