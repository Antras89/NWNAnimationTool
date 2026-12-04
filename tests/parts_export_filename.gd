extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var app=load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 var exporter
 for child in app.get_children():
  if child.get_script()==load("res://scripts/animation_parts.gd"):exporter=child
 assert(exporter!=null)
 app.rig_controller.deselect()
 for id in ["torso","right_upper_arm","right_forearm","right_hand","right_weapon"]:
  app.rig_controller.select_component(id,true)
 exporter._use_selection()
 assert(exporter.root_picker.get_item_text(exporter.root_picker.selected)=="torso_g")
 assert(not exporter.checks.rootdummy.button_pressed)
 assert(not exporter.checks.pelvis_g.button_pressed)
 assert(not exporter.checks.rthigh_g.button_pressed)
 print("PASS upper-body selection defaults to torso_g; no root or leg tracks selected")
 app.side_panel.set_anim_name("01")
 for scope in ["rootdummy","torso_g"]:
  var selected: Array[String]=["rbicep_g","rforearm_g","rhand_g","rhand"]
  var prepared=exporter.build_parts(app.get_node("Rig"),"01",2.36,[],scope,selected)
  assert(not prepared.has("error"))
  exporter.pending_text=prepared.text
  var path="user://parts-export-check-"+scope+"/sw_saberward.txt"
  DirAccess.make_dir_recursive_absolute(path.get_base_dir())
  exporter._save(path)
  var saved=FileAccess.get_file_as_string(path)
  var expected=prepared.text.replace("newanim 01 ","newanim sw_saberward ").replace("doneanim 01 ","doneanim sw_saberward ")
  assert(saved==expected,"Export changed more than its name")
  assert(app.side_panel.get_anim_name()=="sw_saberward")
  assert(saved.contains("animroot "+scope))
  print("PASS selected parts filename -> both declarations; ",scope,", selected tracks unchanged")
 # The ordinary animation and current-pose dialogs already use the filename.
 app.side_panel.set_anim_name("01")
 app.side_panel._export_current_pose=false
 var path="user://parts-export-check-full/sw_saberward.txt"
 DirAccess.make_dir_recursive_absolute(path.get_base_dir())
 app.side_panel._on_save_file_selected(path)
 assert(FileAccess.get_file_as_string(path).begins_with("newanim sw_saberward "))
 app.side_panel._export_current_pose=true
 app.side_panel._on_save_file_selected(path)
 assert(FileAccess.get_file_as_string(path).begins_with("newanim sw_saberward "))
 print("PASS full animation/current pose filename naming")
 quit()
