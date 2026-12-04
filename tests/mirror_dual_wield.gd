extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var app=load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 for gender in ["a_ba","a_fa"]:
  app._on_gender_selected("res://assets/nwn/"+gender+".glb")
  app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
  app.side_panel._firearm=""
  app.side_panel._left_weapon_model="vibroknife"
  app.side_panel._add_weapon("rhand","right_weapon",Color.CYAN)
  app.side_panel._add_weapon("lhand","left_weapon",Color.CYAN)
  assert(app.side_panel.has_dual_wield_weapons())
  var rig=app.get_node("Rig")
  var controller=app.rig_controller
  controller.find_node("rootdummy").rotate_y(.4)
  controller.find_node("lbicep_g").rotate_x(.3)
  controller.find_node("lhand").position+=Vector3(.01,.02,.03)
  app._resync_limb_targets_from_current_pose()
  var before=MdlExporter.capture_pose(rig)
  var pivot=PoseMirror._snapshot_global(controller.find_node("rootdummy"),before,rig).origin
  var previews=app.side_panel._weapon_meshes.duplicate()
  var expected={}
  for target in ["rhand","lhand"]:
   var source="lhand" if target=="rhand" else "rhand"
   var original=PoseMirror._snapshot_global(controller.find_node(source),before,rig)
   expected[target]=Transform3D(PoseMirror.REFLECT_X*original.basis*PoseMirror.REFLECT_X,pivot+PoseMirror.REFLECT_X*(original.origin-pivot))
  app._on_mirror_entire_pose_requested()
  await process_frame
  var mirrored=MdlExporter.capture_pose(rig)
  for target in expected:
   var actual=PoseMirror._snapshot_global(controller.find_node(target),mirrored,rig)
   assert(actual.is_equal_approx(expected[target]),"Opposite-hand mount reflection "+target)
   assert(actual.basis.determinant()>.99)
   assert(app.side_panel._weapon_meshes[target]==previews[target],"Equipment identity changed")
  var text=MdlExporter.export_animation(rig,"dual_mirror",1,[{"time":0.0,"transforms":mirrored}])
  var clean=load("res://assets/nwn/"+gender+".glb").instantiate()
  var imported=MdlImporter.parse(text,clean).keyframes[0].transforms
  clean.free()
  for n in mirrored: assert(imported[n].is_equal_approx(mirrored[n]),"TXT round trip "+n)
  app._on_mirror_entire_pose_requested()
  var twice=MdlExporter.capture_pose(rig)
  for n in before: assert(twice[n].is_equal_approx(before[n]),"Twice mirror "+n)
  app._undo()
  var undone=MdlExporter.capture_pose(rig)
  for n in mirrored: assert(undone[n].is_equal_approx(mirrored[n]),"Undo "+n)
  app.side_panel._on_weapon_toggled(false,"lhand","left_weapon",Color.CYAN)
  assert(not app.side_panel.has_dual_wield_weapons())
  print("PASS dual wield ",gender," mounts, equipment identity, frame stability, TXT round trip, double mirror and Undo")
 quit()
