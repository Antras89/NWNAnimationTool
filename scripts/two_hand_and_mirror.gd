extends Node

var app: Node
var grip_panel: PanelContainer
var lock_button: CheckBox
var weapon_choice: OptionButton
var hint: Label
var mirror_dialog: AcceptDialog
var mirror_scope: OptionButton
var start_time: SpinBox
var end_time: SpinBox
var picking := -1
var locked := false
var points: Array = [null, null]
var hand_bases: Array[Basis] = []
var contacts: Array[Vector3] = []
var markers: Array[MeshInstance3D] = []
var configured_weapon: Node3D

func _ready() -> void:
	name = "TwoHandAndMirror"
	app = get_parent()
	process_priority = 150
	var bar = app.side_panel.get_node("RightPoseTools/PoseToolsToolbar")
	_button(bar,"2H grip...",func(): grip_panel.visible = not grip_panel.visible)
	_button(bar,"Mirror keys...",open_mirror)
	_button(bar,"Feet to floor",snap_feet)
	_build_grip()
	_build_mirror()
	for color in [Color(1,0.35,0.12),Color(0.2,0.9,0.35)]:
		var marker := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.012
		sphere.height = 0.024
		marker.mesh = sphere
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		marker.material_override = mat
		marker.visible = false
		app.add_child(marker)
		markers.append(marker)

func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	parent.add_child(button)
	button.pressed.connect(action)
	return button

func _build_grip() -> void:
	grip_panel = PanelContainer.new()
	grip_panel.name = "TwoHandGripPanel"
	app.side_panel.add_child(grip_panel)
	grip_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grip_panel.position = Vector2(app.side_panel.size.x-340,150)
	grip_panel.custom_minimum_size.x = 330
	var box := VBoxContainer.new()
	grip_panel.add_child(box)
	_button(box,"Two-hand grip — close",func(): grip_panel.hide(); picking=-1)
	weapon_choice = OptionButton.new()
	weapon_choice.add_item("R.Wpn — weapon in right slot")
	weapon_choice.add_item("L.Wpn — weapon in left slot")
	box.add_child(weapon_choice)
	weapon_choice.item_selected.connect(func(_i): stop_lock(); points=[null,null]; configured_weapon=null)
	_button(box,"1. Pick RIGHT palm point",func(): _begin_pick(0))
	_button(box,"2. Pick LEFT palm point",func(): _begin_pick(1))
	lock_button = CheckBox.new()
	lock_button.text = "Lock both hands to these points"
	box.add_child(lock_button)
	lock_button.toggled.connect(_set_lock)
	hint = Label.new()
	hint.custom_minimum_size.x = 320
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = "Pick two points on the visible handle. Wrist angles are preserved. Editing only; press Set to save a key."
	box.add_child(hint)
	grip_panel.hide()

func _mount() -> Node3D:
	return app.rig_controller.find_node("rhand" if weapon_choice.selected == 0 else "lhand")

func _weapon() -> Node3D:
	return app.side_panel._weapon_meshes.get("rhand" if weapon_choice.selected == 0 else "lhand") as Node3D

func stop_lock() -> void:
	locked = false
	picking = -1
	if lock_button != null: lock_button.set_pressed_no_signal(false)

func _begin_pick(index: int) -> void:
	stop_lock()
	var weapon := _weapon()
	if not is_instance_valid(weapon):
		hint.text = "Enable the selected weapon preview first."
		return
	if weapon != configured_weapon:
		points = [null,null]
		configured_weapon = weapon
	picking = index
	hint.text = "Click the handle where the %s palm should grip." % ("RIGHT" if index == 0 else "LEFT")

