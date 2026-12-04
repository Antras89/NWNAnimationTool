## Run with Godot 4.7: godot --headless --path . --script res://tests/mirror_pose_smoke.gd
## Verifies a mirror is involutive on BOTH built-in NWN skeletons.
extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for model_path in ["res://assets/nwn/a_ba.glb", "res://assets/nwn/a_fa.glb"]:
		var scene: PackedScene = load(model_path)
		if scene == null:
			_fail("Failed to import " + model_path)
			return
		var rig: Node3D = scene.instantiate()
		root.add_child(rig)
		var controller: Node3D = preload("res://scripts/rig_controller.gd").new()
		controller.rig_root = rig
		root.add_child(controller)
		var rest: Dictionary = {}
		_capture_rest(rig, rest)
		var pose: Dictionary = MdlExporter.capture_pose(rig)
		if not pose.has("rhand") or not pose.has("lhand"):
			_fail("Missing weapon-attachment dummies on " + model_path)
			return
		# Make asymmetrical arm, pelvis and weapon offsets before mirroring.
		var right_arm: Transform3D = pose["rbicep_g"]
		right_arm.basis = right_arm.basis * Basis(Quaternion(Vector3.UP, 0.35))
		pose["rbicep_g"] = right_arm
		var left_hand: Transform3D = pose["lhand"]
		left_hand.origin += Vector3(0.03, 0.02, -0.01)
		left_hand.basis = left_hand.basis * Basis(Quaternion(Vector3.FORWARD, -0.2))
		pose["lhand"] = left_hand
		var pelvis: Transform3D = pose["pelvis_g"]
		pelvis.basis = pelvis.basis * Basis(Quaternion(Vector3.UP, 0.11))
		pose["pelvis_g"] = pelvis
		var root_pose: Transform3D = pose["rootdummy"]
		root_pose.basis = root_pose.basis * Basis(Quaternion(Vector3.UP, 0.65))
		pose["rootdummy"] = root_pose
		var reflected: Dictionary = PoseMirror.mirror_pose(pose, rest, controller, rig)
		if not reflected["rootdummy"].is_equal_approx(pose["rootdummy"]):
			_fail("Root facing changed on " + model_path)
			return
		if reflected["rhand"].is_equal_approx(pose["rhand"]):
			_fail("Right-hand weapon attachment did not mirror the left" + model_path)
			return
		var again: Dictionary = PoseMirror.mirror_pose(reflected, rest, controller, rig)
		for bone_name in pose.keys():
			if not again[bone_name].is_equal_approx(pose[bone_name]):
				_fail("Twice-mirror mismatch: " + model_path + " / " + bone_name)
				return
		controller.queue_free()
		rig.queue_free()
		print("PASS: " + model_path)
	print("PASS: Mirror Entire Pose, attachments, root facing and double-mirror")
	quit(0)

func _capture_rest(node: Node, values: Dictionary) -> void:
	if node is Node3D:
		values[node] = node.transform
	for child in node.get_children():
		_capture_rest(child, values)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
