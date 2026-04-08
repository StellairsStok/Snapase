class_name InputHandler
extends Node

## Translates player mouse and keyboard input into in-game actions.
##
## Modes:
##   SELECT       – left-click to select/stimulate a neuron; Space to fire charge
##   PLACE_NEURON – left-click empty grid cell to place a new neuron (N key)
##   DRAW_AXON    – click source neuron, then target neuron to connect (C key)
##
## Right-click / Escape always cancels back to SELECT mode.

signal neuron_placed(neuron: NeuralNode)
signal axon_drawn(axon: AxonPath)
signal neuron_selected(neuron: NeuralNode)
signal mode_changed(new_mode: int)

enum Mode { SELECT, PLACE_NEURON, DRAW_AXON }

var current_mode: Mode = Mode.SELECT
var _level: LevelController = null
var _selected_neuron: NeuralNode = null
var _axon_source: NeuralNode = null


func initialize(level: LevelController) -> void:
	_level = level


func set_mode(mode: Mode) -> void:
	# Clean up axon-source highlight
	if _axon_source and is_instance_valid(_axon_source):
		_axon_source.set_selected(false)
	_axon_source = null
	# Deselect when leaving SELECT mode
	if mode != Mode.SELECT and _selected_neuron and is_instance_valid(_selected_neuron):
		_selected_neuron.set_selected(false)
		_selected_neuron = null
	current_mode = mode
	mode_changed.emit(current_mode)


func _unhandled_input(event: InputEvent) -> void:
	if not _level:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed:
			return
		# Skip middle-mouse — handled by CameraController
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_handle_left_click(mb.position)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			set_mode(Mode.SELECT)
			get_viewport().set_input_as_handled()

	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed:
			return
		match key.physical_keycode:
			KEY_ESCAPE:
				set_mode(Mode.SELECT)
			KEY_N:
				set_mode(Mode.PLACE_NEURON)
			KEY_C:
				set_mode(Mode.DRAW_AXON)
			KEY_SPACE:
				# Stimulate selected neuron with a charge pulse
				if _selected_neuron and is_instance_valid(_selected_neuron):
					_selected_neuron.receive_charge(0.6)
					get_viewport().set_input_as_handled()


func _handle_left_click(screen_pos: Vector2) -> void:
	var world_pos := _screen_to_world(screen_pos)
	var nearby := _level.get_neuron_at_world_pos(world_pos)

	match current_mode:
		Mode.SELECT:
			_select_neuron(nearby)

		Mode.PLACE_NEURON:
			if not nearby:
				var n := _level.add_neuron(world_pos)
				if n:
					neuron_placed.emit(n)
			else:
				# Clicking existing neuron in place mode selects it instead
				set_mode(Mode.SELECT)
				_select_neuron(nearby)

		Mode.DRAW_AXON:
			if not nearby:
				return
			if not _axon_source:
				# First click — set source
				_axon_source = nearby
				nearby.set_selected(true)
			elif _axon_source == nearby:
				# Clicked source again — cancel
				nearby.set_selected(false)
				_axon_source = null
			else:
				# Second click — draw axon source→target
				_create_axon(_axon_source, nearby)
				_axon_source.set_selected(false)
				_axon_source = null
				set_mode(Mode.SELECT)


func _select_neuron(neuron: NeuralNode) -> void:
	if _selected_neuron and is_instance_valid(_selected_neuron):
		_selected_neuron.set_selected(false)
	_selected_neuron = neuron
	if neuron and is_instance_valid(neuron):
		neuron.set_selected(true)
		neuron_selected.emit(neuron)


func _create_axon(source: NeuralNode, target: NeuralNode) -> void:
	if not source.can_accept_connection() or not target.can_accept_connection():
		return
	var axon := AxonPath.new()
	_level.get_axon_layer().add_child(axon)
	if axon.build_path(source, target):
		axon_drawn.emit(axon)
	else:
		axon.queue_free()


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos
