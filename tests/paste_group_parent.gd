extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var app=load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	for model in ["a_ba","a_fa"]:
		app._on_gender_selected("res://assets/nwn/"+model+".glb")
		for ids in [["pelvis","left_thigh","left_calf","left_foot","right_thigh","right_calf","right_foot"],["left_upper_arm","left_forearm","left_hand"]]:
			app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
			app.rig_controller.deselect()
			for id in ids: app.rig_controller.select_component(id,true)
			app._on_copy_selection_requested()
			var copied=app._copied_component_pose.transforms.duplicate()
			var copied_bases=app._copied_component_pose.rig_bases.duplicate()
			var parent=app.rig_controller.find_node("rootdummy" if ids[0]=="pelvis" else "torso_g")
			parent.position+=Vector3(0.13,0.2,-0.1)
			parent.rotate_y(0.45)
			app._resync_limb_targets_from_current_pose()
			var parent_before=parent.transform
			var before=MdlExporter.capture_pose(app.get_node("Rig"))
			var saved=app._keyframes.duplicate(true)
			app._playing=true
			app._on_paste_selection_requested()
			assert(not app._playing)
			assert(parent.transform.is_equal_approx(parent_before))
			for n in copied:
				assert(app.rig_controller.find_node(n).position.is_equal_approx(copied[n].origin),n)
				assert((app.get_node("Rig").global_basis.inverse()*app.rig_controller.find_node(n).global_basis).is_equal_approx(copied_bases[n]),n)
			await process_frame
			for n in copied:
				assert(app.rig_controller.find_node(n).position.is_equal_approx(copied[n].origin),n+" after frame")
				assert((app.get_node("Rig").global_basis.inverse()*app.rig_controller.find_node(n).global_basis).is_equal_approx(copied_bases[n]),n+" after frame")
			assert(app._keyframes==saved)
			app._undo()
			var restored=MdlExporter.capture_pose(app.get_node("Rig"))
			for n in before: assert(restored[n].is_equal_approx(before[n]),"undo "+n)
		print("PASS ",model," lower body and arm stay attached after parent movement, keys unchanged, Undo")
	quit()
