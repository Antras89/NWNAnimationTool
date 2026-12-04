extends SceneTree
func _initialize():call_deferred("run")
func run():
 if not FileAccess.file_exists("user://audit-media/detect_pose.json"):
  print("SKIP optional media fixture")
  quit()
  return
 var app=load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 var image_data=JSON.parse_string(FileAccess.get_file_as_string("user://audit-media/detect_pose.json"))
 app._on_ai_pose_received(image_data.world_landmarks)
 app.side_panel.ai_apply_pose_button.pressed.emit()
 await process_frame
 for transform in MdlExporter.capture_pose(app.get_node("Rig")).values():
  assert(transform.origin.is_finite() and transform.basis.is_finite())
 var video=JSON.parse_string(FileAccess.get_file_as_string("user://audit-media/extract_video_poses.json"))
 app._on_video_extraction_done(video.frames,video.duration)
 await app._preview_video_frame()
 await app._on_video_apply_to_timeline()
 assert(not app._keyframes.is_empty())
 for key in app._keyframes:
  for transform in key.transforms.values():assert(transform.origin.is_finite() and transform.basis.is_finite())
 print("PASS image Apply, video Preview and Bake to timeline; finite poses")
 app.qol.library_config_path="user://audit-library-settings.cfg"
 var folder="user://audit-library"
 var f=FileAccess.open(folder+"/top.txt",FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://references/a_ba__2hreadyr.txt"));f.close()
 app.qol._add_pose_folder(folder)
 assert(app.qol.custom_pose_folders.has(folder))
 assert(app.qol.library.size()==1)
 app.qol._remove_pose_folder()
 assert(not app.qol.custom_pose_folders.has(folder))
 assert(FileAccess.file_exists(folder+"/top.txt"))
 print("PASS Add/Remove folder preserves files; isolated test settings")
 quit()
