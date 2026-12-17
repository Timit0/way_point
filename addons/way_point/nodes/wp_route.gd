@tool
@icon("res://addons/way_point/icon/wp_route.svg")
class_name WpRoute
extends Node


@export var enabled: bool = true
@export_category("Node to link")
## All assigned [Wp] nodes form the route.
## Make sure to place them in the exact order of traversal inside the [Array].
@export var wp_array: Array[Wp] = []:
	set(value):
		# Remove this route's preview from the old Wps only.
		_clear_preview()
		wp_array = value
		update_configuration_warnings()
		_on_selection_changed()

## List of [Node]s allowed to trigger and receive updates from this route.
## Each node has its own independent progression.
@export var valid_node: Array[Node] = []:
	set(value):
		valid_node = value
		update_configuration_warnings()

@export_category("Lap options")
## If [code]true[/code], the [Wp] path forms a closed loop,
## connecting the last waypoint back to the first.
@export var loop: bool = false:
	set(value):
		loop = value
		reset_reached()

## If [code]true[/code], you need to reach the points in order.
@export var order_is_important: bool = true:
	set(value):
		order_is_important = value
		notify_property_list_changed()

## If [code]true[/code], reaching checkpoints in the wrong order cancels the lap.
@export var reset_lap_if_wrong_order_reached: bool = false

@export_category("Debug options")
## Show the [Wp] place in [WpRoute] (in the [Wp] [Array]).
@export var show_number_in_cirle: bool = true:
	set(value):
		show_number_in_cirle = value
		_on_selection_changed()
		notify_property_list_changed()

## Change the font of the nomber in the circle.
@export_range(1, 1000, 1, "or_greater") var label_font_size: int = 50:
	set(value):
		label_font_size = value
		_on_selection_changed()

# Each player has its own checkpoint progression.
# reached_point[who] = { wp1: true, wp2: false, ... }
var reached_point: Dictionary[Node, Dictionary] = {}


signal _somebody_valid_reach_point(who: Node, route: WpRoute, point: Wp)
signal _lap_canceled(who: Node, route: WpRoute, at: Wp)
signal _lap_done(who: Node, route: WpRoute)

# --------------------------------------------------
# Initialization
# --------------------------------------------------

func _validate_property(property: Dictionary) -> void:
	if property.name == "reset_lap_if_wrong_order_reached" and not order_is_important:
		property.usage = PROPERTY_USAGE_NO_EDITOR
	if property.name == "label_font_size" and not show_number_in_cirle:
		property.usage = PROPERTY_USAGE_NO_EDITOR


func _enter_tree() -> void:
	WayPointSignalSingleton.connect("_something_reach_point", _on_something_reach_point)
	if Engine.is_editor_hint():
		var selection := EditorInterface.get_selection()
		if not selection.selection_changed.is_connected(_on_selection_changed):
			selection.selection_changed.connect(_on_selection_changed)


func _ready() -> void:
	reset_reached()


func _exit_tree() -> void:
	WayPointSignalSingleton.disconnect("_something_reach_point", _on_something_reach_point)
	if Engine.is_editor_hint():
		var selection := EditorInterface.get_selection()
		if selection.selection_changed.is_connected(_on_selection_changed):
			selection.selection_changed.disconnect(_on_selection_changed)
		_clear_preview()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()

	if wp_array.is_empty():
		warnings.append("Add at least one Wp in 'wp_array'.")
	if valid_node.is_empty():
		warnings.append("Add at least one valid node in 'valid_node'.")
	for wp in wp_array:
		if wp == null:
			warnings.append("An entry in 'wp_array' is empty.")
	return warnings


# --------------------------------------------------
# Player progression
# --------------------------------------------------


func _get_player_progress(who: Node) -> Dictionary:
	if not reached_point.has(who):
		reset_player_progress(who)
	return reached_point[who]


func reset_player_progress(who: Node) -> void:
	var progress: Dictionary = {}

	for wp in wp_array:
		if wp != null:
			progress[wp] = false
	reached_point[who] = progress


# --------------------------------------------------
# Checkpoint detection
# --------------------------------------------------


func _on_something_reach_point(who: Node, point: Wp) -> void:
	if not enabled:
		return
	if not valid_node.has(who) or not wp_array.has(point):
		return
	# Notify valid checkpoint detection.
	WayPointSignalSingleton.emit_signal("_somebody_valid_reach_point", who, self, point)
	emit_signal("_somebody_valid_reach_point", who, self, point)

	if order_is_important:
		_handle_ordered_point(who, point)
	else:
		_handle_unordered_point(who, point)


