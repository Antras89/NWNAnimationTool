extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for model in ["a_ba", "a_fa"]:
		var rig = load("res://assets/nwn/" + model + ".glb").instantiate()
		root.add_child(rig)
		for entry in MdlExporter.flatten_skeleton_tree():
			var node = rig.find_child(entry.name, true, false)
			if node == null:
				assert(entry.name == "impact" and model == "a_fa")
				continue
			if entry.parent != "": assert(str(node.get_parent().name) == entry.parent, entry.name)
		var first := MdlExporter.capture_pose(rig)
		var second := first.duplicate(true)
		for bone in ["lbicep_g", "rbicep_g", "lshoulder_g", "rshoulder_g"]:
			second[bone].basis = Basis(Vector3.UP, 0.37) * first[bone].basis
		var keys: Array = [{"time":0.0, "transforms":first}, {"time":0.7, "transforms":second}]
		var text := MdlExporter.export_animation(rig, "shoulder_regression", 0.7, keys)
		assert(text.contains("node trimesh lshoulder_g\n        parent lbicep_g"))
		assert(text.contains("node trimesh rshoulder_g\n        parent rbicep_g"))
		var path: String = "user://shoulder-regression-" + model + ".txt"
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		var parsed = MdlImporter.parse(FileAccess.get_file_as_string(path), rig)
		assert(parsed != null and is_equal_approx(parsed.length, 0.7))
		assert(parsed.keyframes.size() == 2)
		for i in 2:
			assert(is_equal_approx(parsed.keyframes[i].time, keys[i].time))
			for bone in keys[i].transforms:
				var expected: Transform3D = keys[i].transforms[bone]
				var actual: Transform3D = parsed.keyframes[i].transforms[bone]
				assert(expected.origin.distance_to(actual.origin) < 0.0001, bone)
				assert(expected.basis.x.distance_to(actual.basis.x) < 0.0001, bone)
				assert(expected.basis.y.distance_to(actual.basis.y) < 0.0001, bone)
				assert(expected.basis.z.distance_to(actual.basis.z) < 0.0001, bone)
		assert(MdlExporter.capture_pose(rig) == first)
		DirAccess.remove_absolute(path)
		rig.free()
		print("PASS: ", model, " hierarchy and save/import transforms/timing")
	quit()
