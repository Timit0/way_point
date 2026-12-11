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
		
signal _something_reach_point(who: Node, point: Wp)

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
