extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var app=load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	for model in ["a_ba","a_fa"]:
		app._on_gender_selected("res://assets/nwn/"+model+".glb")
		for setup in [["plreadyr","doublestaff"],["2hreadyr","greatsword"]]:
			app._on_open_file_requested("res://references/a_ba__"+setup[0]+".txt")
			app.side_panel._firearm=setup[1]
			app.side_panel._add_weapon("rhand","right_weapon",Color.CYAN)
			var root_node=app.rig_controller.find_node("rootdummy")
			root_node.rotate_y(0.65)
			app._resync_limb_targets_from_current_pose()
			var facing: Transform3D=root_node.global_transform
			var weapon: Node3D=app.side_panel._weapon_meshes.rhand
			var old_weapon: Transform3D=weapon.global_transform
			var old_local: Transform3D=weapon.transform
			var old_mesh=weapon.mesh
			var old_left: Vector3=app.rig_controller.find_node("lhand_g").global_position
			var old_right: Vector3=app.rig_controller.find_node("rhand_g").global_position
			app._on_mirror_entire_pose_requested()
			var reflection: Basis=facing.basis*PoseMirror.REFLECT_X*facing.basis.inverse()
			assert(root_node.global_transform.is_equal_approx(facing))
			for pair in [[old_left,"rhand_g"],[old_right,"lhand_g"]]:
				var expected: Vector3=facing.origin+reflection*(pair[0]-facing.origin)
				var actual: Vector3=app.rig_controller.find_node(pair[1]).global_position
				assert(actual.distance_to(expected)<0.002, str(setup)+" mirrored wrist error "+str(actual.distance_to(expected)))
			assert(weapon.transform==old_local)
			assert(weapon.mesh==old_mesh)
			assert(weapon.global_basis.determinant()>0.99)
			for point in [Vector3.ZERO,Vector3(0,0,-0.4),Vector3(0,0,0.15)]:
				var expected: Vector3=facing.origin+reflection*(old_weapon*point-facing.origin)
				assert((weapon.global_transform*point).distance_to(expected)<0.0001)
			var mirrored = MdlExporter.capture_pose(app.get_node("Rig"))
			var txt = MdlExporter.export_animation(app.get_node("Rig"),"mirrored",1.0,[{"time":0.0,"transforms":mirrored}])
			var clean = load("res://assets/nwn/"+model+".glb").instantiate()
			var restored = MdlImporter.parse(txt,clean).keyframes[0].transforms
			clean.free()
			for name in mirrored:
				assert(mirrored[name].origin.distance_to(restored[name].origin)<0.000002)
				assert(mirrored[name].basis.x.distance_to(restored[name].basis.x)<0.00001)
			app._on_save_to_timeline_requested()
			app._apply_pose_at_time(0.0)
			assert(not bool(app.side_panel._weapon_preview_flip.get("rhand",false)))
			app._undo()
			app._undo()
			assert(weapon.global_transform.is_equal_approx(old_weapon))
			assert(not bool(app.side_panel._weapon_preview_flip.get("rhand",false)))
			print("PASS ",model," ",setup," wrists, weapon, facing, keyed preview and Undo")
	quit()