func _unhandled_input(event: InputEvent) -> void:
	if picking < 0 or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed: return
	var weapon := _weapon() as MeshInstance3D
	if not is_instance_valid(weapon) or weapon.mesh == null: return
	var camera: Camera3D = app.get_node("Camera3D")
	var origin := camera.project_ray_origin(event.position)
	var direction := camera.project_ray_normal(event.position)
	var local_origin := weapon.to_local(origin)
	var local_direction := (weapon.global_basis.inverse()*direction).normalized()
	var faces := weapon.mesh.get_faces()
	var nearest: Variant = null
	var distance := INF
	for i in range(0,faces.size(),3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(local_origin,local_direction,faces[i],faces[i+1],faces[i+2])
		if hit != null and local_origin.distance_squared_to(hit) < distance:
			distance = local_origin.distance_squared_to(hit)
			nearest = hit
	if nearest != null:
		points[picking] = _mount().to_local(weapon.to_global(nearest))
		picking = -1
		hint.text = "Point saved. Pick the other palm point, then enable Lock both hands."
	get_viewport().set_input_as_handled()

func _set_lock(enabled: bool) -> void:
	if not enabled:
		stop_lock()
		return
	if points[0] == null or points[1] == null or not is_instance_valid(_weapon()) or _weapon() != configured_weapon:
		stop_lock()
		hint.text = "Pick both palm points on the current weapon first."
		return
	app._push_undo_snapshot()
	app._on_play_toggled(false)
	app.side_panel.set_playing(false)
	app.qol.release_constraints()
	picking = -1
	var mount := _mount()
	hand_bases.clear()
	contacts.clear()
	for side in ["r","l"]:
		var hand: Node3D = app.rig_controller.find_node(side+"hand_g")
		var hook: Node3D = app.rig_controller.find_node(side+"hand")
		hand_bases.append(mount.global_basis.inverse()*hand.global_basis)
		var rest: Transform3D = app._rest_transforms.get(hook,hook.transform)
		contacts.append(rest.origin)
	locked = true
	lock_button.set_pressed_no_signal(true)
	apply_grip()

func apply_grip() -> void:
	if not locked or app._playing: return
	var mount := _mount()
	var frame := mount.global_transform
	var max_error := 0.0
	for i in 2:
		var id: String = "right_arm" if i == 0 else "left_arm"
		var chain: Array = app.rig_controller.get_chain_nodes(id)
		var basis: Basis = frame.basis*hand_bases[i]
		var target: Vector3 = frame*points[i]-basis*contacts[i]
		IKSolver.solve_two_bone(chain[0],chain[1],chain[2],target,app._limb_targets[id].pole)
		chain[2].global_basis = basis
		max_error = maxf(max_error,chain[2].global_position.distance_to(target))
		app._limb_targets[id].target = chain[2].global_position
		app._limb_targets[id].pole = chain[1].global_position
		app._limb_targets[id].end_basis = basis
	# Solving the hand must not drag its child weapon away from the chosen points.
	mount.global_transform = frame
	hint.text = "Grip point out of reach — move the weapon closer." if max_error > 0.005 else "Both palms locked. Move/rotate the weapon to pose; press Set to save."

func _process(_delta: float) -> void:
	if configured_weapon != null and (not is_instance_valid(configured_weapon) or configured_weapon != _weapon()):
		stop_lock()
		configured_weapon = null
		points = [null,null]
	apply_grip()
	for i in markers.size():
		markers[i].visible = grip_panel.visible and points[i] != null and is_instance_valid(configured_weapon)
		if markers[i].visible: markers[i].global_position = _mount().to_global(points[i])

func _build_mirror() -> void:
	mirror_dialog = AcceptDialog.new()
	mirror_dialog.title = "Mirror animation keyframes"
	mirror_dialog.get_ok_button().text = "Mirror"
	app.add_child(mirror_dialog)
	var box := VBoxContainer.new()
	mirror_dialog.add_child(box)
	mirror_scope = OptionButton.new()
	for item in ["Selected timeline keys", "Time range (inclusive)", "Entire animation"]: mirror_scope.add_item(item)
	box.add_child(mirror_scope)
	start_time = SpinBox.new()
	end_time = SpinBox.new()
	for spin in [start_time,end_time]:
		spin.step = 0.001
		spin.max_value = 3600
		box.add_child(spin)
	start_time.prefix = "From (s) "
	end_time.prefix = "To (s) "
	mirror_scope.item_selected.connect(func(index): start_time.editable=index==1; end_time.editable=index==1)
	mirror_scope.item_selected.emit(0)
	var label := Label.new()
	label.text = "Mirror body + weapon placement. Timing stays unchanged. Ctrl+Z undoes the whole operation."
	label.custom_minimum_size.x = 380
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)
	mirror_dialog.confirmed.connect(func(): mirror_keys(mirror_scope.selected,start_time.value,end_time.value))

