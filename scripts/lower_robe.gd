extends Node

const BONES := ["fb2_g01", "fb4_g01", "fb1_g01"]
var app: Node
var panel: VBoxContainer
var toggle: Button
var picker: OptionButton
var fields: Array[SpinBox] = []
var preview_check: CheckBox
var copied: Variant = null
var preview: Node3D
var rig: Node3D
var hidden_meshes := {}
var skins: Array = []
var source: Dictionary
var sources := {}

func _ready() -> void:
	app = get_parent()
	process_priority = 100 # Skin follows the final playback/IK pose.
	for gender in ["male", "female"]:
		var file := "chest154_female.json" if gender == "female" else "chest154.json"
		sources[gender] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lower_robe/" + file))
	var toolbar: Control = app.side_panel.viewport_toolbar
	toggle = Button.new()
	toggle.name = "LowerRobeButton"
	toggle.text = "Lower Robe"
	toggle.toggle_mode = true
	toolbar.add_child(toggle)
	toolbar.move_child(toggle, app.side_panel.cloak_button.get_index() + 1)
	panel = VBoxContainer.new()
	panel.name = "LowerRobePanel"
	app.side_panel._sidebar.add_child(panel)
	app.side_panel._sidebar.move_child(panel, 0)
	panel.visible = false
	toggle.toggled.connect(func(on: bool): panel.visible = on)
	var title := Label.new()
	title.text = "Lower Robe"
	panel.add_child(title)
	picker = OptionButton.new()
	picker.name = "Bone"
	picker.fit_to_longest_item = false
	for label in ["Mid: fb2_g01", "Bottom: fb4_g01", "Root: fb1_g01"]: picker.add_item(label)
	panel.add_child(picker)
	picker.item_selected.connect(func(_i: int): _select_bone())
	for axis in ["X", "Y", "Z"]:
		var row := HBoxContainer.new()
		panel.add_child(row)
		var label := Label.new()
		label.text = axis + " °"
		row.add_child(label)
		var field := SpinBox.new()
		field.name = axis
		field.min_value = -360
		field.max_value = 360
		field.step = 0.1
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(field)
		fields.append(field)
		field.value_changed.connect(_rotate)
	var row := HBoxContainer.new()
	panel.add_child(row)
	for label in ["Set key", "Copy", "Paste"]:
		var button := Button.new()
		button.text = label
		row.add_child(button)
		if label == "Set key": button.pressed.connect(app._on_save_to_timeline_requested)
		elif label == "Copy": button.pressed.connect(_copy)
		else: button.pressed.connect(_paste)
	var play := Button.new()
	play.text = "Play / Stop"
	panel.add_child(play)
	play.pressed.connect(func(): app.side_panel.play_button.button_pressed = not app.side_panel.play_button.button_pressed)
	preview_check = CheckBox.new()
	preview_check.text = "Chest 154 preview"
	preview_check.tooltip_text = "Human male/female: original chest154 geometry, skin weights and inverse binds."
	panel.add_child(preview_check)
	preview_check.toggled.connect(_show_preview)
	var note := Label.new()
	note.text = "Local X/Y/Z (degrees).\nCopy/Paste: chosen bone.\nSet key: current full pose."
	note.add_theme_font_size_override("font_size", 11)
	panel.add_child(note)
	_select_bone(false)

func _bone() -> Node3D:
	return app.rig_controller.find_node(BONES[picker.selected])

func _select_bone(select: bool = true) -> void:
	if select: app.rig_controller.select_component(BONES[picker.selected])
	_refresh_fields()

func _refresh_fields() -> void:
	var bone := _bone()
	if bone == null: return
	var value: Vector3 = bone.rotation_degrees
	for i in 3:
		if not fields[i].get_line_edit().has_focus(): fields[i].set_value_no_signal(value[i])

func _rotate(_value: float) -> void:
	var bone := _bone()
	if bone == null: return
	app._push_undo_snapshot()
	bone.rotation_degrees = Vector3(fields[0].value, fields[1].value, fields[2].value)

