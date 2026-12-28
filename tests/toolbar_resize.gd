extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var app=load("res://scenes/Main.tscn").instantiate()
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.add_child(app)
	for dimensions in [Vector2i(1280,800),Vector2i(800,600),Vector2i(1600,900),Vector2i(600,400),Vector2i(1600,300),Vector2i(1280,800)]:
		root.size=dimensions
		for i in 4: await process_frame
		var bounds=root.get_visible_rect()
		assert(bounds.encloses(app.side_panel.get_node("Sidebar").get_global_rect()))
		assert(app.side_panel._sidebar.size.x >= app.side_panel._sidebar.get_combined_minimum_size().x)
		for control in app.side_panel.viewport_toolbar.get_children()+app.side_panel.get_node("CameraToolbar").get_children():
			if control is Control and control.visible: assert(bounds.encloses(control.get_global_rect()),control.name)
		var panel=app.side_panel.get_node("RightPoseTools")
		assert(panel.is_visible_in_tree())
		assert(root.get_visible_rect().encloses(panel.get_global_rect()))
		var bar=panel.get_node("PoseToolsToolbar")
		assert(bar.get_child_count()>=13,"Missing pose controls")
		panel.scroll_vertical=10000
		for i in 3: await process_frame
		assert(panel.get_global_rect().intersects(bar.get_child(-1).get_global_rect()))
		panel.scroll_vertical=0
		print(dimensions," viewport ",root.get_visible_rect()," side ",app.side_panel.size," tools ",panel.get_global_rect()," minimum ",panel.get_combined_minimum_size())
	quit()