func open_mirror() -> void:
	end_time.value = app._anim_length
	mirror_dialog.popup_centered(Vector2i(430,200))

func mirror_keys(scope: int, first: float = 0, last: float = 0) -> bool:
	if scope == 1 and first > last:
		app.side_panel.set_status("Mirror: start time must not exceed end time.")
		return false
	var indices: Array[int] = []
	for i in app._keyframes.size():
		var time: float = app._keyframes[i].time
		var included := scope == 2 or (scope == 1 and time >= first-0.000001 and time <= last+0.000001)
		if scope == 0:
			for selected in app.side_panel.timeline.selected_times:
				if is_equal_approx(time,float(selected)): included = true
		if included: indices.append(i)
	if indices.is_empty():
		app.side_panel.set_status("Mirror: no keyframes selected in this scope.")
		return false
	app._push_undo_snapshot()
	app._on_play_toggled(false)
	app.side_panel.set_playing(false)
	app.qol.release_constraints()
	for i in indices:
		var key: Dictionary = app._keyframes[i]
		key.transforms = PoseMirror.mirror_pose(key.transforms,app._rest_transforms,app.rig_controller,app.get_node("Rig"),app.side_panel.has_dual_wield_weapons())
		key["preview_flips"] = {}
		if key.has("foot_pins"):
			var flags: Dictionary = key.foot_pins
			key.foot_pins = {"left_leg":flags.get("right_leg",false),"right_leg":flags.get("left_leg",false)}
	app._refresh_timeline_markers()
	app._apply_pose_at_time(app.side_panel.timeline.current_time)
	app.side_panel.set_status("Mirrored %d keyframes, including weapon placement. Ctrl+Z to undo." % indices.size())
	return true

# Ground the visible soles, not the ankle pivots. Preserve foot angles and X/Z.
func sole_height(foot: Node3D) -> float:
	if foot is MeshInstance3D and foot.mesh != null:
		var lowest := INF
		for vertex in foot.mesh.get_faces():
			lowest = minf(lowest, foot.to_global(vertex).y)
		if lowest != INF: return lowest
	return foot.global_position.y

func snap_feet() -> void:
	app._push_undo_snapshot()
	app._on_play_toggled(false)
	app.side_panel.set_playing(false)
	app.qol.release_constraints()
	var right: Node3D = app.rig_controller.find_node("rfoot_g")
	var left: Node3D = app.rig_controller.find_node("lfoot_g")
	var root_node: Node3D = app.rig_controller.find_node("rootdummy")
	# Bring the lower sole onto the floor first; no bone scaling or stretching.
	root_node.global_position.y -= minf(sole_height(right),sole_height(left))
	var error := 0.0
	for id in ["right_leg","left_leg"]:
		var chain: Array = app.rig_controller.get_chain_nodes(id)
		var foot: Node3D = chain[2]
		var target := foot.global_position
		target.y -= sole_height(foot)
		if foot.global_position.distance_to(target) > 0.00001:
			IKSolver.solve_two_bone(chain[0],chain[1],foot,target,chain[1].global_position)
		error = maxf(error,absf(sole_height(foot)))
	app._resync_limb_targets_from_current_pose()
	app.side_panel.set_status("Feet grounded. Press Set to save this key; Ctrl+Z undoes." if error < 0.005 else "Grounding limited by leg reach. Adjust the pelvis/feet, then retry; Ctrl+Z undoes.")
