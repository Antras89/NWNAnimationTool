extends SceneTree
func _initialize(): call_deferred("run")
func run():
 if not FileAccess.file_exists("user://audit-input/flur.glb"):
  print("SKIP optional GLB fixture; place flur.glb and config in user://audit-input")
  quit()
  return
 var app=load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 app._on_retarget_cfg_import_requested("user://audit-input/Mixamo-flur-NWN.cfg")
 assert(not app._retarget_config.is_empty())
 app._on_retarget_load_animation_requested("user://audit-input/flur.glb")
 assert(app._retarget_anim_scene!=null)
 app._on_retarget_bake_requested()
 assert(app._keyframes.size()>2,"Bake has no animation keys")
 var movement=false
 var first=app._keyframes[0].transforms
 for key in app._keyframes:
  for n in first:
   if key.transforms.has(n) and not key.transforms[n].is_equal_approx(first[n]):movement=true
 assert(movement,"Bake is a static pose")
 print("PASS flur GLB, existing bone configuration, Bake ",app._keyframes.size()," keys with motion")
 quit()
