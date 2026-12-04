extends Node

var app: Node
var dialog: ConfirmationDialog
var root_picker: OptionButton
var checks := {}
var status: Label
var save_dialog: FileDialog
var pending_text := ""

func _ready() -> void:
	app = get_parent()
	dialog = ConfirmationDialog.new()
	dialog.title = "Save animation parts"
	dialog.ok_button_text = "Save TXT..."
	app.add_child(dialog)
	var box := VBoxContainer.new()
	dialog.add_child(box)
	var label := Label.new()
	label.text = "Animroot — exported animation scope"
	box.add_child(label)
	root_picker = OptionButton.new()
	box.add_child(root_picker)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(440, 360)
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for entry in MdlExporter.flatten_skeleton_tree():
		root_picker.add_item(entry.name)
		var check := CheckBox.new()
		check.text = entry.name + (" (weapon attachment)" if entry.name in ["rhand", "lhand"] else " (shield attachment)" if entry.name == "lforearm" else "")
		list.add_child(check)
		if entry.name == "rootdummy":
			check.text += " (whole-body movement)"
			check.tooltip_text = "Exporting this node's position/rotation moves the whole character, including the legs. It is not required just to include a structural parent."
		checks[entry.name] = check
	var selected := Button.new()
	selected.text = "Use viewport selection"
	box.add_child(selected)
	selected.pressed.connect(_use_selection)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.x = 440
	status.text = "Only checked nodes receive position/rotation tracks. Parent nodes are included without tracks. This saves a separate animation block, not an MDL bank."
	box.add_child(status)
	dialog.confirmed.connect(_prepare)
	save_dialog = FileDialog.new()
	save_dialog.access = FileDialog.ACCESS_FILESYSTEM
	save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	save_dialog.filters = PackedStringArray(["*.txt ; NWN animation parts"])
	app.add_child(save_dialog)
	save_dialog.file_selected.connect(_save)

func open() -> void:
	_use_selection()
	dialog.popup_centered(Vector2i(480,570))

func _use_selection() -> void:
	for check in checks.values(): check.button_pressed = false
	for id in app.rig_controller.selected_components:
		for node in app.rig_controller.get_component_chain(id):
			if checks.has(node): checks[node].button_pressed = true
	# Start at the narrowest shared ancestor of the actual selection.
	# Torso + right arm + weapon should not default to a whole-body overlay.
	var parents := {}
	for entry in MdlExporter.flatten_skeleton_tree(): parents[entry.name] = entry.parent
	var common := ""
	for node in checks:
		if not checks[node].button_pressed: continue
		if common.is_empty():
			common = node
			continue
		var ancestors: Array[String] = []
		var cursor: String = node
		while not cursor.is_empty():
			ancestors.append(cursor)
			cursor = parents.get(cursor,"")
		while not common.is_empty() and common not in ancestors: common = parents.get(common,"")
	if not common.is_empty():
		for index in root_picker.item_count:
			if root_picker.get_item_text(index) == common:
				root_picker.select(index)
				break


func _prepare() -> void:
	app._save_current_foot_pin_flags()
	var names: Array[String] = []
	for name in checks:
		if checks[name].button_pressed: names.append(name)
	var animroot := root_picker.get_item_text(root_picker.selected)
	var result := build_parts(app.get_node("Rig"), "pending_export", app._anim_length, app._keyframes, animroot, names)
	if result.has("error"):
		status.text = result.error
		dialog.popup_centered(Vector2i(480,570))
		return
	pending_text = result.text
	save_dialog.current_file = (app.side_panel.get_anim_name().validate_filename() if not app.side_panel.get_anim_name().is_empty() else "animation") + ".txt"
	save_dialog.popup_centered_ratio(.7)

