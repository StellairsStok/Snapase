extends Control

## HUD controller: connects to GameManager and NeurotransmitterManager
## signals to update progress bars with smooth tweens.

@onready var atp_bar: ProgressBar = $MarginContainer/TopBar/ATPBar
@onready var cortisol_bar: ProgressBar = $MarginContainer/TopBar/CortisolBar
@onready var stage_label: Label = $MarginContainer/TopBar/StageLabel


func _ready() -> void:
	GameManager.atp_changed.connect(_on_atp_changed)
	GameManager.stage_changed.connect(_on_stage_changed)
	NeurotransmitterManager.cortisol_changed.connect(_on_cortisol_changed)
	_setup_bar_styles()


func _setup_bar_styles() -> void:
	# ATP bar — teal
	var atp_fill := StyleBoxFlat.new()
	atp_fill.bg_color = Constants.TEAL
	atp_fill.corner_radius_top_left = 4
	atp_fill.corner_radius_top_right = 4
	atp_fill.corner_radius_bottom_left = 4
	atp_fill.corner_radius_bottom_right = 4
	atp_bar.add_theme_stylebox_override("fill", atp_fill)

	var atp_bg := StyleBoxFlat.new()
	atp_bg.bg_color = Color(0.05, 0.1, 0.15, 0.6)
	atp_bg.corner_radius_top_left = 4
	atp_bg.corner_radius_top_right = 4
	atp_bg.corner_radius_bottom_left = 4
	atp_bg.corner_radius_bottom_right = 4
	atp_bar.add_theme_stylebox_override("background", atp_bg)

	# Cortisol bar — magenta/crimson
	var cortisol_fill := StyleBoxFlat.new()
	cortisol_fill.bg_color = Constants.WARNING_MAGENTA
	cortisol_fill.corner_radius_top_left = 4
	cortisol_fill.corner_radius_top_right = 4
	cortisol_fill.corner_radius_bottom_left = 4
	cortisol_fill.corner_radius_bottom_right = 4
	cortisol_bar.add_theme_stylebox_override("fill", cortisol_fill)

	var cortisol_bg := StyleBoxFlat.new()
	cortisol_bg.bg_color = Color(0.05, 0.1, 0.15, 0.6)
	cortisol_bg.corner_radius_top_left = 4
	cortisol_bg.corner_radius_top_right = 4
	cortisol_bg.corner_radius_bottom_left = 4
	cortisol_bg.corner_radius_bottom_right = 4
	cortisol_bar.add_theme_stylebox_override("background", cortisol_bg)


func _on_atp_changed(new_value: float) -> void:
	var tween := create_tween()
	tween.tween_property(atp_bar, "value", new_value, 0.3).set_ease(Tween.EASE_OUT)


func _on_cortisol_changed(new_value: float) -> void:
	var tween := create_tween()
	tween.tween_property(cortisol_bar, "value", new_value, 0.3).set_ease(Tween.EASE_OUT)


func _on_stage_changed(_new_stage: int) -> void:
	stage_label.text = GameManager.get_stage_name()
