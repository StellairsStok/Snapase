class_name NeuralNode
extends Node2D

## Base class for all neuron hub nodes.
## Manages activation state, charge accumulation, signal firing,
## visual rendering, and selection highlight.

signal activated(node: NeuralNode)
signal charge_changed(new_charge: float)

enum NodeType { SENSORY, MOTOR, INTERNEURON }

@export var node_type: NodeType = NodeType.INTERNEURON
@export var activation_threshold: float = 1.0
@export var charge_decay_rate: float = 0.1
@export var max_connections: int = 6

var current_charge: float = 0.0
var is_activated: bool = false
var is_selected: bool = false
var grid_position: Vector2i = Vector2i.ZERO
var connected_axons: Array[Node] = []

@onready var _glow: PointLight2D = get_node_or_null("PointLight2D") as PointLight2D


func _ready() -> void:
	grid_position = GridManager.world_to_grid(global_position)


func _process(delta: float) -> void:
	if current_charge > 0.0 and not is_activated:
		current_charge = maxf(current_charge - charge_decay_rate * delta, 0.0)
		charge_changed.emit(current_charge)
		queue_redraw()


func _draw() -> void:
	var base_color := _get_type_color()

	# Outer soft halo
	draw_circle(Vector2.ZERO, 34.0, Color(base_color.r, base_color.g, base_color.b, 0.2))
	# Core fill
	draw_circle(Vector2.ZERO, 26.0, base_color)

	# Charge fill overlay (amber, grows with charge level)
	if current_charge > 0.0:
		var ratio := minf(current_charge / activation_threshold, 1.0)
		draw_circle(Vector2.ZERO, 26.0 * ratio, Color(0.95, 0.65, 0.1, ratio * 0.65))

	# Activation flash
	if is_activated:
		draw_circle(Vector2.ZERO, 30.0, Color(1.0, 1.0, 0.85, 0.55))

	# Selection ring
	if is_selected:
		draw_arc(Vector2.ZERO, 38.0, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.9), 2.5)


func _get_type_color() -> Color:
	match node_type:
		NodeType.SENSORY:
			return Color(0.1, 0.6, 0.95, 1.0)   # Cyan-blue
		NodeType.MOTOR:
			return Color(0.95, 0.45, 0.1, 1.0)  # Amber-orange
		NodeType.INTERNEURON:
			return Color(0.15, 0.78, 0.56, 1.0) # Teal-green
	return Color(0.15, 0.78, 0.56, 1.0)


func receive_charge(amount: float) -> void:
	current_charge = minf(current_charge + amount, activation_threshold * 1.5)
	charge_changed.emit(current_charge)
	queue_redraw()
	if current_charge >= activation_threshold and not is_activated:
		_fire()


func _fire() -> void:
	is_activated = true
	activated.emit(self)
	if _glow:
		_glow.energy = 4.0
	queue_redraw()
	await get_tree().create_timer(0.2).timeout
	is_activated = false
	current_charge = 0.0
	if _glow:
		_glow.energy = 1.5
	charge_changed.emit(current_charge)
	queue_redraw()


func set_selected(selected: bool) -> void:
	is_selected = selected
	if _glow:
		_glow.modulate.a = 0.7 if selected else 1.0
	queue_redraw()


func can_accept_connection() -> bool:
	return connected_axons.size() < max_connections


func add_connection(axon: Node) -> void:
	if can_accept_connection():
		connected_axons.append(axon)


func remove_connection(axon: Node) -> void:
	connected_axons.erase(axon)
