@tool
extends Node3D
class_name WpCircle3D

const DEFAULT_RADIUS: float = 1.0
const DEFAULT_COLOR: Color = Color(1.0, 0.5, 0.0, 0.9)
const SEGMENTS: int = 64

## Radius in world units.
var radius: float = DEFAULT_RADIUS:
	set(value):
		if is_equal_approx(radius, value):
			return
		radius = value
		_rebuild()

var color: Color = DEFAULT_COLOR:
	set(value):
		if color == value:
			return
		color = value
		_update_material()

var _mesh_instance: MeshInstance3D
var _mesh: ImmediateMesh
var _material: StandardMaterial3D
var _target: Area3D = null


func _ready() -> void:
	_mesh = ImmediateMesh.new()

	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.no_depth_test = true # always visible, even through geometry
	_material.render_priority = 127

	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.mesh = _mesh
	_mesh_instance.material_override = _material
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh_instance)

	_update_material()
	_rebuild()
	refresh()


func _process(_delta: float) -> void:
	if _target == null:
		return
	if is_instance_valid(_target) and _target.is_inside_tree():
		refresh()
	else:
		queue_free() # the area is gone


## Manual setup (no area to follow). Must be called once the node is in the tree.
func set_param(new_position: Vector3 = Vector3.ZERO, new_radius: float = DEFAULT_RADIUS, new_color: Color = DEFAULT_COLOR) -> void:
	if is_inside_tree():
		global_position = new_position
	else:
		position = new_position
	radius = new_radius
	color = new_color


## Follows [param area]: position and radius are kept in sync automatically.
func setup(area: Area3D, new_color: Color = DEFAULT_COLOR) -> void:
	_target = area
	color = new_color
	refresh()


## Recomputes position and radius from the followed area.
func refresh() -> void:
	if _target == null or not is_instance_valid(_target) or not is_inside_tree():
		return
	global_position = _target.global_position
	radius = _compute_radius(_target)


## Approximate bounding-sphere radius of an Area3D, with global scale.
func _compute_radius(area: Area3D) -> float:
	var result := 0.0
	for child in area.get_children():
		if not child is CollisionShape3D:
			continue
		var cs := child as CollisionShape3D
		if cs.shape == null:
			continue
		var s := cs.global_transform.basis.get_scale()
		var scale_factor := maxf(absf(s.x), maxf(absf(s.y), absf(s.z)))
		var r := 0.0
		if cs.shape is SphereShape3D:
			r = (cs.shape as SphereShape3D).radius
		elif cs.shape is BoxShape3D:
			r = (cs.shape as BoxShape3D).size.length() * 0.5
		elif cs.shape is CapsuleShape3D:
			var cap := cs.shape as CapsuleShape3D
			r = maxf(cap.radius, cap.height * 0.5)
		elif cs.shape is CylinderShape3D:
			var cyl := cs.shape as CylinderShape3D
			r = Vector2(cyl.radius, cyl.height * 0.5).length()
		else:
			r = cs.shape.get_debug_mesh().get_aabb().size.length() * 0.5
		result = maxf(result, r * scale_factor)
	return result if result > 0.0 else DEFAULT_RADIUS


func _update_material() -> void:
	if _material != null:
		_material.albedo_color = color


## Draws 3 perpendicular rings (XZ, XY, YZ) to look like a wireframe sphere.
func _rebuild() -> void:
	if _mesh == null:
		return
	_mesh.clear_surfaces()
	for axis in 3:
		_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		for i in SEGMENTS + 1:
			var angle := TAU * float(i) / float(SEGMENTS)
			var c := cos(angle) * radius
			var s := sin(angle) * radius
			match axis:
				0:
					_mesh.surface_add_vertex(Vector3(c, 0.0, s))
				1:
					_mesh.surface_add_vertex(Vector3(c, s, 0.0))
				2:
					_mesh.surface_add_vertex(Vector3(0.0, c, s))
		_mesh.surface_end()
