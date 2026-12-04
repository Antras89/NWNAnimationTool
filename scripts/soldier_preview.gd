extends Node

# Preview meshes only. No transforms, animation keys or export nodes are changed.
const PARTS := {
	"torso_g": "chest317", "pelvis_g": "pelvis270",
	"lbicep_g": "bicepl278", "rbicep_g": "bicepr278",
	"lforearm_g": "forel282", "rforearm_g": "forer282",
	"lhand_g": "handl267", "rhand_g": "handr267",
	"lthigh_g": "legl269", "rthigh_g": "legr269",
	"lshin_g": "shinl272", "rshin_g": "shinr272",
	"lfoot_g": "footl272", "rfoot_g": "footr272",
	"lshoulder_g": "shol261", "rshoulder_g": "shor261",
	"head_g": "helm_321"
}
var app: Node
var rig: Node3D
var originals := {}
var meshes := {}
var mode := 0
var default_button: Button
var soldier_button: Button

func _ready() -> void:
	app = get_parent()
	call_deferred("_setup")

func _setup() -> void:
	var toolbar: Node = app.side_panel.viewport_toolbar
	var group := ButtonGroup.new()
	default_button = Button.new()
	default_button.text = "Default"
	default_button.tooltip_text = "Original mannequin"
	default_button.toggle_mode = true
	default_button.button_group = group
	default_button.button_pressed = true
	toolbar.add_child(default_button)
	soldier_button = Button.new()
	soldier_button.text = "Soldier"
	soldier_button.tooltip_text = "Republic Havoc armor: chest 317, helmet 321, thighs 269"
	soldier_button.toggle_mode = true
	soldier_button.button_group = group
	toolbar.add_child(soldier_button)
	var index: int = app.side_panel.female_button.get_index() + 1
	toolbar.move_child(default_button, index)
	toolbar.move_child(soldier_button, index + 1)
	default_button.pressed.connect(func(): _switch(0))
	soldier_button.pressed.connect(func(): _switch(1))
	_refresh_rig()

func _process(_delta: float) -> void:
	if default_button == null: return
	if rig != app.get_node("Rig"):
		_refresh_rig()
		if mode != 0: _switch(mode)

func _refresh_rig() -> void:
	rig = app.get_node("Rig")
	originals.clear()
	for name in PARTS.keys() + ["neck_g", "cloak_g", "Cloak_g"]:
		var node := rig.find_child(name, true, false) as MeshInstance3D
		if node != null:
			originals[name] = {"node":node, "mesh":node.mesh, "material":node.material_override}

func _switch(next_mode: int) -> void:
	var robe := app.get_node_or_null("LowerRobe")
	if robe != null and robe.preview_check.button_pressed:
		robe.preview_check.button_pressed = false
	var enabled := next_mode != 0
	var replacements := {}
	if enabled:
		var prefix := "pfh0_" if app._current_model_path.ends_with("a_fa.glb") else "pmh0_"
		var parts := PARTS.duplicate()
		var directory := "soldier"
		for name in parts:
			var resource: String = parts[name] if name == "head_g" else prefix + parts[name]
			var key := directory + "/" + resource
			if not meshes.has(key):
				var source = preload("res://scripts/game_staff_preview.gd").build_file("user://" + key + ".json")
				if source == null or not originals.has(name):
					app.side_panel.set_status("Preview missing part: " + resource)
					_buttons()
					return
				meshes[key] = source.mesh
				source.free()
			replacements[name] = meshes[key]
	app.rig_controller.deselect()
	for name in originals:
		var item: Dictionary = originals[name]
		var node: MeshInstance3D = item.node
		var keep_default: bool = not enabled or name == "neck_g"
		node.mesh = item.mesh if keep_default else replacements.get(name)
		node.material_override = item.material if keep_default else null
		# Resize existing pick boxes without replacing the rig or its selection mapping.
		for child in node.get_children():
			if child is StaticBody3D and str(child.name).begins_with("PickBody_"):
				for shape in child.get_children():
					if shape is CollisionShape3D and shape.shape is BoxShape3D:
						var bounds := node.get_aabb() if node.mesh != null else AABB(Vector3.ZERO, Vector3.ONE * 0.03)
						shape.shape = shape.shape.duplicate()
						shape.shape.size = bounds.size.max(Vector3.ONE * 0.01) * 1.05
						shape.position = bounds.get_center()
	mode = next_mode
	_buttons()
	app.side_panel.set_status(["Default mannequin", "Soldier: Republic Havoc armor"][mode])

func _buttons() -> void:
	default_button.set_pressed_no_signal(mode == 0)
	soldier_button.set_pressed_no_signal(mode == 1)
