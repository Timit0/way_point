@tool
extends EditorPlugin

const AUTOLOAD_NAME := "WayPointSignalSingleton"
const AUTOLOAD_PATH := "res://addons/way_point/singleton/wp_signal_singleton.gd"


func _enable_plugin() -> void:
	add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)


func _disable_plugin() -> void:
	remove_autoload_singleton(AUTOLOAD_NAME)


func _enter_tree() -> void:
	add_custom_type(
		"Wp",
		"Node",
		preload("res://addons/way_point/nodes/wp.gd"),
		preload("res://addons/way_point/icon/wp.svg")
	)
	
	add_custom_type(
		"WpRoute",
		"Node",
		preload("res://addons/way_point/nodes/wp_route.gd"),
		preload("res://addons/way_point/icon/wp_route.svg")
	)


func _exit_tree() -> void:
	remove_custom_type("Wp")
	remove_custom_type("WpRoute")
