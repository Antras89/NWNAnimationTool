## Run: Godot --headless --path . --script res://tests/mirror_pose_smoke.gd
## Test the exact mirror of real NWN skeleton attachments and arbitrary
## geometry points, including local offset/rotation of the weapon preview.
## The actual proprietary Training Pike mesh is not bundled; these tests
## deliberately use arbitrary asymmetric points, not an assumed shaft axis.
extends SceneTree

const FLIP := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)), Vector3.ZERO)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for model_path in ["res://assets/nwn/a_ba.glb", "res://assets/nwn/a_fa.glb"]:
		var scene: PackedScene = load(model_path)
		if scene == null:
			_fail("Cannot import " + model_path)
			return
		var rig: Node3D = scene.instantiate()
		root.add_child(rig)
		var controller: Node3D = preload("res://scripts/rig_controller.gd").new()
		controller.rig_root = rig
		root.add_child(controller)
		var rest: Dictionary = {}
		_capture_rest(rig, rest)
		var pose: Dictionary = MdlExporter.capture_pose(rig)
		for attachment_name in PoseMirror.ATTACHMENT_NODES:
			if not pose.has(attachment_name):
				_fail("Missing attachment " + attachment_name + " on " + model_path)
				return
		# Deliberately asymmetrical base pose, yaw, attachment translations
		# and twists. Nothing assumes a particular local axis of a pike.
		var right: Transform3D = pose["rbicep_g"]
		right.basis = right.basis * Basis(Quaternion(Vector3.UP, 0.45))
		pose["rbicep_g"] = right
		var left: Transform3D = pose["lforearm_g"]
		left.basis = left.basis * Basis(Quaternion(Vector3.RIGHT, -0.31))
		pose["lforearm_g"] = left
		var yaw: Transform3D = pose["rootdummy"]
		yaw.basis = yaw.basis * Basis(Quaternion(Vector3.UP, deg_to_rad(37.0)))
		pose["rootdummy"] = yaw
		for attachment_name in PoseMirror.ATTACHMENT_NODES:
			var mount: Transform3D = pose[attachment_name]
			mount.origin += Vector3(0.08, -0.03, 0.025)
			mount.basis = mount.basis * Basis(Quaternion(Vector3(0.5, 0.7, 0.2).normalized(), 0.37))
			pose[attachment_name] = mount

		var mirrored: Dictionary = PoseMirror.mirror_pose(pose, rest, controller, rig)
		var pivot: Vector3 = PoseMirror._snapshot_global(controller.find_node("rootdummy"), pose, rig).origin
		var before_yaw: Transform3D = pose["rootdummy"]
		var after_yaw: Transform3D = mirrored["rootdummy"]
		if not after_yaw.is_equal_approx(before_yaw):
			_fail("Character facing changed: " + model_path)
			return
		for attachment_name in PoseMirror.ATTACHMENT_NODES:
			var node: Node3D = controller.find_node(attachment_name)
			var mount_before: Transform3D = PoseMirror._snapshot_global(node, pose, rig)
			var mount_after: Transform3D = PoseMirror._snapshot_global(node, mirrored, rig)
			var preview_before := Transform3D(
				Basis(Quaternion(Vector3(0.7, 0.2, 0.6).normalized(), 0.67)),
				Vector3(0.04, -0.12, 0.08))
			var preview_after: Transform3D = PoseMirror.mirror_preview_transform(preview_before)
			if mount_after.basis.determinant() < 0.9:
				_fail("Unexportable mirrored mount: " + attachment_name)
				return
			# Each vertex of an intentionally asymmetric model must end up
			# at its EXACT reflected coordinate, including its grip point.
			for point in [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(-0.4, 0.8, 0.5), Vector3(0.2, -0.7, -0.4), Vector3(0.9, 0.12, -0.35)]:
				var before: Vector3 = (mount_before * preview_before) * point
				var after: Vector3 = (mount_after * preview_after) * point
				var reflect_actor: Basis = before_yaw.basis * FLIP.basis * before_yaw.basis.inverse()
				var wanted: Vector3 = pivot + reflect_actor * (before - pivot)
				if after.distance_to(wanted) > 0.0001:
					_fail("Weapon vertex NOT exact mirror: " + model_path + "/" + attachment_name)
					return
			if not PoseMirror.mirror_preview_transform(preview_after).is_equal_approx(preview_before):
				_fail("Preview double mirror failed: " + attachment_name)
				return
		var twice: Dictionary = PoseMirror.mirror_pose(mirrored, rest, controller, rig)
		for node_name in pose.keys():
			if not twice[node_name].is_equal_approx(pose[node_name]):
				_fail("Double mirror changed pose: " + model_path + "/" + str(node_name))
				return
		controller.queue_free()
		rig.queue_free()
		print("PASS: ", model_path, " exact geometry, all mounts, yaw and double mirror")
	print("MIRROR_TEST_OK")
	quit(0)

func _capture_rest(node: Node, rest: Dictionary) -> void:
	if node is Node3D:
		rest[node] = node.transform
	for child in node.get_children():
		_capture_rest(child, rest)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
