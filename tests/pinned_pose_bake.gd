extends SceneTree
func _initialize():call_deferred("run")
func run():
 var app=load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 for gender in ["a_ba","a_fa"]:
  app._on_gender_selected("res://assets/nwn/"+gender+".glb")
  for method in ["Set","Save","Memory"]:
   app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
   app.side_panel.timeline.set_current_time(0)
   app._apply_pose_at_time(0)
   app.qol.controls.left_leg.button_pressed=true
   app.qol.controls.right_leg.button_pressed=true
   var targets=app.qol.pins.duplicate(true)
   # Change the body before any process frame can solve the feet.
   app.rig_controller.find_node("rootdummy").position+=Vector3(.01,-.015,.01)
   var path="user://pinned-pose-test.txt"
   if method=="Set":app._on_save_to_timeline_requested()
   elif method=="Save":app._on_save_file_requested(path,"pinned_pose")
   else:app._on_pose_memory_save(0)
   var solved=MdlExporter.capture_pose(app.get_node("Rig"))
   for id in targets:
    var foot=app.rig_controller.get_chain_nodes(id)[2]
    assert(foot.global_position.distance_to(targets[id].transform.origin)<.001,method+" pinned foot position")
    assert(foot.global_basis.is_equal_approx(targets[id].transform.basis),method+" pinned foot rotation")
   var text=""
   if method=="Memory":text=MdlExporter.export_animation(app.get_node("Rig"),"pinned_pose",1,[{"time":0.0,"transforms":app._pose_memory[0]}])
   elif method=="Set":text=MdlExporter.export_animation(app.get_node("Rig"),"pinned_pose",app._anim_length,app._keyframes)
   else:text=FileAccess.get_file_as_string(path)
   # Strip all editor flags: the exported joint transforms must be sufficient.
   var clean_lines=PackedStringArray()
   for line in text.split("\n"):
    if not line.begins_with("#"):clean_lines.append(line)
   var parsed=MdlImporter.parse("\n".join(clean_lines),app.get_node("Rig"))
   app.qol.release_constraints()
   app._keyframes=parsed.keyframes
   app._apply_pose_at_time(0)
   for name in ["rootdummy","pelvis_g","lthigh_g","lshin_g","lfoot_g","rthigh_g","rshin_g","rfoot_g"]:
    assert(app.rig_controller.find_node(name).transform.is_equal_approx(solved[name]),method+" exported solved leg "+name)
   assert(app.qol.pins.is_empty())
   print("PASS ",gender," ",method," actual pinned legs survive TXT without pin metadata")
 quit()
