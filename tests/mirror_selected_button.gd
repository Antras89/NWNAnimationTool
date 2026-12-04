extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var app=load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
	var section=app.side_panel._sidebar.get_node("Keyframe")
	var button=section.get_node("MirrorSelectedButton")
	assert(button.get_index()==section.get_node("MirrorEntirePoseButton").get_index()+1)
	for ids in [["left_upper_arm","left_forearm"],["left_thigh","right_thigh"],["pelvis","left_thigh","right_thigh"],["right_weapon"]]:
		app.rig_controller.deselect()
		for id in ids: app.rig_controller.select_component(id,true)
		var before=MdlExporter.capture_pose(app.get_node("Rig"))
		var expected=PoseMirror.mirror_pose(before,app._rest_transforms,app.rig_controller,app.get_node("Rig"))
		var changed=[]
		for id in ids:
			for n in app.rig_controller.get_component_chain(id): changed.append(n if n in PoseMirror.ATTACHMENT_NODES else PoseMirror._source_name(n,before))
		var keys=app._keyframes.duplicate(true)
		button.pressed.emit()
		var after=MdlExporter.capture_pose(app.get_node("Rig"))
		for n in before:
			if n not in changed: assert(before[n].is_equal_approx(after[n]),n)
			elif n not in PoseMirror.ATTACHMENT_NODES: assert(expected[n].is_equal_approx(after[n]),n)
		assert(keys==app._keyframes)
		app._undo()
		var restored=MdlExporter.capture_pose(app.get_node("Rig"))
		for n in before:assert(before[n].is_equal_approx(restored[n]),n)
	print("PASS button placement, one/both sides, pelvis, weapon, unaffected nodes, Undo")
	quit()
