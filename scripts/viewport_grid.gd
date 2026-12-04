extends MeshInstance3D

# Editor reference only: lives beside Rig and is never exported to MDL/TXT.
var wall_sides := Vector2.ZERO

func _ready() -> void:
	name = "ViewportGrid"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_update_walls()

func _process(_delta: float) -> void:
	_update_walls()

func _update_walls() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null: return
	# Only the far walls: background lines never sit in front of the character.
	var local_camera := to_local(camera.global_position)
	var sides := Vector2(-1.0 if local_camera.x >= 0.0 else 1.0, -1.0 if local_camera.z >= 0.0 else 1.0)
	if sides == wall_sides: return
	wall_sides = sides
	_rebuild_grid()

func _rebuild_grid() -> void:
	var lines := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	lines.surface_begin(Mesh.PRIMITIVE_LINES, material)
	for i in range(-20, 21):
		var distance := float(i) * 0.5
		var shade := Color(0.62, 0.62, 0.59) if i % 2 == 0 else Color(0.76, 0.76, 0.73)
		lines.surface_set_color(Color(0.65,0.23,0.20) if i == 0 else shade)
		lines.surface_add_vertex(Vector3(-10,0.008,distance))
		lines.surface_add_vertex(Vector3(10,0.008,distance))
		lines.surface_set_color(Color(0.20,0.50,0.22) if i == 0 else shade)
		lines.surface_add_vertex(Vector3(distance,0.008,-10))
		lines.surface_add_vertex(Vector3(distance,0.008,10))
	# Upright background grid, with the same half-metre spacing as the floor.
	var wall_x := wall_sides.x * 10.0
	var wall_z := wall_sides.y * 10.0
	for i in range(-20, 21):
		var distance := float(i) * 0.5
		lines.surface_set_color(Color(0.68,0.68,0.65) if i % 2 == 0 else Color(0.80,0.80,0.77))
		lines.surface_add_vertex(Vector3(distance,0,wall_z))
		lines.surface_add_vertex(Vector3(distance,10,wall_z))
		lines.surface_add_vertex(Vector3(wall_x,0,distance))
		lines.surface_add_vertex(Vector3(wall_x,10,distance))
	for i in range(21):
		var height := float(i) * 0.5
		lines.surface_set_color(Color(0.68,0.68,0.65) if i % 2 == 0 else Color(0.80,0.80,0.77))
		lines.surface_add_vertex(Vector3(-10,height,wall_z))
		lines.surface_add_vertex(Vector3(10,height,wall_z))
		lines.surface_add_vertex(Vector3(wall_x,height,-10))
		lines.surface_add_vertex(Vector3(wall_x,height,10))
	lines.surface_end()
	mesh = lines
