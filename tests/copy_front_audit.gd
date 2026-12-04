extends SceneTree
func _initialize(): call_deferred("run")
func assert_pose(actual: Dictionary,expected: Dictionary,label: String):
 for n in expected: assert(actual[n].is_equal_approx(expected[n]),label+" "+n)
func run():
 var app=load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 for model in ["a_ba","a_fa"]:
  app._on_gender_selected("res://assets/nwn/"+model+".glb")
  for id in ["left_hand","right_foot","pelvis","torso","right_weapon","left_arm"]:
   app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
   app.rig_controller.select_component(id)
   var chain=app.rig_controller.get_component_chain(id)
   var wanted={}
   for n in chain:
    var node=app.rig_controller.find_node(n)
    node.position+=Vector3(.02,.01,-.01)
    node.rotate_y(.17)
    wanted[n]=node.transform
   app._resync_limb_targets_from_current_pose()
   app._on_copy_selection_requested()
   var parent=app.rig_controller.find_node(chain[0]).get_parent()
   parent.rotate_y(.2)
   var parent_before=parent.transform
   var copied_bases=app._copied_component_pose.rig_bases.duplicate()
   for n in chain:app.rig_controller.find_node(n).position+=Vector3(.07,.04,.03)
   var before=MdlExporter.capture_pose(app.get_node("Rig"))
   var keys=app._keyframes.duplicate(true)
   app._playing=true
   app._on_paste_selection_requested()
   assert(not app._playing)
   assert(parent.transform.is_equal_approx(parent_before))
   for n in wanted:
    var node=app.rig_controller.find_node(n)
    assert(node.position.is_equal_approx(wanted[n].origin),"single position "+id)
    assert((app.get_node("Rig").global_basis.inverse()*node.global_basis).is_equal_approx(copied_bases[n]),"single orientation "+id)
   await process_frame
   for n in wanted:
    var node=app.rig_controller.find_node(n)
    assert(node.position.is_equal_approx(wanted[n].origin),"single position after frame "+id)
    assert((app.get_node("Rig").global_basis.inverse()*node.global_basis).is_equal_approx(copied_bases[n]),"single orientation after frame "+id)
   assert(app._keyframes==keys)
   app._undo()
   assert_pose(MdlExporter.capture_pose(app.get_node("Rig")),before,"single Undo")
  app._on_open_file_requested("res://references/a_ba__2hreadyr.txt")
  app.rig_controller.select_all_body()
  app.rig_controller.find_node("neck_g").rotate_y(.3)
  app.rig_controller.find_node("rhand").position+=Vector3(.04,.02,0)
  var all_before=MdlExporter.capture_pose(app.get_node("Rig"))
  app._on_copy_selection_requested()
  app.rig_controller.find_node("rootdummy").position+=Vector3(.2,.3,.1)
  app.rig_controller.find_node("neck_g").rotate_x(.2)
  app.rig_controller.find_node("rhand").position+=Vector3(.1,0,0)
  app._on_paste_selection_requested()
  assert_pose(MdlExporter.capture_pose(app.get_node("Rig")),all_before,"All selection")
  app._on_copy_key_requested()
  app.side_panel.timeline.set_current_time(.7)
  app._playing=true
  app._on_paste_key_requested()
  assert(not app._playing)
  await process_frame
  assert_pose(MdlExporter.capture_pose(app.get_node("Rig")),all_before,"whole key")
  for setup in [["2hreadyr","greatsword"],["plreadyr","doublestaff"]]:
   app._on_open_file_requested("res://references/a_ba__"+setup[0]+".txt")
   app.rig_controller.deselect()
   app.side_panel._firearm=setup[1]
   app.side_panel._add_weapon("rhand","right_weapon",Color.CYAN)
   var camera=app.get_node("Camera3D")
   camera.set_view_mode("front")
   var camera_before=camera.global_transform
   var root_node=app.rig_controller.find_node("rootdummy")
   var origin=root_node.global_position
   var pivot=camera.unproject_position(origin)
   var before=MdlExporter.capture_pose(app.get_node("Rig"))
   var projected={}
   for n in before:projected[n]=camera.unproject_position(app.rig_controller.find_node(n).global_position)
   var weapon=app.side_panel._weapon_meshes.rhand
   var weapon_before=weapon.global_transform
   var weapon_mesh=weapon.mesh
   app._on_mirror_entire_pose_requested()
   assert(camera.global_transform.is_equal_approx(camera_before))
   assert(root_node.global_position.is_equal_approx(origin))
   for n in projected:
    var source=n if n in PoseMirror.ATTACHMENT_NODES else PoseMirror._source_name(n,before)
    if source.is_empty():continue
    var after=camera.unproject_position(app.rig_controller.find_node(n).global_position)
    var wanted=Vector2(2*pivot.x-projected[source].x,projected[source].y)
    assert(after.distance_to(wanted)<.02,model+" Front mirror "+n+" error "+str(after.distance_to(wanted)))
   for point in [Vector3.ZERO,Vector3(0,0,-.4),Vector3(0,0,.15)]:
    var screen_before=camera.unproject_position(weapon_before*point)
    var screen_after=camera.unproject_position(weapon.global_transform*point)
    assert(screen_after.distance_to(Vector2(2*pivot.x-screen_before.x,screen_before.y))<.02,"weapon Front")
   assert(weapon.mesh==weapon_mesh)
   assert(weapon.global_basis.determinant()>.99)
   var mirrored=MdlExporter.capture_pose(app.get_node("Rig"))
   var txt=MdlExporter.export_animation(app.get_node("Rig"),"mirror",1,[{"time":0.0,"transforms":mirrored}])
   var clean=load("res://assets/nwn/"+model+".glb").instantiate()
   var imported=MdlImporter.parse(txt,clean).keyframes[0].transforms
   clean.free()
   assert_pose(imported,mirrored,"mirror TXT round trip")
   app._on_mirror_entire_pose_requested()
   assert_pose(MdlExporter.capture_pose(app.get_node("Rig")),before,"double mirror")
  print("PASS ",model," single/group/all/key copy, Undo, Front mirror joints and weapon, TXT round trip, double mirror")
 quit()
