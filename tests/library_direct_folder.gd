extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var app=load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var w=app.qol
	for path in [BundledContent.path("poses/CU STANCES"),BundledContent.path("poses/CU STANCES/In"),BundledContent.path("poses/CU STANCES/OUT")]:
		w.custom_pose_folders.append(path)
		w.folder.add_item(path)
		w.folder.select(w.folder.item_count-1)
		w._refresh_library()
		assert(w.library.size()==32,str(w.library.size()))
		for file in w.library: assert(file.get_base_dir()==path,file)
		print("PASS 32 direct files: ",path)
	quit()