# --------------------------------------------------
# Ordered checkpoints
# --------------------------------------------------


func _handle_ordered_point(who: Node, point: Wp) -> void:
	var index := wp_array.find(point)
	if index == -1:
		return

	var progress := _get_player_progress(who)
	# Handle returning to the starting checkpoint.
	if index == 0 and progress.get(point, false):
		if loop and are_all_points_been_reached(progress):
			complete_lap(who)
			return
		if reset_lap_if_wrong_order_reached:
			reset_player_progress(who)
			if loop:
				reached_point[who][point] = true
			emit_lap_canceled(who, point)
		return
	# Ignore checkpoints that have already been reached.
	if progress.get(point, false):
		if reset_lap_if_wrong_order_reached:
			reset_player_progress(who)
			emit_lap_canceled(who, point)
		return
	# Test the new state without modifying the current progression.
	var candidate: Dictionary = progress.duplicate()
	candidate[point] = true
	if not are_point_reached_in_order(candidate):
		if reset_lap_if_wrong_order_reached:
			reset_player_progress(who)
			emit_lap_canceled(who, point)
		return
	# Save the checkpoint for this player only.
	progress[point] = true
	# In non-loop mode, reaching the last checkpoint completes the lap.
	if are_all_points_been_reached(progress) and not loop:
		complete_lap(who)


# --------------------------------------------------
# Unordered checkpoints
# --------------------------------------------------


func _handle_unordered_point(who: Node, point: Wp) -> void:
	var progress := _get_player_progress(who)
	var index := wp_array.find(point)

	if index == -1:
		return
	# Mark the checkpoint as reached for this player.
	progress[point] = true
	# In loop mode, wait for the starting checkpoint to complete the lap.
	if loop:
		if index == 0 and are_all_points_been_reached(progress):
			complete_lap(who)
		return
	# In non-loop mode, complete the lap when all checkpoints are reached.
	if are_all_points_been_reached(progress):
		complete_lap(who)


# --------------------------------------------------
# Lap management
# --------------------------------------------------


func complete_lap(who: Node) -> void:
	WayPointSignalSingleton.emit_signal("_lap_done", who, self)
	emit_signal("_lap_done", who, self)
	# Reset only the player who completed the lap.
	reset_player_progress(who)
	# Mark the starting checkpoint as reached for the next lap.
	if loop and not wp_array.is_empty():
		var first := wp_array[0]
		if first != null:
			reached_point[who][first] = true


func emit_lap_canceled(who: Node, point: Wp) -> void:
	WayPointSignalSingleton.emit_signal("_lap_canceled", who, self, point)
	emit_signal("_lap_canceled", who, self, point)


# --------------------------------------------------
# Validation
# --------------------------------------------------


func are_all_points_been_reached(points: Dictionary) -> bool:
	for wp in wp_array:
		if wp == null or not points.get(wp, false):
			return false
	return true


func are_point_reached_in_order(points: Dictionary) -> bool:
	var found_unreached := false

	for wp in wp_array:
		if wp == null:
			continue
		if not points.get(wp, false):
			found_unreached = true
		elif found_unreached:
			return false
	return true


# --------------------------------------------------
# Reset
# --------------------------------------------------


func reset_reached() -> void:
	# Reset all players (used when the route configuration changes).
	reached_point.clear()

	for who in valid_node:
		if who != null:
			reset_player_progress(who)


# --------------------------------------------------
# Editor preview
# --------------------------------------------------


func _on_selection_changed() -> void:
	if not Engine.is_editor_hint():
		return

	var selected_nodes := EditorInterface.get_selection().get_selected_nodes()
	var is_selected := self in selected_nodes
	var i: int = 0
	for wp in wp_array:
		if wp != null and is_instance_valid(wp):
			i += 1
			var place = i if show_number_in_cirle else null
			wp.set_route_preview(self, is_selected, place, label_font_size)


## Withdraws this route's preview request from all its Wps.
func _clear_preview() -> void:
	if not Engine.is_editor_hint():
		return
	for wp in wp_array:
		if wp != null and is_instance_valid(wp):
			wp.set_route_preview(self, false)


# --------------------------------------------------
# Func for user
# --------------------------------------------------


## Adds a node to the list of valid nodes.
func add_valid_node(node: Node) -> void:
	if node == null or valid_node.has(node):
		return
	valid_node.append(node)


## Adds a waypoint to the route without resetting existing progress.
func add_wp(wp: Wp) -> void:
	if wp == null or wp_array.has(wp):
		return

	wp_array.append(wp)
	# Add the new waypoint to each player's progression.
	for who in reached_point:
		reached_point[who][wp] = false
