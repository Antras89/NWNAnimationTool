extends Node3D

# Short-lived world-space ribbons swept by luminous blades. Never exported.
const LIFETIME := 0.12
var segments: Array = []
var history: Array = []
var clock := 0.0
var last_timeline_time := -1.0
var ribbon: MeshInstance3D

static func attach(source: Node3D) -> Node3D:
 var holder = load("res://scripts/blade_blur.gd").new()
 holder.name = "BladeBlurPreview"
 holder.set_meta("preview_blur", true)
 holder.top_level = true
 holder._collect(source, Transform3D.IDENTITY)
 source.add_child(holder)
 holder.global_transform = Transform3D.IDENTITY
 holder._build_ribbon()
 return holder

func _build_ribbon() -> void:
 ribbon = MeshInstance3D.new()
 ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(ribbon)
 var shader := Shader.new()
 shader.code = """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
void fragment() {
 float edge = smoothstep(0.0,0.07,UV.x) * (1.0-smoothstep(0.93,1.0,UV.x));
 ALBEDO = mix(COLOR.rgb,vec3(1.0),0.72 * edge);
 ALPHA = COLOR.a * edge;
}
"""
 var material := ShaderMaterial.new()
 material.shader = shader
 ribbon.material_override = material

func _collect(node: Node3D, relative: Transform3D) -> void:
 if node.has_meta("preview_blur") or not node.visible: return
 if node is MeshInstance3D and node.mesh != null:
  for i in node.mesh.get_surface_count():
   var material = node.get_active_material(i)
   if not material is StandardMaterial3D: continue
   var emitter: bool = node.mesh is QuadMesh and material.blend_mode == BaseMaterial3D.BLEND_MODE_ADD and material.albedo_texture != null
   if not emitter and not material.emission_enabled: continue
   var arrays: Array = node.mesh.surface_get_arrays(i)
   var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   if vertices.is_empty(): continue
   var box := AABB(vertices[0],Vector3.ZERO)
   for vertex in vertices: box = box.expand(vertex)
   var axis := box.get_longest_axis_index()
   if box.size[axis] < .15: continue
   var a := box.get_center()
   var b := a
   a[axis] = box.position[axis]
   b[axis] = box.end[axis]
   a = relative * a
   b = relative * b
   var tint: Color = material.emission if material.emission_enabled else material.albedo_color
   if emitter: tint = _texture_color(material.albedo_texture)
   var duplicate := false
   for segment in segments:
    if (a.distance_to(segment.a) < .035 and b.distance_to(segment.b) < .035) or (a.distance_to(segment.b) < .035 and b.distance_to(segment.a) < .035):
     duplicate = true
   if not duplicate: segments.append({"a":a,"b":b,"color":tint})
 for child in node.get_children():
  if child is Node3D: _collect(child,relative * child.transform)

func _texture_color(texture: Texture2D) -> Color:
 var image := texture.get_image()
 if image == null or image.is_empty(): return Color(1,.65,.1)
 var total := Vector3.ZERO
 var weight := 0.0
 for y in 16:
  for x in 16:
   var color := image.get_pixel(mini(image.get_width()-1,x*image.get_width()/16),mini(image.get_height()-1,y*image.get_height()/16))
   var w := color.a * maxf(color.r,maxf(color.g,color.b))
   total += Vector3(color.r,color.g,color.b)*w
   weight += w
 if weight < .001: return Color(1,.65,.1)
 total /= weight
 total /= maxf(.001,maxf(total.x,maxf(total.y,total.z)))
 return Color(total.x,total.y,total.z)

func clear_history() -> void:
 history.clear()
 if is_instance_valid(ribbon): ribbon.mesh = null

func advance(delta: float, timeline_time: float) -> void:
 var source = get_parent()
 if not is_instance_valid(source) or not source.is_visible_in_tree():
  clear_history()
  return
 if timeline_time < last_timeline_time or absf(timeline_time-last_timeline_time) > .25:
  clear_history()
 last_timeline_time = timeline_time
 clock += maxf(delta,0.0)
 while not history.is_empty() and clock-history[0].time > LIFETIME:
  history.pop_front()
 var points: Array = []
 for segment in segments:
  points.append([source.to_global(segment.a),source.to_global(segment.b)])
 if not history.is_empty():
  for i in points.size():
   if maxf(points[i][0].distance_to(history[-1].points[i][0]),points[i][1].distance_to(history[-1].points[i][1])) > .8:
    clear_history()
    break
 history.append({"time":clock,"points":points})
 if history.size() > 48: history.pop_front()
 var mesh := ImmediateMesh.new()
 var started := false
 for index in range(1,history.size()):
  var previous: Dictionary = history[index-1]
  var current: Dictionary = history[index]
  for i in segments.size():
   var p: Array = previous.points[i]
   var q: Array = current.points[i]
   if maxf(p[0].distance_to(q[0]),p[1].distance_to(q[1])) < .001: continue
   if not started:
    mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
    started = true
   var old_alpha := pow(maxf(0,1.0-(clock-previous.time)/LIFETIME),1.5)*.8
   var new_alpha := pow(maxf(0,1.0-(clock-current.time)/LIFETIME),1.5)*.8
   _vertex(mesh,p[0],0,segments[i].color,old_alpha)
   _vertex(mesh,p[1],1,segments[i].color,old_alpha)
   _vertex(mesh,q[1],1,segments[i].color,new_alpha)
   _vertex(mesh,p[0],0,segments[i].color,old_alpha)
   _vertex(mesh,q[1],1,segments[i].color,new_alpha)
   _vertex(mesh,q[0],0,segments[i].color,new_alpha)
 if started:
  mesh.surface_end()
  ribbon.mesh = mesh
 else: ribbon.mesh = null

func _vertex(mesh: ImmediateMesh, point: Vector3, along: float, tint: Color, opacity: float) -> void:
 tint.a = opacity
 mesh.surface_set_color(tint)
 mesh.surface_set_uv(Vector2(along,0))
 mesh.surface_add_vertex(point)