func _copy() -> void:
	if _bone() != null: copied = _bone().basis

func _paste() -> void:
	if copied == null or _bone() == null: return
	app._push_undo_snapshot()
	_bone().basis = copied
	for field in fields: field.get_line_edit().release_focus()
	_refresh_fields()

func _process(_delta: float) -> void:
	if rig != null and rig != app.get_node("Rig"):
		_show_preview(preview_check.button_pressed)
	preview_check.disabled = false
	picker.disabled = _bone() == null
	for field in fields: field.editable = _bone() != null
	if panel.visible: _refresh_fields()
	for entry in skins:
		var skeleton: Skeleton3D = entry.skeleton
		for i in entry.names.size():
			var bone: Node3D = app.rig_controller.find_node(entry.names[i])
			var pose: Transform3D = skeleton.global_transform.affine_inverse() * bone.global_transform
			skeleton.set_bone_pose_position(i, pose.origin)
			skeleton.set_bone_pose_rotation(i, pose.basis.get_rotation_quaternion())
			skeleton.set_bone_pose_scale(i, pose.basis.get_scale())

static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[2], -a[1])

func _show_preview(enabled: bool) -> void:
	if is_instance_valid(preview):
		preview.get_parent().remove_child(preview)
		preview.queue_free()
	preview = null
	skins.clear()
	for node in hidden_meshes:
		if is_instance_valid(node): node.mesh = hidden_meshes[node]
	hidden_meshes.clear()
	rig = null
	if not enabled: return
	var female: bool = app._current_model_path.ends_with("a_fa.glb")
	source = sources["female" if female else "male"]
	rig = app.get_node("Rig")
	app.rig_controller.deselect()
	# Remove only geometry, preserving bone visibility, children, and Cloak state.
	for name in ["torso_g", "belt_g1", "belt_g", "belt_pelvis", "fb1_g01", "fb2_g01", "fb4_g01", "ff1_g01", "ff2_g01", "ff4_g01"]:
		var node := app.rig_controller.find_node(name) as MeshInstance3D
		if node != null:
			hidden_meshes[node] = node.mesh
			node.mesh = null
	preview = Node3D.new()
	preview.name = "Chest154Preview"
	app.add_child(preview)
	for data in source.meshes:
		var skeleton := Skeleton3D.new()
		preview.add_child(skeleton)
		var names: Array = data.binds.keys()
		var skin := Skin.new()
		for i in names.size():
			skeleton.add_bone(names[i])
			var bind: Dictionary = data.binds[names[i]]
			var q: Array = bind.q
			skin.add_bind(i, Transform3D(Basis(Quaternion(q[0],q[2],-q[1],q[3]).normalized()), _v(bind.t)))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for face in data.faces:
			for corner in [0,2,1]:
				var index := int(face[corner])
				var bone_indices := PackedInt32Array([0,0,0,0])
				var weights := PackedFloat32Array([0,0,0,0])
				for j in data.weights[index].size():
					bone_indices[j] = names.find(data.weights[index][j][0])
					weights[j] = data.weights[index][j][1]
				st.set_bones(bone_indices)
				st.set_weights(weights)
				st.set_uv(Vector2(data.uv[index][0],1.0-data.uv[index][1]))
				st.add_vertex(_v(data.vertices[index]))
		st.generate_normals()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(.52,.57,.63)
		mat.roughness = .8
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		st.set_material(mat)
		var mesh := MeshInstance3D.new()
		skeleton.add_child(mesh)
		mesh.mesh = st.commit()
		mesh.skin = skin
		mesh.skeleton = NodePath("..")
		mesh.custom_aabb = AABB(Vector3(-3,-3,-3),Vector3(6,6,6))
		skins.append({"skeleton":skeleton,"names":names,"mesh":mesh})
	_process(0)
	app.side_panel.set_status(("Human Female" if female else "Human Male") + " + chest154 (neutral material; original skin weights).")
