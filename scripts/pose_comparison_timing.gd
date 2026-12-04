extends Node
var app: Node
var timing: AcceptDialog
var percent: SpinBox
var shift: SpinBox
var notice: Label
var show_button: Button
var ghosts: Array = []
var signature := 0
var clipboard: Array = []

func _ready() -> void:
	name = "PoseComparisonTiming"
	app = get_parent()
	var bar = app.side_panel.get_node("RightPoseTools/PoseToolsToolbar")
	show_button = Button.new()
	show_button.text = "Ghost poses"
	show_button.toggle_mode = true
	show_button.tooltip_text = "Previous key: cyan. Next key: orange. Preview only; never exported."
	bar.add_child(show_button)
	app.qol._button(bar,"Key timing...",open_timing)
	app.side_panel.timeline.copy_keys_requested.connect(copy_keys)
	app.side_panel.timeline.paste_keys_requested.connect(paste_keys)
	_build_timing()

func _clone(source: Node3D, pose: Dictionary, color: Color) -> Node3D:
	var result: Node3D = Node3D.new()
	if source is MeshInstance3D:
		result.free()
		var mesh := MeshInstance3D.new()
		mesh.mesh = source.mesh
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = color
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.no_depth_test = true
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		result = mesh
	result.name = source.name
	result.transform = pose.get(str(source.name), source.transform)
	result.visible = source.visible
	for child in source.get_children():
		if child is Node3D and not child is CollisionObject3D and not child is CollisionShape3D and not child.is_queued_for_deletion():
			result.add_child(_clone(child,pose,color))
	return result

# Appearance changes can replace meshes without changing the rig or keyframes.
func _appearance_signature(node: Node3D, values: Array) -> void:
	if node.is_queued_for_deletion(): return
	values.append(node.visible)
	if node is MeshInstance3D: values.append(node.mesh)
	for child in node.get_children():
		if child is Node3D and not child is CollisionObject3D and not child is CollisionShape3D:
			_appearance_signature(child,values)

func _process(_delta: float) -> void:
	if not show_button.button_pressed:
		for ghost in ghosts: ghost.hide()
		signature = 0
		return
	var previous: Dictionary = {}
	var next: Dictionary = {}
	var t: float = app.side_panel.timeline.current_time
	for key in app._keyframes:
		if float(key.time) < t-0.00001: previous = key
		elif float(key.time) > t+0.00001:
			next = key
			break
	var rig = app.get_node("Rig")
	var appearance: Array = []
	_appearance_signature(rig,appearance)
	var stamp := hash([previous,next,app._current_model_path,appearance,app.side_panel._weapon_meshes,app.side_panel._firearm,app.side_panel._left_weapon_model])
	if stamp == signature: return
	signature = stamp
	for ghost in ghosts:
		ghost.hide()
		ghost.queue_free()
	ghosts.clear()
	var candidates := [previous,next]
	for i in 2:
		if candidates[i].is_empty(): continue
		var color := Color(.1,.8,1,.25) if i == 0 else Color(1,.5,.1,.25)
		var ghost := _clone(rig,candidates[i].transforms,color)
		ghost.name = "PreviousPosePreview" if i == 0 else "NextPosePreview"
		app.add_child(ghost)
		ghosts.append(ghost)

func copy_keys() -> bool:
	var selected: Array = app.side_panel.timeline.selected_times
	var copied: Array = []
	for key in app._keyframes:
		for t in selected:
			if is_equal_approx(float(key.time),float(t)):
				copied.append(key.duplicate(true))
				break
	if copied.is_empty(): return _reject("Select timeline keys first.")
	clipboard = copied
	app.side_panel.set_status("Copied %d keys. Move the playhead and press Ctrl+V." % clipboard.size())
	return true

