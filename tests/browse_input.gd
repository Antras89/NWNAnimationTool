extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var app = load("res://scenes/Main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	root.size = Vector2i(1280, 720)
	app.side_panel.set_image_panel_open(true)
	await process_frame
	await process_frame
	var b = app.side_panel.ai_load_image_button
	var p = b.get_global_rect().get_center()
	p.y = b.get_global_rect().position.y + 1
	var motion = InputEventMouseMotion.new()
	motion.position = p
	root.push_input(motion, true)
	print("ROOT ", root.size, " PANEL ", app.side_panel.size); print("BROWSE_RECT ", b.get_global_rect(), " HOVER ", root.gui_get_hovered_control())
	for down in [true, false]:
		var e = InputEventMouseButton.new()
		e.position = p
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		root.push_input(e, true)
	await process_frame
	print("BROWSE_VISIBLE ", app.side_panel.ai_image_dialog.visible)
	quit(0 if app.side_panel.ai_image_dialog.visible else 1)

