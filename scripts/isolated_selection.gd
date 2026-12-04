extends Node
var app: Node
var button: Button

func _ready() -> void:
	name = "IsolatedSelection"
	app = get_parent()
	button = Button.new()
	button.text = "Only selected"
	button.toggle_mode = true
	button.tooltip_text = "Move/rotate selected parts only. Other parts and weapons stay in place."
	app.side_panel.get_node("RightPoseTools/PoseToolsToolbar").add_child(button)
	button.toggled.connect(set_enabled)

func set_enabled(enabled: bool) -> void:
	app.only_selected = enabled
	button.set_pressed_no_signal(enabled)
	if enabled:
		app.qol.release_constraints()
		app._on_play_toggled(false)
		app.side_panel.set_playing(false)
	if not app.rig_controller.selected_component.is_empty():
		app._on_component_selected(app.rig_controller.selected_component)

func _collect(node: Node, result: Array[Node3D], names: Dictionary) -> void:
	if node is Node3D and names.has(str(node.name)): result.append(node)
	for child in node.get_children(): _collect(child,result,names)

func _snapshot() -> Dictionary:
	var nodes: Array[Node3D] = []
	_collect(app.get_node("Rig"),nodes,MdlExporter.capture_pose(app.get_node("Rig")))
	var state := {}
	for node in nodes: state[node] = node.global_transform
	return state

func _selected() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for id in app.rig_controller.selected_components:
		for name in app.rig_controller.get_component_chain(id):
			var node: Node3D = app.rig_controller.find_node(name)
			if node != null and node not in result: result.append(node)
	return result

func _restore(state: Dictionary) -> void:
	# Parents first: compensate child transforms after each parent is edited.
	for node in state: node.global_transform = state[node]
	app._resync_limb_targets_from_current_pose()
	if app._attachment_translate_handle != null:
		app._attachment_translate_handle.global_position = app._translation_anchor()

func translate(offset: Vector3) -> void:
	app.qol.release_constraints()
	var state := _snapshot()
	for node in _selected():
		var moved: Transform3D = state[node]
		moved.origin += offset
		state[node] = moved
	_restore(state)

func rotate(value: Basis) -> void:
	if app.gizmo.target == null: return
	app.qol.release_constraints()
	var state := _snapshot()
	var selected := _selected()
	var delta: Basis = app.gizmo.target.basis.inverse()*value
	var roots: Array[Node3D] = []
	for node in selected:
		var covered := false
		for other in selected:
			if other != node and other.is_ancestor_of(node): covered = true
		if not covered: roots.append(node)
	for root_node in roots:
		var before: Transform3D = state[root_node]
		var after := Transform3D(before.basis*delta,before.origin)
		if root_node == app.gizmo.target:
			var pivot: Vector3 = before*app.gizmo.pivot_offset
			after.origin += pivot-after*app.gizmo.pivot_offset
		var change := after*before.affine_inverse()
		for node in selected:
			if root_node == node or root_node.is_ancestor_of(node): state[node] = change*state[node]
	_restore(state)