func _save(path: String) -> void:
	if path.get_extension().is_empty(): path += ".txt"
	var animation_name := path.get_file().get_basename()
	if animation_name.is_empty() or " " in animation_name or "\n" in animation_name or "\r" in animation_name or "\t" in animation_name:
		app.side_panel.set_status("Use a filename without spaces or line breaks.")
		return
	# The dialog chooses the final name after _prepare captured the selected
	# tracks. Rename only the two declarations; preserve that exact snapshot.
	var lines := pending_text.split("\n")
	for index in range(lines.size()):
		if lines[index].begins_with("newanim ") or lines[index].begins_with("doneanim "):
			var declaration := lines[index].split(" ",false)
			declaration[1] = animation_name
			lines[index] = " ".join(declaration)
	var content := "\n".join(lines)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		app.side_panel.set_status("Cannot save animation parts: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(content)
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK: app.side_panel.set_anim_name(animation_name)
	app.side_panel.set_status("Saved animation parts: " + path if error == OK else "Save failed: " + error_string(error))

static func build_parts(rig: Node3D, animation_name: String, duration: float, keys: Array, animroot: String, selected: Array[String]) -> Dictionary:
	if selected.is_empty(): return {"error": "Select at least one node."}
	if animation_name.is_empty() or " " in animation_name or "\n" in animation_name or "\r" in animation_name or "\t" in animation_name:
		return {"error": "Use an animation name without spaces or line breaks."}
	var hierarchy := MdlExporter.flatten_skeleton_tree()
	var parents := {}
	for entry in hierarchy: parents[entry.name] = entry.parent
	if not parents.has(animroot): return {"error": "Unknown animroot."}
	var included := {}
	for name in selected:
		if not parents.has(name): return {"error": "Unknown node: " + name}
		var cursor: String = name
		var inside := false
		while cursor != "":
			included[cursor] = true
			if cursor == animroot: inside = true
			cursor = parents[cursor]
		if not inside: return {"error": name + " is outside animroot " + animroot + ". Choose a common ancestor."}
	var pose := MdlExporter.capture_pose(rig)
	var frames: Array = keys if not keys.is_empty() else [{"time": 0.0, "transforms": pose}]
	var lines := PackedStringArray()
	lines.append("newanim %s %s" % [animation_name, MdlExporter.PARENT_ANIM])
	lines.append("  length " + MdlExporter._fmt(duration))
	lines.append("  transtime 0.25")
	lines.append("  animroot " + animroot)
	lines.append("  node dummy " + MdlExporter.PARENT_ANIM)
	lines.append("    parent NULL")
	lines.append("  endnode")
	for entry in hierarchy:
		var name: String = entry.name
		if not included.has(name): continue
		var node: Node3D = MdlExporter._find_descendant(rig, name)
		if node == null: return {"error": "Missing rig node: " + name}
		lines.append("  node %s %s" % ["trimesh" if node is MeshInstance3D else "dummy", name])
		lines.append("    parent " + (entry.parent if entry.parent != "" else MdlExporter.PARENT_ANIM))
		if name in selected:
			lines.append("    positionkey")
			for frame in frames:
				var transform: Transform3D = frame.transforms.get(name, pose[name])
				var v := MdlExporter._to_nwn_space(transform.origin)
				lines.append("      %.6f %.6f %.6f %.6f" % [frame.time,v.x,v.y,v.z])
			lines.append("    endlist")
			lines.append("    orientationkey")
			for frame in frames:
				var transform: Transform3D = frame.transforms.get(name, pose[name])
				var aa := MdlExporter._basis_to_axis_angle(transform.basis)
				var axis := MdlExporter._to_nwn_space(Vector3(aa.x,aa.y,aa.z))
				lines.append("      %.6f %.6f %.6f %.6f %.6f" % [frame.time,axis.x,axis.y,axis.z,aa.w])
			lines.append("    endlist")
		lines.append("  endnode")
	lines.append("doneanim %s %s" % [animation_name, MdlExporter.PARENT_ANIM])
	return {"text": "\n".join(lines)+"\n"}
