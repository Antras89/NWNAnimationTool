extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var app=load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 await process_frame
 for gender in ["a_ba","a_fa"]:
  app._on_gender_selected("res://assets/nwn/"+gender+".glb")
  await process_frame
  for picker_name in ["FirearmPreview","LeftWeaponPreview"]:
   var picker=app.side_panel.viewport_toolbar.get_node(picker_name)
   for index in picker.item_count:
    picker.select(index)
    picker.item_selected.emit(index)
    await process_frame
    var mount="rhand" if picker_name=="FirearmPreview" else "lhand"
    if picker_name=="FirearmPreview" and picker.get_item_text(index).begins_with("Shield"):mount="lforearm"
    var mesh=app.side_panel._weapon_meshes.get(mount)
    assert(is_instance_valid(mesh),"Missing weapon "+picker.get_item_text(index))
    assert(mesh.mesh!=null)
  print("PASS all weapon choices ",gender)
 app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
 var pose=MdlExporter.capture_pose(app.get_node("Rig"))
 var keys=app._keyframes.duplicate(true)
 for slot in 7:
  app._on_pose_memory_save(slot)
  app.rig_controller.find_node("rootdummy").position.x+=.1
  app._on_pose_memory_load(slot)
  assert(MdlExporter.capture_pose(app.get_node("Rig"))==pose)
 assert(app._keyframes==keys)
 app._set_t_pose()
 assert(app._keyframes==keys)
 app._undo()
 assert(MdlExporter.capture_pose(app.get_node("Rig"))==pose)
 var project="user://audit-project.nwnanim"
 assert(app.qol._write_project(project))
 for i in keys.size():assert(app._keyframes[i].transforms==keys[i].transforms)
 keys=app._keyframes.duplicate(true)
 app.rig_controller.find_node("rootdummy").position.x+=.1
 app.qol._load_project(project)
 assert(MdlExporter.capture_pose(app.get_node("Rig"))==pose)
 assert(app._keyframes==keys)
 app._on_duration_changed(2.36)
 assert(is_equal_approx(app._anim_length,2.36))
 assert(is_equal_approx(app.side_panel.duration_edit.value,2.36))
 app._undo()
 assert(app._keyframes==keys)
 print("PASS seven pose slots, T-pose, project save/load, duration hundredths, Undo")
 for mode in ["3d","front","side_left","side_right","back"]:app.get_node("Camera3D").set_view_mode(mode)
 for extent in [Vector2i(640,480),Vector2i(1280,720),Vector2i(1920,1080)]:
  root.size=extent
  await process_frame
  await process_frame
  app.side_panel._fit_editor_edges()
  await process_frame
  for button in app.side_panel.get_node("CameraToolbar").get_children():
   assert(button.get_global_rect().position.x>=0 and button.get_global_rect().end.x<=extent.x+1,"Camera clipped: "+button.text)
 print("PASS camera modes and horizontal camera-button bounds at 640/1280/1920")
 var isolated=app.get_node("IsolatedSelection")
 app.rig_controller.select_component("torso")
 var before=isolated._snapshot()
 isolated.translate(Vector3(.01,0,0))
 for node in before:
  if node not in isolated._selected(): assert(node.global_transform.is_equal_approx(before[node]),"Unselected node moved")
 print("PASS isolated translation keeps unselected joints fixed")
 var extra=app.get_node("PoseComparisonTiming")
 app.side_panel.timeline.set_current_time(.1)
 extra.show_button.button_pressed=true
 extra._process(0)
 var soldier
 for child in app.get_children():
  if child.get_script()==load("res://scripts/soldier_preview.gd"):soldier=child
 assert(soldier!=null)
 soldier._switch(1)
 extra._process(0)
 assert(soldier.mode==1,"Soldier not loaded")
 for ghost in extra.ghosts:
  assert(ghost.find_child("torso_g",true,false).mesh==app.rig_controller.find_node("torso_g").mesh,"Ghost did not update Soldier mesh")
 soldier._switch(0)
 print("PASS Soldier/Default and ghost model refresh")
 quit()
