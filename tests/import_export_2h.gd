extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var app = load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	var clips := 0
	var frames := 0
	for file in DirAccess.get_files_at("res://references"):
		if not "__2h" in file: continue
		app._on_open_file_requested("res://references/"+file)
		var saved = app._keyframes.duplicate(true)
		var text = MdlExporter.export_animation(app.get_node("Rig"),app.side_panel.get_anim_name(),app._anim_length,saved)
		assert(not text.contains("ViewportGrid"))
		var clean = load("res://assets/nwn/a_ba.glb").instantiate()
		var imported = MdlImporter.parse(text,clean)
		clean.free()
		assert(imported.keyframes.size()==saved.size())
		for i in saved.size():
			assert(abs(saved[i].time-imported.keyframes[i].time)<0.000002)
			app._apply_transforms(saved[i].transforms)
			app._process(0.016)
			var live = MdlExporter.capture_pose(app.get_node("Rig"))
			for bone in saved[i].transforms:
				var a: Transform3D = saved[i].transforms[bone]
				var b: Transform3D = imported.keyframes[i].transforms[bone]
				assert(a==live[bone],file+" runtime "+bone)
				assert(a.origin.distance_to(b.origin)<0.000002,file+" position "+bone)
				assert(a.basis.x.distance_to(b.basis.x)<0.00001,file+" rotation "+bone)
				assert(a.basis.y.distance_to(b.basis.y)<0.00001,file+" rotation "+bone)
			frames+=1
		assert(saved==app._keyframes)
		clips+=1
	var edited = MdlExporter.capture_pose(app.get_node("Rig"))
	for bone in ["lhand_g", "rhand_g", "lhand", "rhand"]:
		edited[bone].origin += Vector3(0.02,0.01,-0.03)
		edited[bone].basis = Basis(Vector3.UP,0.00002)
	var fixture = MdlExporter.export_animation(app.get_node("Rig"),"precision",1.0,[{"time":0.0,"transforms":edited}])
	var fresh = load("res://assets/nwn/a_ba.glb").instantiate()
	var restored = MdlImporter.parse(fixture,fresh).keyframes[0].transforms
	fresh.free()
	for bone in edited:
		assert(edited[bone].origin.distance_to(restored[bone].origin)<0.000002)
		assert(edited[bone].basis.x.distance_to(restored[bone].basis.x)<0.000001)
	app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
	app._playing=true
	app._process(0.27)
	var playing = MdlExporter.capture_pose(app.get_node("Rig"))
	app._playing=false
	app._apply_pose_at_time(app._play_time)
	assert(playing==MdlExporter.capture_pose(app.get_node("Rig")))
	app._active_ik_component="left_arm"
	var hand = app.rig_controller.find_node("lhand_g")
	var before: Vector3 = hand.global_position
	app._on_target_moved(before+Vector3(0.025,0,0))
	app._process(0.016)
	assert(hand.global_position.distance_to(before)>0.01)
	assert(app.get_node("ViewportGrid").visible)
	print("PASS ",clips," clips / ",frames," keys: import/export, exact runtime poses, playback, IK editing and grid exclusion")
	quit()

