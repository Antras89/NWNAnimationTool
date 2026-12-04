extends Node3D

# Visual editor guides only. Outside Rig, without pick colliders or exported tracks.
const JOINTS := ["lforearm_g", "rforearm_g", "lshin_g", "rshin_g"]
var markers: Array[MeshInstance3D] = []
var targets: Array[Node3D] = []
var rig: Node3D
var surface_offsets := {}

func _ready() -> void:
	name = "JointMarkers"
	var sphere := SphereMesh.new()
	sphere.radius = 0.018
	sphere.height = 0.036
	sphere.radial_segments = 12
	sphere.rings = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0,0.86,0.08)
	material.no_depth_test = false
	material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	for joint in JOINTS:
		var marker := MeshInstance3D.new()
		marker.name = joint + "_marker"
		marker.mesh = sphere
		marker.material_override = material
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(marker)
		markers.append(marker)

func _process(_delta: float) -> void:
	var current := get_parent().get_node_or_null("Rig") as Node3D
	if current != rig:
		rig = current
		targets.clear()
		for joint in JOINTS:
			targets.append(rig.find_child(joint,true,false) as Node3D if rig != null else null)
	for i in markers.size():
		var valid := i < targets.size() and is_instance_valid(targets[i])
		markers[i].visible = valid
		if valid:
			markers[i].global_position = targets[i].to_global(_surface_offset(targets[i], i))

# Put knees on the front surface and elbows on the rear surface of the limb.
# Cache per mesh so changing Default/Soldier also updates the attachment point.
func _surface_offset(target: Node3D, index: int) -> Vector3:
	if not target is MeshInstance3D or target.mesh == null: return Vector3.ZERO
	var key := str(target.mesh.get_instance_id()) + ":" + str(index)
	if surface_offsets.has(key): return surface_offsets[key]
	var bounds: AABB = target.get_aabb()
	var outward := Vector3.BACK if index < 2 else Vector3.FORWARD
	var point := Vector3(clampf(0.0, bounds.position.x, bounds.end.x), clampf(-0.015, bounds.position.y, bounds.end.y), 0.0)
	point.z = bounds.end.z + 0.1 if index < 2 else bounds.position.z - 0.1
	var best_distance := INF
	var surface := point - outward * 0.1
	var faces: PackedVector3Array = target.mesh.get_faces()
	for face in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(point, -outward, faces[face], faces[face+1], faces[face+2])
		if hit != null:
			var distance: float = point.distance_squared_to(hit)
			if distance < best_distance:
				best_distance = distance
				surface = hit
	var result := surface + outward * 0.005
	surface_offsets[key] = result
	return result
