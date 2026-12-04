extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var app=load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
	app.rig_controller.find_node("torso_g").rotate_y(.3)
	app.side_panel.right_hand_weapon_button.button_pressed=true
	app.side_panel.left_hand_weapon_button.button_pressed=true
	var before=MdlExporter.capture_pose(app.get_node("Rig"))
	var keys=app._keyframes.duplicate(true)
	var soldier
	for child in app.get_children():
		if child.get_script()==load("res://scripts/soldier_preview.gd"):soldier=child
	assert(soldier!=null)
	for mode in [0,1]:
		soldier._switch(mode)
		for model in ["a_fa","a_ba","a_fa","a_ba"]:
			app._on_gender_selected("res://assets/nwn/"+model+".glb")
			await process_frame
			await process_frame
			assert(soldier.mode==mode)
			assert(app.side_panel.female_button.disabled==(model=="a_fa"))
			var after=MdlExporter.capture_pose(app.get_node("Rig"))
			for name in before:
				if after.has(name):assert(before[name].is_equal_approx(after[name]),"Lost current pose: "+name)
			assert(app._keyframes==keys,"Changed animation keys")
			assert(app.side_panel.right_hand_weapon_button.button_pressed,"Right weapon hidden")
			assert(app.side_panel.left_hand_weapon_button.button_pressed,"Left weapon hidden")
			for name in ["rhand","lhand"]:
				assert(is_instance_valid(app.side_panel._weapon_meshes.get(name)),"Missing preview: "+name)
	print("PASS repeated Male/Female switches preserve current edits, keys and both weapons")
	quit()
