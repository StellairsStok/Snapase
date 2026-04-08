class_name ActionPotential
extends Node2D

## The glowing signal particle that travels along axon paths.
## Speed is modulated by dopamine concentration.

signal reached_target(potential: ActionPotential)
signal signal_lost(potential: ActionPotential)

@export var base_speed: float = 200.0  # pixels per second
@export var charge_payload: float = 0.5

var _path: PackedVector2Array = PackedVector2Array()
var _current_index: int = 0
var _target_node: NeuralNode = null

@onready var _glow: PointLight2D = get_node_or_null("PointLight2D") as PointLight2D


func initialize(path: PackedVector2Array, target: NeuralNode) -> void:
	_path = path
	_target_node = target
	if _path.size() > 0:
		position = _path[0]
		_current_index = 0


func _draw() -> void:
	# Bright amber core
	draw_circle(Vector2.ZERO, 6.0, Color(1.0, 0.92, 0.3, 1.0))
	# Soft glow halo
	draw_circle(Vector2.ZERO, 14.0, Color(1.0, 0.78, 0.1, 0.28))


func _process(delta: float) -> void:
	if _path.is_empty() or _current_index >= _path.size() - 1:
		return

	var speed_mult: float = NeurotransmitterManager.get_speed_multiplier()
	var speed := base_speed * speed_mult
	var target_point := _path[_current_index + 1]
	var distance := global_position.distance_to(target_point)

	if distance < speed * delta:
		global_position = target_point
		_current_index += 1
		if _current_index >= _path.size() - 1:
			_arrive()
	else:
		global_position = global_position.move_toward(target_point, speed * delta)


func _arrive() -> void:
	if is_instance_valid(_target_node):
		_target_node.receive_charge(charge_payload)
	reached_target.emit(self)
	queue_free()
