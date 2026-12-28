extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var app = load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var menu = app.qol
	menu.thumb_busy = true
	menu.folder.select(menu.NWN_START)
	var choices := PackedStringArray(["a_ba2__1hreadyl.txt", "a_ba__1hreadyl.txt", "a_ba__2hreadyr.txt"])
	var primary = menu._nwn_files("res://references", choices)
	assert(primary == PackedStringArray(["a_ba__1hreadyl.txt"]))
	menu.nwn_variant.select(1)
	assert(menu._nwn_files("res://references", choices).size() == 2)
	menu.nwn_variant.select(0)
	var slot = app.side_panel._sidebar.get_node("PoseMemory/Slot1/OpenButton")
	slot.pressed.emit()
	menu.browser.get_ok_button().pressed.emit()
	assert(menu.browser.visible and menu.library_memory_slot == 0)
	var index = menu.library.find(menu._library_path().path_join("a_ba__1hreadyl.txt"))
	assert(index >= 0)
	menu.entries.item_activated.emit(index)
	assert(app._pose_memory_names[0] == "1hreadyl" and not menu.browser.visible)
	slot.pressed.emit()
	menu.folder.select(menu.NWN_START + 1)
	menu._refresh_library()
	index = menu.library.find(menu._library_path().path_join("a_ba__2hreadyr.txt"))
	assert(index >= 0)
	menu.entries.select(index)
	menu.library_timeline_button.pressed.emit()
	assert(app.side_panel.get_anim_name() == "2hreadyr")
	assert(app._pose_memory_names[0] == "1hreadyl")
	print("PASS category filtering, source variants, slot selection and independent timeline open")
	quit()
