@tool
@icon("res://addons/way_point/icon/wp.svg")
class_name Wp
extends Node

@export var enabled: bool = true
## Must be an Area node ([Area2D] or [Area3D]). You can assign multiple areas.
## Reaching any single area marks all of them as reached.
@export var wp_area: Array[Node] = []:
	set(value):
		wp_area = value
		update_configuration_warnings()
		# Editor preview: rebuild if the list changed while circles are shown.
		if Engine.is_editor_hint() and is_inside_tree() and not circles.is_empty():
			remove_circles()
			create_circles()

signal _something_reach_point(who: Node, point: Wp)

## Contains [WpCircle2D] (for Area2D) or [WpCircle3D] (for Area3D).
var circles: Array[Node] = []

# Editor preview: circles are visible while at least one of these is true.
var _selected_self: bool = false
var _selected_by_route: bool = false

var _place_in_route = null
var _label_font_size: int


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		var selection := EditorInterface.get_selection()
		if not selection.selection_changed.is_connected(_on_selection_changed):
			selection.selection_changed.connect(_on_selection_changed)


func _exit_tree() -> void:
	if Engine.is_editor_hint():
		var selection := EditorInterface.get_selection()
		if selection.selection_changed.is_connected(_on_selection_changed):
			selection.selection_changed.disconnect(_on_selection_changed)
		_selected_self = false
		_selected_by_route = false
		remove_circles()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	for node in wp_area:
		_connect_zone(node)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if wp_area.is_empty():
		warnings.append("Add at least one Area2D or Area3D to 'wp_area'.")
	for node in wp_area:
		if node == null:
			warnings.append("An entry in 'wp_area' is empty.")
		elif not (node is Area2D or node is Area3D):
			warnings.append("'%s' must be an Area2D or an Area3D." % node.name)
	return warnings


func _on_entered(who: Node) -> void:
	if not enabled:
		return
	WayPointSignalSingleton.emit_signal("_something_reach_point", who, self)
	emit_signal("_something_reach_point", who, self)


func _connect_zone(node: Node) -> void:
	if node is Area2D:
		var area := node as Area2D
		area.body_entered.connect(_on_entered)
		area.area_entered.connect(_on_entered)
	elif node is Area3D:
		var area := node as Area3D
		area.body_entered.connect(_on_entered)
		area.area_entered.connect(_on_entered)
	else:
		push_warning("Wp: '%s' is neither an Area2D nor an Area3D." % node)


# ---------------------------------------------------------------------------
# Editor preview (all the drawing logic lives in WpCircle2D / WpCircle3D)
# ---------------------------------------------------------------------------

func _on_selection_changed() -> void:
	var selected_nodes := EditorInterface.get_selection().get_selected_nodes()
	_selected_self = self in selected_nodes
	_refresh_preview()


## Called by [WpRoute] when the route is selected (true) or deselected (false).
func set_route_preview(value: bool, place = null) -> void:
	_selected_by_route = value
	_place_in_route = place
	_refresh_preview()
	
	
func set_route_font_size(value: int):
	_label_font_size = value


func _refresh_preview() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	if _selected_self:
		remove_circles()
		if circles.is_empty():
			create_circles()
	elif _selected_by_route:
		remove_circles()
		if circles.is_empty():
			if _place_in_route != null:
				create_circles_from_routes(_place_in_route)
			else :
				create_circles()
	else:
		remove_circles()

func create_circles() -> void:
	for area in wp_area:
		if area is Area2D:
			var circle := WpCircle2D.new()
			circle.name = "WpCircle2D"
			add_child(circle)
			circle.setup(area as Area2D)
			circles.push_back(circle)
		elif area is Area3D:
			var circle := WpCircle3D.new()
			circle.name = "WpCircle3D"
			add_child(circle) # must be in the tree before setup (global position)
			circle.setup(area as Area3D)
			circles.push_back(circle)


func create_circles_from_routes(place = null) -> void:
	for area in wp_area:
		if area is Area2D:
			var circle := WpCircle2D.new()
			circle.name = "WpCircle2D"
			add_child(circle)
			circle.setup(area as Area2D)

			# Label container
			var container := CenterContainer.new()
			container.name = "WpLabelContainer"
			container.size = Vector2(100, 100)

			# Use the same global coordinates as WpCircle2D
			container.position = circle.position - container.size / 2.0

			container.mouse_filter = Control.MOUSE_FILTER_IGNORE

			# Label
			var label := Label.new()
			label.name = "WpLabel"
			label.text = str(place)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

			# Text style
			label.add_theme_color_override("font_color", Color.WHITE)
			label.add_theme_color_override("font_outline_color", Color.BLACK)
			label.add_theme_constant_override("outline_size", 4)
			label.add_theme_font_size_override("font_size", _label_font_size)

			container.add_child(label)
			circle.add_child(container)

			circles.push_back(circle)

		elif area is Area3D:
			var circle := WpCircle3D.new()
			circle.name = "WpCircle3D"
			add_child(circle)
			circle.setup(area as Area3D)

			# 3D Label
			var label := Label3D.new()
			label.name = "WpLabel3D"
			label.text = str(place)
			label.font_size = _label_font_size
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.position = area.global_position

			# Text style
			label.modulate = Color.WHITE
			label.outline_modulate = Color.BLACK
			label.outline_size = 8

			add_child(label)
			circles.push_back(circle)
			circles.push_back(label)



func remove_circles() -> void:
	for circle in circles:
		if is_instance_valid(circle):
			circle.queue_free()
	circles = []
