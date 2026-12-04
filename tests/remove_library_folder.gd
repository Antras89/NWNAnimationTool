extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var app=load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var w=app.qol
	w.library_config_path="user://test-remove-folder.cfg"
	while w.folder.item_count>5: w.folder.remove_item(5)
	w.custom_pose_folders.clear()
	var source="res://references/a_ba__2hreadyr.txt"
	var before=FileAccess.get_sha256(source)
	w.custom_pose_folders.append("res://references")
	w.folder.add_item("res://references")
	w.folder.select(5)
	w._refresh_library()
	assert(not w.remove_folder_button.disabled)
	w.remove_folder_button.pressed.emit()
	assert(w.custom_pose_folders.is_empty())
	assert(w.folder.item_count==5 and w.folder.selected==4)
	assert(w.remove_folder_button.disabled)
	assert(FileAccess.get_sha256(source)==before)
	var config=ConfigFile.new()
	assert(config.load(w.library_config_path)==OK)
	assert(config.get_value("library","folders").is_empty())
	w._remove_pose_folder()
	assert(w.folder.item_count==5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(w.library_config_path))
	print("PASS remove selected folder, persistence, built-in protection, source files unchanged")
	quit()
