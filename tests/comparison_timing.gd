extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var app=load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
	var extra=app.get_node("PoseComparisonTiming")
	var pose=MdlExporter.capture_pose(app.get_node("Rig"))
	app._keyframes=[]
	for t in [0.0,1.0,2.0,4.0]:app._keyframes.append({"time":t,"transforms":pose.duplicate(true),"label":str(t)})
	app._anim_length=4.0
	app._refresh_timeline_markers()
	app.side_panel.timeline.selected_times=[1.0,2.0]
	var original=app._keyframes.duplicate(true)
	assert(extra.retime_selected(0.5,0.2))
	assert(is_equal_approx(app._keyframes[1].time,1.2))
	assert(is_equal_approx(app._keyframes[2].time,1.7))
	assert(app._keyframes[0]==original[0] and app._keyframes[3]==original[3])
	for i in 4:assert(app._keyframes[i].transforms==original[i].transforms)
	assert(app._anim_length==4.0)
	app._undo()
	assert(app._keyframes==original)
	app.side_panel.timeline.selected_times=[1.0,2.0]
	assert(not extra.retime_selected(4.0,0))
	assert(app._keyframes==original)
	app.side_panel.timeline.selected_times=[]
	assert(not extra.retime_selected(0.5,0))
	print("PASS selected timing, fixed unselected keys/duration/poses, collisions blocked, Undo")

	app.side_panel.timeline.selected_times=[1.0,2.0]
	var event=InputEventKey.new()
	event.pressed=true
	event.ctrl_pressed=true
	event.keycode=KEY_C
	app.side_panel.timeline._gui_input(event)
	assert(extra.clipboard.size()==2)
	app.side_panel.timeline.set_current_time(3.0)
	event.keycode=KEY_V
	app.side_panel.timeline._gui_input(event)
	assert(app._keyframes.size()==5)
	assert(app._keyframes[3].time==3.0 and app._keyframes[4].time==4.0)
	assert(app._keyframes[3].label==original[1].label and app._keyframes[4].label==original[2].label)
	assert(app._keyframes[3].transforms==original[1].transforms)
	app._keyframes[3].transforms.rootdummy.origin.x+=.7
	assert(extra.clipboard[0].transforms==original[1].transforms)
	app._undo()
	assert(app._keyframes==original)
	app.side_panel.timeline.set_current_time(4.0)
	assert(extra.paste_keys())
	assert(app._anim_length==5.0)
	app._undo()
	assert(app._anim_length==4.0)
	app.side_panel.timeline.set_current_time(1.5)
	extra.show_button.button_pressed=true
	extra._process(0)
	assert(extra.ghosts.size()==2)
	for ghost in extra.ghosts:
		assert(ghost.get_parent()==app)
		assert(ghost.find_child("rootdummy",true,false).transform.is_equal_approx(pose.rootdummy))
	assert(MdlExporter.capture_pose(app.get_node("Rig")).size()==pose.size())
	app.side_panel.timeline.set_current_time(0.0)
	extra._process(0)
	assert(extra.ghosts.size()==1)
	extra.show_button.button_pressed=false
	extra._process(0)
	assert(not extra.ghosts[0].visible)
	print("PASS keyboard copy/paste, offsets, replacement, independent clipboard, duration extension, Undo, neighbor ghosts outside export")
	quit()

