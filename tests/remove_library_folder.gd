extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var app=load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var w=app.qol
	w.library_config_path="user://test-remove-folder.cfg"
	while w.folder.item_count>w.custom_start: w.folder.remove_item(w.custom_start)
	w.custom_pose_folders.clear()
	var source="res://references/a_ba__2hreadyr.txt"
	var before=FileAccess.get_sha256(source)
	w.custom_pose_folders.append("res://references")
	w.folder.add_item("res://references")
	w.folder.select(w.custom_start)
	w._refresh_library()
	assert(not w.remove_folder_button.disabled)
	w.remove_folder_button.pressed.emit()
	assert(w.custom_pose_folders.is_empty())
	assert(w.folder.item_count==w.custom_start and w.folder.selected==w.my_poses_index)
	assert(w.remove_folder_button.disabled)
	assert(FileAccess.get_sha256(source)==before)
	var config=ConfigFile.new()
	assert(config.load(w.library_config_path)==OK)
	assert(config.get_value("library","folders").is_empty())
	w._remove_pose_folder()
	assert(w.folder.item_count==w.custom_start)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(w.library_config_path))
	print("PASS remove selected folder, persistence, built-in protection, source files unchanged")
	quit()
