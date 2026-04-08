class_name Main
extends Node2D

## Root scene controller.
## Instantiates the level and HUD, wires the InputHandler, and listens
## for global game events (game over, stage change).

const LEVEL_SCENE := preload("res://scenes/levels/LevelBase.tscn")
const HUD_SCENE := preload("res://scenes/ui/HUD.tscn")

@onready var _level_container: Node2D = $LevelContainer
@onready var _ui_layer: CanvasLayer = $UILayer
@onready var _input_handler: InputHandler = $InputHandler

var _level: LevelController = null


func _ready() -> void:
	_load_level()
	_load_hud()
	GameManager.game_over.connect(_on_game_over)
	GameManager.atp_depleted.connect(_on_atp_depleted)


func _load_level() -> void:
	_level = LEVEL_SCENE.instantiate() as LevelController
	_level_container.add_child(_level)
	_input_handler.initialize(_level)


func _load_hud() -> void:
	var hud := HUD_SCENE.instantiate()
	_ui_layer.add_child(hud)


func _on_atp_depleted() -> void:
	# Raise cortisol sharply when starved of ATP
	NeurotransmitterManager.add_chemical(
		NeurotransmitterManagerClass.Chemical.CORTISOL, 15.0
	)


func _on_game_over() -> void:
	print("Game Over — neural network collapsed.")
	# TODO: show game-over screen / restart prompt
