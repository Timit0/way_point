
@tool
@icon("res://addons/way_point/icon/wp_route.svg")
class_name WpRoute
extends Node

@export var enabled: bool = true

@export_category("Node to link")
@export var wp_array: Array[Wp] = []:
	set(value):
		wp_array = value
		update_configuration_warnings()

@export var valid_node: Array[Node] = []:
	set(value):
		valid_node = value
		update_configuration_warnings()
		
@export_category("Options of lap")
@export var order_is_important: bool = true:
	set(value):
		order_is_important = value
		notify_property_list_changed()

@export var reset_lap_if_wrong_order_reached: bool = false

var reached_point: Dictionary[Node, bool] = {}

signal _somebody_valid_reach_point(who: Node, route: WpRoute, point: Wp)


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
	# Notify valid checkpoint detection
	WayPointSignalSingleton.emit_signal(
		"_somebody_valid_reach_point", who, self, point)

	emit_signal("_somebody_valid_reach_point", who, self, point)
	if order_is_important:
		# A previously reached checkpoint cannot be reached again
		if reached_point.get(point, false):
			if reset_lap_if_wrong_order_reached:
				reset_reached()
			return
		# Test the new state without modifying the current progression
		var candidate: Dictionary[Node, bool] = reached_point.duplicate()
		candidate[point] = true

		if are_point_reached_in_order(candidate):
			reached_point[point] = true

			# All checkpoints reached in the correct order
			if are_all_points_been_reached(reached_point):
				WayPointSignalSingleton.emit_signal("_lap_done", who, self)
				reset_reached()
		elif reset_lap_if_wrong_order_reached:
			reset_reached()
	else:
		# Order does not matter
		reached_point[point] = true
		if are_all_points_been_reached(reached_point):
			WayPointSignalSingleton.emit_signal("_lap_done", who, self)
			reset_reached()


func are_all_points_been_reached(points: Dictionary[Node, bool]) -> bool:
	for wp in wp_array:
		if not points.get(wp, false):
			return false
	return true


func are_point_reached_in_order(points: Dictionary[Node, bool]) -> bool:
	var found_unreached := false
	
	for wp in wp_array:
		if not points.get(wp, false):
			found_unreached = true
		elif found_unreached:
			# A checkpoint was reached after an unreached checkpoint
			return false
	return true


func reset_reached() -> void:
	reached_point.clear()

	for wp in wp_array:
		if wp != null:
			reached_point[wp] = false
