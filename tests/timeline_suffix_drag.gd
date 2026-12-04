extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var app=load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var timeline=app.side_panel.timeline
	var pose=MdlExporter.capture_pose(app.get_node("Rig"))
	app._keyframes=[]
	for t in [0.0,1.0,2.0,3.0]:app._keyframes.append({"time":t,"transforms":pose.duplicate(true),"foot_pins":{"left":true}})
	app._anim_length=3.0
	app.side_panel.set_duration(3.0)
	app._refresh_timeline_markers()
	var original=app._keyframes.duplicate(true)
	var pixels=(timeline.size.x-28.0)/3.0
	var start=14.0+pixels
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.alt_pressed=true
	click.shift_pressed=true
	click.position=Vector2(start,28)
	timeline._gui_input(click)
	assert(timeline._shift_dragging,"Alt+Shift did not start suffix drag")
	var motion=InputEventMouseMotion.new()
	motion.button_mask=MOUSE_BUTTON_MASK_LEFT
	motion.position=Vector2(start+pixels*.5,28)
	timeline._gui_input(motion)
	assert(is_equal_approx(app._anim_length,3.5),"End key must extend duration")
	assert(is_equal_approx(app._keyframes[1].time,1.5))
	# Repeated input at the same pointer must not accelerate after duration changes.
	timeline._gui_input(motion)
	assert(is_equal_approx(app._keyframes[1].time,1.5))
	motion.position.x=start+pixels*.75
	timeline._gui_input(motion)
	assert(is_equal_approx(app._keyframes[3].time,3.75))
	for i in 4:
		assert(app._keyframes[i].transforms==original[i].transforms)
		assert(app._keyframes[i].foot_pins==original[i].foot_pins)
	assert(app._keyframes[0].time==0.0)
	motion.position.x=start-pixels*2.0
	timeline._gui_input(motion)
	assert(is_equal_approx(app._keyframes[1].time,.01),"Do not cross previous key")
	assert(is_equal_approx(app._anim_length,3.0))
	click.pressed=false
	timeline._gui_input(click)
	assert(not timeline._shift_dragging)
	app._undo()
	assert(app._keyframes==original)
	assert(app._anim_length==3.0)
	print("PASS Alt+Shift mouse events, right extension, stable scale, left limit, metadata, one Undo")
	quit()
