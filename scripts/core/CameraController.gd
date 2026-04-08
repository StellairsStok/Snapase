class_name CameraController
extends Camera2D

## Microscope-style pan and zoom navigation.
## Attach to the Camera2D node in Main.tscn.
## Middle-mouse drag to pan; scroll wheel or WASD/arrows to pan/zoom.

@export var pan_speed: float = 400.0    # px/sec via keyboard
@export var zoom_speed: float = 0.12    # zoom factor per scroll tick
@export var zoom_min: float = 0.3
@export var zoom_max: float = 3.0

var _is_mid_dragging: bool = false
var _drag_start_screen: Vector2 = Vector2.ZERO
var _drag_start_pos: Vector2 = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_MIDDLE:
				_is_mid_dragging = mb.pressed
				if _is_mid_dragging:
					_drag_start_screen = mb.position
					_drag_start_pos = global_position
			MOUSE_BUTTON_WHEEL_UP:
				if mb.pressed:
					_zoom_at(mb.position, zoom_speed)
					get_viewport().set_input_as_handled()
			MOUSE_BUTTON_WHEEL_DOWN:
				if mb.pressed:
					_zoom_at(mb.position, -zoom_speed)
					get_viewport().set_input_as_handled()

	elif event is InputEventMouseMotion and _is_mid_dragging:
		var motion := event as InputEventMouseMotion
		global_position = _drag_start_pos + (_drag_start_screen - motion.position) / zoom.x
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_action_pressed("pan_left"):
		dir.x -= 1.0
	if Input.is_action_pressed("pan_right"):
		dir.x += 1.0
	if Input.is_action_pressed("pan_up"):
		dir.y -= 1.0
	if Input.is_action_pressed("pan_down"):
		dir.y += 1.0
	if dir != Vector2.ZERO:
		global_position += dir.normalized() * pan_speed * delta / zoom.x


func _zoom_at(screen_pos: Vector2, delta_zoom: float) -> void:
	var old_zoom := zoom.x
	var new_zoom := clampf(old_zoom * (1.0 + delta_zoom), zoom_min, zoom_max)
	if is_equal_approx(old_zoom, new_zoom):
		return
	var vp_center := get_viewport_rect().size * 0.5
	var world_before := (screen_pos - vp_center) / old_zoom + global_position
	zoom = Vector2(new_zoom, new_zoom)
	var world_after := (screen_pos - vp_center) / new_zoom + global_position
	global_position += world_before - world_after
