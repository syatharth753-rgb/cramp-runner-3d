extends CanvasLayer

signal play_pressed
signal play_again_pressed
signal mute_toggled(muted: bool)

var _muted: bool = false
var _toast_tween: Tween
var _wipeout_tween: Tween

@onready var _score_label: Label = $TopLeft/ScoreLabel
@onready var _checkpoint_label: Label = $TopLeft/CheckpointLabel
@onready var _bonus_label: Label = $TopLeft/BonusLabel
@onready var _malus_label: Label = $TopLeft/MalusLabel
@onready var _timer_label: Label = $TopRight/TimerLabel
@onready var _mute_button: Button = $TopRight/MuteButton
@onready var _toast_label: Label = $ToastLabel
@onready var _wipeout_overlay: Control = $WipeoutOverlay
@onready var _wipeout_flash: ColorRect = $WipeoutOverlay/FlashRect
@onready var _pad_silhouette: Control = $WipeoutOverlay/CenterContainer/PadSilhouette
@onready var _start_panel: PanelContainer = $StartPanel
@onready var _play_button: Button = $StartPanel/VBox/PlayButton
@onready var _victory_panel: PanelContainer = $VictoryPanel
@onready var _v_score_label: Label = $VictoryPanel/VBox/ScoreValue
@onready var _v_bonus_label: Label = $VictoryPanel/VBox/BonusValue
@onready var _v_malus_label: Label = $VictoryPanel/VBox/MalusValue
@onready var _v_time_label: Label = $VictoryPanel/VBox/TimeValue
@onready var _play_again_button: Button = $VictoryPanel/VBox/PlayAgainButton


func _ready() -> void:
	_toast_label.visible = false
	_wipeout_overlay.visible = false
	_victory_panel.visible = false
	_start_panel.visible = true

	_play_button.pressed.connect(func() -> void: play_pressed.emit())
	_play_again_button.pressed.connect(_on_play_again_pressed)
	_mute_button.pressed.connect(_on_mute_button_pressed)


func update_stats(score: int, checkpoint_num: int, total_checkpoints: int, bonus: int, malus: int) -> void:
	_score_label.text = "Score: %d" % score
	_checkpoint_label.text = "Checkpoint: %d / %d" % [checkpoint_num, total_checkpoints]
	_bonus_label.text = "Bonus: %d" % bonus
	_malus_label.text = "Malus: %d" % malus


func set_time(seconds: float) -> void:
	_timer_label.text = format_time(seconds)


func set_muted(muted: bool) -> void:
	_muted = muted
	_mute_button.text = "Muted (M)" if _muted else "Mute (M)"


func show_start_panel(show: bool) -> void:
	_start_panel.visible = show


func show_victory(score: int, bonus: int, malus: int, final_time: float) -> void:
	_v_score_label.text = "Score: %d" % score
	_v_bonus_label.text = "Bonus: %d" % bonus
	_v_malus_label.text = "Malus: %d" % malus
	_v_time_label.text = "Time: %s" % format_time(final_time)
	_victory_panel.visible = true


func show_toast(text: String, color: Color) -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()

	_toast_label.text = text
	_toast_label.modulate = Color(color.r, color.g, color.b, 1.0)
	_toast_label.scale = Vector2(0.55, 0.55)
	_toast_label.visible = true

	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_label, "scale", Vector2(1.16, 1.16), 0.12) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_property(_toast_label, "scale", Vector2.ONE, 0.08) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_toast_tween.tween_interval(0.32)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.58) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_toast_tween.tween_callback(func() -> void: _toast_label.visible = false)


func play_wipeout(duration: float = 0.8) -> void:
	if _wipeout_tween != null and _wipeout_tween.is_valid():
		_wipeout_tween.kill()

	_wipeout_overlay.visible = true
	_wipeout_flash.color = Color(0.76, 0.04, 0.14, 0.0)
	_pad_silhouette.modulate.a = 0.0
	_pad_silhouette.scale = Vector2(0.72, 0.72)

	var t_in: float = duration * 0.22
	var t_hold: float = duration * 0.38
	var t_out: float = duration * 0.40

	_wipeout_tween = create_tween()
	_wipeout_tween.set_parallel(true)
	_wipeout_tween.tween_property(_wipeout_flash, "color:a", 0.94, t_in) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_wipeout_tween.tween_property(_pad_silhouette, "modulate:a", 1.0, t_in) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_wipeout_tween.tween_property(_pad_silhouette, "scale", Vector2(1.04, 1.04), t_in) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_wipeout_tween.chain().tween_interval(t_hold)

	_wipeout_tween.chain().set_parallel(true)
	_wipeout_tween.tween_property(_wipeout_flash, "color:a", 0.0, t_out) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_wipeout_tween.tween_property(_pad_silhouette, "modulate:a", 0.0, t_out) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_wipeout_tween.tween_property(_pad_silhouette, "scale", Vector2(0.92, 0.92), t_out)

	_wipeout_tween.chain().tween_callback(func() -> void: _wipeout_overlay.visible = false)


func format_time(seconds: float) -> String:
	var total: float = maxf(0.0, seconds)
	var mins: int = int(total / 60.0)
	var secs: int = int(total) % 60
	var hundredths: int = int((total - floor(total)) * 100.0)
	return "%02d:%02d.%02d" % [mins, secs, hundredths]


func _on_mute_button_pressed() -> void:
	AudioManager.toggle_mute()
	set_muted(AudioManager.is_muted)
	mute_toggled.emit(AudioManager.is_muted)


func _on_play_again_pressed() -> void:
	play_again_pressed.emit()
	get_tree().reload_current_scene()
