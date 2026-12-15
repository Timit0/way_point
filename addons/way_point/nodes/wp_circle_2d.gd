@tool
extends CanvasLayer
class_name WpCircle2D

const DEFAULT_RADIUS: float = 32.0
const DEFAULT_COLOR: Color = Color(1.0, 0.5, 0.0, 0.9)
const LINE_WIDTH: float = 2.0
const SEGMENTS: int = 64

## Position in world (global) coordinates.
var position: Vector2 = Vector2.ZERO:
	set(value):
		if position == value:
			return
		position = value
		_redraw()

## Radius in world units.
var radius: float = DEFAULT_RADIUS:
	set(value):
		if is_equal_approx(radius, value):
			return
		radius = value
		_redraw()

var color: Color = DEFAULT_COLOR:
	set(value):
		if color == value:
			return
		color = value
		_redraw()

var _draw_circle: Node2D
var _target: Area2D = null


func _init() -> void:
	# Follow the viewport camera so the position is a world position.
	follow_viewport_enabled = true


func _ready() -> void:
	_draw_circle = Node2D.new()
	_draw_circle.draw.connect(_on_draw)
	add_child(_draw_circle)
	_draw_circle.queue_redraw()


func _process(_delta: float) -> void:
	if _target == null:
		return
	if is_instance_valid(_target) and _target.is_inside_tree():
		refresh()
	else:
		queue_free() # the area is gone


## Manual setup (no area to follow).
func set_param(new_position: Vector2 = Vector2.ZERO, new_radius: float = DEFAULT_RADIUS, new_color: Color = DEFAULT_COLOR) -> void:
	position = new_position
	radius = new_radius
	color = new_color


## Follows [param area]: position and radius are kept in sync automatically.
func setup(area: Area2D, new_color: Color = DEFAULT_COLOR) -> void:
	_target = area
	color = new_color
	refresh()


## Recomputes position and radius from the followed area.
func refresh() -> void:
	if _target == null or not is_instance_valid(_target):
		return
	position = _target.global_position
	radius = _compute_radius(_target)


## Approximate radius of an Area2D (biggest collision shape wins), with global scale.
func _compute_radius(area: Area2D) -> float:
	var result := 0.0
	for child in area.get_children():
		if not child is CollisionShape2D:
			continue
		var cs := child as CollisionShape2D
		if cs.shape == null:
			continue
		var s := cs.global_scale
		var scale_factor := maxf(absf(s.x), absf(s.y))
		var r := 0.0
		if cs.shape is CircleShape2D:
			r = (cs.shape as CircleShape2D).radius
		elif cs.shape is RectangleShape2D:
			r = (cs.shape as RectangleShape2D).size.length() * 0.5
		elif cs.shape is CapsuleShape2D:
			r = (cs.shape as CapsuleShape2D).height * 0.5
		else:
			r = cs.shape.get_rect().size.length() * 0.5
		result = maxf(result, r * scale_factor)
	return result if result > 0.0 else DEFAULT_RADIUS


func _redraw() -> void:
	# Setters can be called before _ready().
	if is_instance_valid(_draw_circle):
		_draw_circle.queue_redraw()


func _on_draw() -> void:
	_draw_circle.draw_arc(position, radius, 0.0, TAU, SEGMENTS, color, LINE_WIDTH, true)
