extends SceneTree
func _initialize(): call_deferred("run")
func verify(app, copied: Dictionary, bases: Dictionary, before: Dictionary):
 for n in copied:
  var node=app.rig_controller.find_node(n)
  assert(node.position.distance_to(copied[n].origin)<.00001,"Joint detached: "+n)
  assert((app.get_node("Rig").global_basis.inverse()*node.global_basis).is_equal_approx(bases[n]),"Wrong visible rotation: "+n)
 var after=MdlExporter.capture_pose(app.get_node("Rig"))
 for n in before:
  if n not in copied:assert(after[n].is_equal_approx(before[n]),"Changed unselected local transform: "+n)
func run():
 var app=load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 for gender in ["a_ba","a_fa"]:
  app._on_gender_selected("res://assets/nwn/"+gender+".glb")
  for ids in [["left_foot","right_thigh","left_thigh","left_calf","right_calf","right_foot"],["left_hand","left_upper_arm","left_forearm"],["right_hand"]]:
   app._on_open_file_requested("res://tests/fixtures/sw_tempe_stn.txt")
   app._apply_pose_at_time(.21)
   app.rig_controller.deselect()
   for id in ids:app.rig_controller.select_component(id,true)
   var copied={}
   var bases={}
   for id in ids:
    for n in app.rig_controller.get_component_chain(id):
     var source_node=app.rig_controller.find_node(n)
     copied[n]=source_node.transform
     bases[n]=app.get_node("Rig").global_basis.inverse()*source_node.global_basis
   app._on_copy_selection_requested()
   app._apply_pose_at_time(1.36)
   app.rig_controller.find_node("rootdummy").rotate_y(.65)
   app.rig_controller.find_node("pelvis_g").rotate_z(.21)
   app._resync_limb_targets_from_current_pose()
   var before=MdlExporter.capture_pose(app.get_node("Rig"))
   var keys=app._keyframes.duplicate(true)
   # A previous zero-rotation operation must not overwrite pasted rotations.
   app._zero_basis_overrides.append(app.rig_controller.find_node(copied.keys()[0]))
   app._on_paste_selection_requested()
   verify(app,copied,bases,before)
   await process_frame
   verify(app,copied,bases,before)
   assert(app._keyframes==keys,"Paste unexpectedly edited saved animation")
   app._undo()
   var restored=MdlExporter.capture_pose(app.get_node("Rig"))
   for n in before:assert(restored[n].is_equal_approx(before[n]),"Undo "+n)
   app._on_paste_selection_requested()
   app.side_panel.timeline.set_current_time(1.36)
   app._on_save_to_timeline_requested()
   app._apply_pose_at_time(0)
   app._apply_pose_at_time(1.36)
   verify(app,copied,bases,before)
   print("PASS ",gender," ",ids," real 0.21 -> 1.36, parent yaw/tilt, saved key, attachment, untouched parts, Undo")
 quit()
