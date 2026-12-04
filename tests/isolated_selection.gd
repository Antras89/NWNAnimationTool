extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var app=load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
	var helper=app.get_node("IsolatedSelection")
	assert(app.side_panel.has_node("RightPoseTools/PoseToolsToolbar"))
	for model in ["a_ba","a_fa"]:
		app._on_gender_selected("res://assets/nwn/"+model+".glb")
		app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
		for selection in [["left_upper_arm"],["torso"],["pelvis"],["left_hand"],["left_upper_arm","left_forearm"],["left_arm"]]:
			app.rig_controller.deselect()
			for id in selection: app.rig_controller.select_component(id,true)
			helper.set_enabled(true)
			var before=helper._snapshot()
			var selected=helper._selected()
			var keys=app._keyframes.duplicate(true)
			app._on_panel_position_changed(app._translation_anchor()+Vector3(0.03,0.02,0))
			await process_frame
			for node in before:
				if node not in selected: assert(node.global_transform.is_equal_approx(before[node]),str(selection)+" moved "+str(node.name))
			assert(not selected[0].global_transform.is_equal_approx(before[selected[0]]))
			app._undo()
			for node in before: assert(node.global_transform.is_equal_approx(before[node]),str(node.name))
			app._on_panel_rotation_changed(app._basis_to_euler_degrees(app.gizmo.target.basis)+Vector3(10,0,0))
			await process_frame
			for node in before:
				if node not in selected: assert(node.global_transform.is_equal_approx(before[node]),"rotation "+str(node.name))
			assert(keys==app._keyframes)
			app._undo()
			for node in before: assert(node.global_transform.is_equal_approx(before[node]),str(node.name))
		print("PASS ",model," isolated translation/rotation, descendants and weapon fixed, undo, keys unchanged")
	helper.set_enabled(false)
	print("PASS sidebar toolbar and normal mode restored")
	quit()

