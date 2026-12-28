extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var app = load("res://scenes/Main.tscn").instantiate()
 root.add_child(app)
 await process_frame
 var q = app.qol
 q.trail_enabled = true
 var replacements = {}
 for hand in ["rhand", "lhand"]:
  var weapon = MeshInstance3D.new()
  var surface = SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  for v in [Vector3(-.02,0,0),Vector3(.02,0,0),Vector3(0,1.2,0)]: surface.add_vertex(v)
  weapon.mesh = surface.commit()
  app.add_child(weapon)
  replacements[hand] = weapon
 app.side_panel._weapon_meshes = replacements
 q.clear_trail()
 q._update_trail()
 for hand in replacements: replacements[hand].position.x += .2
 q._update_trail()
 for hand in replacements:
  assert(q.trail_points[hand].size() == 2)
  assert(q.trails[hand].mesh.get_surface_count() == 1)
  assert(is_equal_approx(q.trail_tips[hand].y,1.2))
 replacements.lhand.hide()
 q._update_trail()
 assert(q.trails.lhand.mesh == null)
 assert(q.trails.rhand.mesh != null)
 replacements.lhand.show()
 q._update_trail()
 assert(q.trail_points.lhand.size() == 1)
 q.clear_trail()
 for hand in replacements: assert(q.trails[hand].mesh == null)
 # Luminous child geometry must contribute to tip position.
 var blade = MeshInstance3D.new()
 var cylinder = CylinderMesh.new()
 cylinder.height = 3.0
 blade.mesh = cylinder
 blade.position.y = 2.0
 replacements.rhand.add_child(blade)
 assert(is_equal_approx(q._weapon_trail_tip(replacements.rhand).y,3.5))
 print("PASS independent R/L ArrayMesh trails, child blades, visibility and clear")
 app.queue_free()
 await process_frame
 quit()
