extends SceneTree
func _initialize():call_deferred("run")
func run():
	var app=load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	var tl=app.side_panel.timeline
	var pose=MdlExporter.capture_pose(app.get_node("Rig"))
	for modifiers in [true,false]:
		app._keyframes=[]
		for t in [0.0,1.0,2.0,4.0]:app._keyframes.append({"time":t,"transforms":pose.duplicate(true),"label":str(t)})
		app._anim_length=4.0
		app.side_panel.set_duration(4.0)
		app._refresh_timeline_markers()
		tl.select_key(1.0)
		tl.select_key(2.0,true)
		var original=app._keyframes.duplicate(true)
		var pixels=(tl.size.x-28.0)/4.0
		var click=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=true
		click.shift_pressed=modifiers
		click.alt_pressed=modifiers
		click.position=tl.global_position+Vector2(14+pixels,28)
		click.global_position=click.position
		root.push_input(click,true)
		assert(tl._shift_dragging,"Group was not grabbed")
		var motion=InputEventMouseMotion.new()
		motion.button_mask=MOUSE_BUTTON_MASK_LEFT
		motion.position=click.position+Vector2(pixels*.5,0)
		motion.global_position=motion.position
		root.push_input(motion,true)
		assert(app._keyframes.map(func(k):return k.time)==[0.0,1.5,2.5,4.0],"Must move both selected keys only")
		assert(tl.selected_times==[1.5,2.5])
		for i in 4:assert(app._keyframes[i].transforms==original[i].transforms and app._keyframes[i].label==original[i].label)
		click.pressed=false
		root.push_input(click,true)
		app._undo()
		assert(app._keyframes==original)
	print("PASS viewport group drag with/without Alt+Shift, fixed unselected keys, spacing, metadata and Undo")
	quit()
