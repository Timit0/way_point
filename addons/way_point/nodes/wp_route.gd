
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
		wp_array = value
		update_configuration_warnings()
		reset_reached()

## List of [Node]s allowed to trigger and receive updates from this route.
## Make sure their collision layers and masks are configured correctly.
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

## If [code]true[/code], you need to reached the points in order.
## The lap will no be canceled.
@export var order_is_important: bool = true:
	set(value):
		order_is_important = value
		notify_property_list_changed()

## If [code]true[/code], if you don't reached the points in order,
## te lap wll be canceled
@export var reset_lap_if_wrong_order_reached: bool = false

var reached_point: Dictionary[Node, bool] = {}

# Indicates whether the starting checkpoint has already been reached.
var loop_started: bool = false

signal _somebody_valid_reach_point(who: Node, route: WpRoute, point: Wp)
signal _lap_canceled(who: Node, route: WpRoute, at: Wp)
signal _lap_done(who: Node, route: WpRoute)


func _validate_property(property: Dictionary) -> void:
	if property.name == "reset_lap_if_wrong_order_reached" and not order_is_important:
		property.usage = PROPERTY_USAGE_NO_EDITOR


func _enter_tree() -> void:
	WayPointSignalSingleton.connect("_something_reach_point", _on_something_reach_point)


func _ready() -> void:
	reset_reached()


func _exit_tree() -> void:
	WayPointSignalSingleton.disconnect("_something_reach_point", _on_something_reach_point)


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


func _on_something_reach_point(who: Node, point: Wp) -> void:
	if not enabled:
		return

	if not valid_node.has(who) or not wp_array.has(point):
		return

	WayPointSignalSingleton.emit_signal(
		"_somebody_valid_reach_point", who, self, point
	)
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

	# Handle returning to the starting checkpoint.
	if index == 0 and reached_point.get(point, false):
		if loop and are_all_points_been_reached(reached_point):
			complete_lap(who)
			return
		if reset_lap_if_wrong_order_reached:
			reset_reached()
			reached_point[point] = true
			loop_started = true
			emit_lap_canceled(who, point)
		return
	# Ignore checkpoints that have already been reached.
	if reached_point.get(point, false):
		if reset_lap_if_wrong_order_reached:
			reset_reached()
			emit_lap_canceled(who, point)
		return
	# Test the new state without modifying the current progression.
	var candidate: Dictionary[Node, bool] = reached_point.duplicate()
	candidate[point] = true

	if not are_point_reached_in_order(candidate):
		if reset_lap_if_wrong_order_reached:
			reset_reached()
			emit_lap_canceled(who, point)
		return

	reached_point[point] = true

	if index == 0:
		loop_started = true
	# In non-loop mode, reaching the last checkpoint completes the lap.
	if are_all_points_been_reached(reached_point) and not loop:
		complete_lap(who)


# --------------------------------------------------
# Unordered checkpoints
# --------------------------------------------------


func _handle_unordered_point(who: Node, point: Wp) -> void:
	# Mark the checkpoint as reached.
	reached_point[point] = true
	# In loop mode, wait for the starting checkpoint to complete the lap.
	if loop:
		var index := wp_array.find(point)
		if index == 0 and loop_started:
			if are_all_points_been_reached(reached_point):
				complete_lap(who)
			return
		if index == 0:
			loop_started = true
		return

	# In non-loop mode, complete the lap when all checkpoints are reached.
	if are_all_points_been_reached(reached_point):
		complete_lap(who)


# --------------------------------------------------
# Lap management
# --------------------------------------------------

func complete_lap(who: Node) -> void:
	WayPointSignalSingleton.emit_signal("_lap_done", who, self)
	self.emit_signal("_lap_done", who, self)
	reset_reached()
	# Mark the starting checkpoint as reached for the next lap.
	if loop and not wp_array.is_empty():
		var first := wp_array[0]
		if first != null:
			reached_point[first] = true
			loop_started = true


func emit_lap_canceled(who: Node, point: Wp) -> void:
	WayPointSignalSingleton.emit_signal("_lap_canceled", who, self, point)
	emit_signal("_lap_canceled", who, self, point)


# --------------------------------------------------
# Validation
# --------------------------------------------------

func are_all_points_been_reached(points: Dictionary[Node, bool]) -> bool:
	for wp in wp_array:
		if wp == null or not points.get(wp, false):
			return false
	return true


func are_point_reached_in_order(points: Dictionary[Node, bool]) -> bool:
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
	reached_point.clear()
	loop_started = false

	for wp in wp_array:
		if wp != null:
			reached_point[wp] = false
