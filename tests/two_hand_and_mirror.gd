extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var app=load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	var extra=app.get_node("TwoHandAndMirror")
	app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
	var pose=MdlExporter.capture_pose(app.get_node("Rig"))
	app._keyframes=[{"time":0.0,"transforms":pose.duplicate(true)},{"time":1.0,"transforms":pose.duplicate(true)},{"time":2.0,"transforms":pose.duplicate(true)}]
	var original=app._keyframes.duplicate(true)
	assert(extra.mirror_keys(1,1,1))
	assert(app._keyframes[0]==original[0] and app._keyframes[2]==original[2])
	assert(app._keyframes[1].transforms!=pose)
	app._undo()
	assert(app._keyframes==original)
	assert(extra.mirror_keys(2))
	for key in app._keyframes: assert(key.transforms!=pose)
	app._undo()
	app.side_panel.timeline.selected_times=[2.0]
	assert(extra.mirror_keys(0))
	assert(app._keyframes[0]==original[0] and app._keyframes[1]==original[1])
	app._undo()
	print("PASS mirror range, all, selected and undo")
	app.side_panel._firearm="doublestaff"
	app.side_panel._add_weapon("rhand","right_weapon",Color.CYAN)
	extra.configured_weapon=extra._weapon()
	var mount=extra._mount()
	for i in 2:
		var side="r" if i==0 else "l"
		var hand=app.rig_controller.find_node(side+"hand_g")
		var hook=app.rig_controller.find_node(side+"hand")
		extra.points[i]=mount.to_local(hand.to_global(app._rest_transforms[hook].origin))
	extra._set_lock(true)
	assert(extra.locked)
	mount.global_position+=Vector3(0,0.01,0)
	var frame=mount.global_transform
	for n in 8: extra.apply_grip()
	assert(mount.global_transform.is_equal_approx(frame))
	for i in 2:
		var hand=app.rig_controller.find_node("rhand_g" if i==0 else "lhand_g")
		assert(hand.to_global(extra.contacts[i]).distance_to(frame*extra.points[i])<0.005)
	assert(app._keyframes==original)
	print("PASS two hand contacts, no drift, keys unchanged")
	extra.stop_lock()
	app._apply_transforms(pose)
	app._resync_limb_targets_from_current_pose()
	app.rig_controller.find_node("rootdummy").global_position.y+=0.15
	var before=MdlExporter.capture_pose(app.get_node("Rig"))
	extra.snap_feet()
	for side in ["r","l"]:
		var foot=app.rig_controller.find_node(side+"foot_g")
		assert(abs(extra.sole_height(foot))<0.005,str(extra.sole_height(foot)))
	assert(app._keyframes==original)
	app._undo()
	var after=MdlExporter.capture_pose(app.get_node("Rig"))
	for node in before: assert(before[node].is_equal_approx(after[node]))
	print("PASS grounding soles, unchanged keys, undo")
	quit()
