extends SceneTree
func _initialize():call_deferred("run")
func hide_windows(node):
 for child in node.get_children():
  if child is Window: child.hide()
  hide_windows(child)
func run():
 var app=load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
 var pose=MdlExporter.capture_pose(app.get_node("Rig"))
 app._keyframes=[]
 for t in [0.0,1.0,2.0]:app._keyframes.append({"time":t,"transforms":pose.duplicate(true)})
 app._refresh_timeline_markers()
 var keys=app._keyframes.duplicate(true)
 app.side_panel.timeline.selected_times=[0.0,1.0]
 app.side_panel.remove_key_button.pressed.emit()
 assert(app._keyframes.size()==1)
 app._undo();assert(app._keyframes==keys)
 app._redo();assert(app._keyframes.size()==1)
 app._undo()
 app.side_panel.play_button.button_pressed=true
 assert(app._playing)
 app.side_panel.play_button.button_pressed=false
 assert(not app._playing)
 app.rig_controller.select_component("torso")
 var node=app.rig_controller.find_node("torso_g")
 var basis=node.basis
 app.side_panel.transform_panel.rot_x.value+=10
 assert(not node.basis.is_equal_approx(basis))
 app._undo();assert(node.basis.is_equal_approx(basis))
 app.rig_controller.select_component("pelvis")
 var root_node=app.rig_controller.find_node("rootdummy")
 var position=root_node.global_position
 app.side_panel.transform_panel.pos_y.value+=.01
 assert(not root_node.global_position.is_equal_approx(position))
 app._undo()
 app.qol.controls.detach_right_hand.button_pressed=true
 var mount=app.rig_controller.find_node("rhand")
 var weapon_before=mount.global_transform
 app.rig_controller.find_node("rhand_g").rotate_y(.1)
 app.qol.apply_constraints()
 assert(mount.global_transform.is_equal_approx(weapon_before))
 app.qol.release_constraints()
 for id in ["left_leg","right_leg"]:
  var end=app.rig_controller.get_chain_nodes(id)[2]
  var before=end.global_transform
  app.qol._pin(id,true)
  root_node.position.y+=.001
  app.qol.apply_constraints()
  assert(end.global_position.distance_to(before.origin)<.005)
  app.qol.release_constraints()
 var robe=app.get_node("LowerRobe")
 for i in 3:
  robe.picker.select(i)
  robe.fields[0].value=12.0
  robe._copy()
  var b=robe._bone().basis
  robe.fields[0].value=25.0
  robe._paste()
  assert(robe._bone().basis.is_equal_approx(b))
 robe.preview_check.button_pressed=true
 await process_frame
 assert(is_instance_valid(robe.preview))
 robe.preview_check.button_pressed=false
 for id in range(4):
  app.side_panel.utility_menu.get_popup().id_pressed.emit(id)
  hide_windows(app)
 print("PASS Delete, Undo/Redo, Play/Stop, numeric rotation/position, Free R hand, foot pins, Lower Robe edit/copy/preview, Utility dispatch")
 quit()