func paste_keys() -> bool:
	if clipboard.is_empty(): return _reject("Copy timeline keys first (Ctrl+C).")
	var start: float = app.side_panel.timeline.current_time
	var pasted: Array = clipboard.duplicate(true)
	var times: Array = []
	for key in pasted:
		key.time = start + float(key.time) - float(clipboard[0].time)
		times.append(key.time)
	# Replace keys at matching timestamps, preserve all other keys.
	var retained: Array = []
	for key in app._keyframes:
		var replace := false
		for t in times:
			if absf(float(key.time)-float(t)) < .00001: replace = true
		if not replace: retained.append(key)
	app._push_undo_snapshot()
	app._on_play_toggled(false)
	app.side_panel.set_playing(false)
	app.qol.release_constraints()
	retained.append_array(pasted)
	retained.sort_custom(func(a,b): return a.time < b.time)
	app._keyframes = retained
	app._anim_length = maxf(app._anim_length,float(times[-1]))
	app.side_panel.set_duration(app._anim_length)
	app._refresh_timeline_markers()
	app.side_panel.timeline.selected_times = times
	app.side_panel.timeline.selection_anchor = times[0]
	app.side_panel.timeline.queue_redraw()
	app._apply_pose_at_time(start)
	app.qol.refresh_keys()
	app.side_panel.set_status("Pasted %d keys from %.2fs; matching timestamps replaced. Ctrl+Z to undo." % [pasted.size(),start])
	return true

func _build_timing() -> void:
	timing = AcceptDialog.new()
	timing.title = "Selected key timing"
	timing.get_ok_button().text = "Apply"
	timing.dialog_hide_on_ok = false
	app.add_child(timing)
	var box := VBoxContainer.new()
	timing.add_child(box)
	app.qol._label(box,"Select timeline keys with click / Shift+click.\n50% = twice as fast; 200% = twice as slow.\nThe first selected key is the time-scaling anchor.")
	percent = SpinBox.new()
	percent.min_value = 1; percent.max_value = 1000; percent.step = 1; percent.value = 100
	percent.prefix = "Duration % "
	box.add_child(percent)
	shift = SpinBox.new()
	shift.min_value = -3600; shift.max_value = 3600; shift.step = .01
	shift.prefix = "Shift (s) "
	box.add_child(shift)
	notice = Label.new()
	notice.custom_minimum_size.x = 420
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(notice)
	timing.confirmed.connect(func():
		if retime_selected(percent.value/100.0,shift.value): timing.hide())

func open_timing() -> void:
	percent.value = 100; shift.value = 0
	notice.text = "Only selected keys move. Other keys and animation duration stay unchanged. Crossing other keys is blocked."
	timing.popup_centered(Vector2i(460,240))

func _reject(message: String) -> bool:
	notice.text = message
	app.side_panel.set_status(message)
	return false

func retime_selected(factor: float, offset: float) -> bool:
	if not is_finite(factor) or not is_finite(offset) or factor<=0: return _reject("Invalid timing values.")
	var indices: Array[int] = []
	for i in app._keyframes.size():
		for selected in app.side_panel.timeline.selected_times:
			if is_equal_approx(float(app._keyframes[i].time),float(selected)):
				indices.append(i); break
	if indices.is_empty(): return _reject("Select timeline keys first (click / Shift+click).")
	if indices.size()==1 and not is_equal_approx(factor,1.0): return _reject("Select at least two keys to change their duration.")
	var first: float = app._keyframes[indices[0]].time
	var times: Array[float] = []
	var selected_times: Array = []
	for i in app._keyframes.size():
		var original: float = app._keyframes[i].time
		var next := first+(original-first)*factor+offset if i in indices else original
		if next < 0 or next > app._anim_length: return _reject("Selected keys would leave the animation duration.")
		if not times.is_empty() and next-times[-1]<0.001: return _reject("Selected keys would overlap or cross another key.")
		times.append(next)
		if i in indices: selected_times.append(next)
	app._push_undo_snapshot()
	app._on_play_toggled(false)
	app.side_panel.set_playing(false)
	app.qol.release_constraints()
	for i in indices: app._keyframes[i].time = times[i]
	app._refresh_timeline_markers()
	app.side_panel.timeline.selected_times = selected_times
	app.side_panel.timeline.selection_anchor = selected_times[0]
	app.side_panel.timeline.queue_redraw()
	app._apply_pose_at_time(app.side_panel.timeline.current_time)
	app.qol.refresh_keys()
	app.side_panel.set_status("Retimed %d selected keys. Other keys unchanged; Ctrl+Z to undo." % indices.size())
	return true
