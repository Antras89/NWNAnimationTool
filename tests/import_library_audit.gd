extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var app=load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 var rig=app.get_node("Rig")
 var count=0
 for file in DirAccess.get_files_at("res://references"):
  if file.get_extension()!="txt":continue
  var imported=MdlImporter.parse(FileAccess.get_file_as_string("res://references/"+file),rig)
  assert(imported!=null and not imported.keyframes.is_empty(),"Import "+file)
  var text=MdlExporter.export_animation(rig,imported.anim_name,imported.length,imported.keyframes)
  var reimported=MdlImporter.parse(text,rig)
  assert(reimported!=null and reimported.keyframes.size()==imported.keyframes.size(),"Round trip keys "+file)
  for i in imported.keyframes.size():
   assert(absf(imported.keyframes[i].time-reimported.keyframes[i].time)<.00001)
   for name in imported.keyframes[i].transforms:
    assert(imported.keyframes[i].transforms[name].is_equal_approx(reimported.keyframes[i].transforms[name]),"Round trip transform "+file+" "+name)
  count+=1
 print("PASS ",count," reference animations: import/export/reimport times and transforms")
 var folder="user://audit-library"
 DirAccess.make_dir_recursive_absolute(folder+"/nested")
 var f=FileAccess.open(folder+"/top.txt",FileAccess.WRITE)
 f.store_string("audit");f.close()
 f=FileAccess.open(folder+"/nested/hidden.txt",FileAccess.WRITE)
 f.store_string("audit");f.close()
 var files=app.qol._pose_files(folder,false)
 assert(files.has("top.txt") and not files.has("nested/hidden.txt"))
 app.qol.library=["res://references/a_ba__2hreadyr.txt"]
 app.qol.entries.add_item("test")
 app.qol.entries.select(0)
 app.qol._compare_selected()
 for index in 5:
  app.qol._set_compare_weapon(index)
  assert(app.qol.views.size()==2)
  for view in app.qol.views:
   assert(app.qol._find(view.rig,"rhand").get_node_or_null("CompareWeapon")!=null)
 app.side_panel.ai_load_image_button.pressed.emit()
 assert(app.side_panel.ai_image_dialog.visible,"Image Browse did not open dialog")
 app.side_panel.ai_image_dialog.hide()
 print("PASS nonrecursive library, Compare weapon choices, image Browse signal/dialog")
 quit()
