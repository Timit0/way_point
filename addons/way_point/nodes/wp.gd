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
		_refresh_preview()

signal _something_reach_point(who: Node, point: Wp)

## Contains [WpCircle2D] (for Area2D) or [WpCircle3D] (for Area3D), and 3D labels.
var circles: Array[Node] = []

# Editor preview: circles are visible if this Wp is selected,
# or if at least one selected route requests them.
var _selected_self: bool = false
## Selected routes containing this Wp: { route: { "place": ..., "font_size": ... } }
var _selecting_routes: Dictionary = {}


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
		_selecting_routes.clear()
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
func set_route_preview(route: Node, value: bool, place = null, font_size: int = 50) -> void:
	if value:
		_selecting_routes[route] = {"place": place, "font_size": font_size}
	else:
		_selecting_routes.erase(route)
	_refresh_preview()


func _refresh_preview() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return

	remove_circles()
	if not _selected_self and _selecting_routes.is_empty():
		return

	var places := PackedStringArray()
	var font_size: int = 50
	if not _selected_self:
		for data in _selecting_routes.values():
			if data["place"] != null:
				places.append(str(data["place"]))
				font_size = maxi(1, data["font_size"])

	# Several selected routes: the label shows "3 / 1".
	create_circles(" / ".join(places), font_size)


## Creates one circle per area, with a label if [param text] is not empty.
func create_circles(text: String = "", font_size: int = 50) -> void:
	for area in wp_area:
		if area is Area2D:
			var circle := WpCircle2D.new()
			circle.name = "WpCircle2D"
			add_child(circle)
			circle.setup(area as Area2D)
			circles.push_back(circle)
			if not text.is_empty():
				_add_label_2d(circle, text, font_size)
		elif area is Area3D:
			var circle := WpCircle3D.new()
			circle.name = "WpCircle3D"
			add_child(circle) # must be in the tree before setup (global position)
			circle.setup(area as Area3D)
			circles.push_back(circle)
			if not text.is_empty():
				_add_label_3d(area as Area3D, text, font_size)


func _add_label_2d(circle: Node, text: String, font_size: int) -> void:
	var container := CenterContainer.new()
	container.name = "WpLabelContainer"
	container.size = Vector2(100, 100)
	# Use the same global coordinates as WpCircle2D.
	container.position = circle.position - container.size / 2.0
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var label := Label.new()
	label.name = "WpLabel"
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", font_size)

	container.add_child(label)
	circle.add_child(container)


func _add_label_3d(area: Area3D, text: String, font_size: int) -> void:
	var label := Label3D.new()
	label.name = "WpLabel3D"
	label.text = text
	label.font_size = font_size
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color.WHITE
	label.outline_modulate = Color.BLACK
	label.outline_size = 8

	add_child(label)
	label.global_position = area.global_position
	circles.push_back(label)


func remove_circles() -> void:
	for circle in circles:
		if is_instance_valid(circle):
			circle.queue_free()
	circles = []
	
	## Registers an [Area2D] or [Area3D] on this [Wp].
func add_area(area: Node) -> void:
	if not (area is Area2D or area is Area3D) or wp_area.has(area):
		return
	wp_area.append(area)
	# If _ready() has already run, connect the area now.
	# Otherwise, _ready() will do it.
	if is_node_ready() and not Engine.is_editor_hint():
		_connect_zone(area)
