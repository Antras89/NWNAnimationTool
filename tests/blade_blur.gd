extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var app = load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 var replacements = {}
 for hand in ["rhand","lhand"]:
  var weapon = MeshInstance3D.new()
  weapon.mesh = CylinderMesh.new()
  var material = StandardMaterial3D.new()
  material.emission_enabled = true
  material.emission = Color.YELLOW
  weapon.material_override = material
  app.add_child(weapon)
  replacements[hand] = weapon
 app.side_panel._weapon_meshes = replacements
 var q = app.qol
 var tip = q._weapon_trail_tip(replacements.rhand)
 q.controls.blade_blur.button_pressed = true
 for hand in replacements:
  assert(q.blade_blurs[hand].segments.size() == 1)
  assert(q.blade_blurs[hand].ribbon.mesh == null)
  replacements[hand].rotate_z(.15)
 q._update_blade_blur(.016)
 for hand in replacements:
  assert(q.blade_blurs[hand].ribbon.mesh.get_surface_count() == 1)
  assert(replacements[hand].material_override.emission == Color.YELLOW)
 assert(q._weapon_trail_tip(replacements.rhand).is_equal_approx(tip))
 for i in 12: q._update_blade_blur(.016)
 for hand in replacements: assert(q.blade_blurs[hand].ribbon.mesh == null,"Stopped blade must fade")
 replacements.rhand.rotate_z(.15)
 q._update_blade_blur(.016)
 assert(q.blade_blurs.rhand.ribbon.mesh != null)
 q.clear_trail()
 assert(q.blade_blurs.rhand.ribbon.mesh == null)
 replacements.rhand.free()
 q._update_blade_blur(.016)
 assert(not q.blade_blurs.has("rhand"))
 q.controls.blade_blur.button_pressed = false
 assert(q.blade_blurs.is_empty())
 assert(replacements.lhand.get_child_count() == 0)
 print("PASS R/L blade motion ribbons, stationary fade, clear, freed weapons, unchanged materials and Trail")
 app.queue_free()
 await process_frame
 quit()
