extends SceneTree
func _initialize():call_deferred("run")
func run():
 var app=load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 for gender in ["a_ba","a_fa"]:
  app._on_gender_selected("res://assets/nwn/"+gender+".glb")
  app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
  app.qol.controls.free_right_weapon.button_pressed=true
  app.qol.controls.free_left_weapon.button_pressed=true
  assert(app.qol.free_weapons.size()==2)
  var pinned=app.qol.free_weapons.duplicate()
  for side in ["r","l"]:
   var hand=app.rig_controller.find_node(side+"hand_g")
   hand.position+=Vector3(.03,.02,.01)
   hand.rotate_x(.3)
  app._resync_limb_targets_from_current_pose()
  await process_frame
  for n in pinned:assert(app.rig_controller.find_node(n).global_transform.is_equal_approx(pinned[n]),"Weapon drift "+n)
  # Set must enforce locks even before the next process frame.
  app.rig_controller.find_node("rhand_g").rotate_y(.2)
  app.side_panel.timeline.set_current_time(.7)
  app._on_save_to_timeline_requested()
  for n in pinned:assert(app.rig_controller.find_node(n).global_transform.is_equal_approx(pinned[n]))
  app.qol.controls.free_right_weapon.button_pressed=false
  app.rig_controller.find_node("rhand_g").rotate_y(.2)
  app.qol.apply_constraints()
  assert(not app.rig_controller.find_node("rhand").global_transform.is_equal_approx(pinned.rhand))
  assert(app.rig_controller.find_node("lhand").global_transform.is_equal_approx(pinned.lhand))
  app.qol.release_constraints()
  app._apply_pose_at_time(.7)
  for n in pinned:assert(app.rig_controller.find_node(n).global_transform.is_equal_approx(pinned[n]),"Saved mount "+n)
  assert(app.qol.free_weapons.is_empty())
  var pose=MdlExporter.capture_pose(app.get_node("Rig"))
  var text=MdlExporter.export_animation(app.get_node("Rig"),"freeweapon",1,[{"time":0.0,"transforms":pose}])
  var parsed=MdlImporter.parse(text,app.get_node("Rig"))
  for n in pinned:assert(parsed.keyframes[0].transforms[n].is_equal_approx(pose[n]))
  print("PASS ",gender," independent R/L weapon locks, moved/rotated hands, immediate Set, unlock, playback pose, TXT roundtrip")
 quit()
