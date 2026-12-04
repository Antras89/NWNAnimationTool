## Mirror all body joints and equipment placement left/right in the rig Front view.
## Keep weapon meshes unchanged; attachment rotations remain exportable to NWN.
class_name PoseMirror
extends RefCounted

const ATTACHMENT_NODES := ["rhand", "lhand", "lforearm"]
const REFLECT_X := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))

## Apply to the MeshInstance3D preview's LOCAL transform after mirroring a
## pose. For any original mesh point q, the final rendered location is
## exactly the mirror of the original: M'*(F*P)*q = S*M*P*q.
static func mirror_preview_transform(local_preview: Transform3D) -> Transform3D:
	return Transform3D(REFLECT_X, Vector3.ZERO) * local_preview

static func mirror_pose(pose: Dictionary, rest: Dictionary, controller: Node3D, rig: Node3D, dual_wield: bool = false) -> Dictionary:
	var mirrored: Dictionary = {}
	var root: Node3D = controller.find_node("rootdummy")
	if root == null or not pose.has("rootdummy"):
		return pose.duplicate()
	var original_root: Transform3D = pose["rootdummy"]
	var root_rest: Transform3D = rest.get(root,Transform3D.IDENTITY)
	var root_bone_map: Basis = root_rest.basis.inverse() * REFLECT_X * root_rest.basis
	mirrored["rootdummy"] = Transform3D(REFLECT_X * original_root.basis * root_bone_map,original_root.origin)
	var actor_reflection: Basis = REFLECT_X

	# Keep NWN's native left/right rest frames, including any asymmetric
	# rotation in the original a_ba/a_fa skeleton.  Reflect source poses
	# rather than copying source local angles verbatim.
	for target_name_variant in pose.keys():
		var target_name: String = str(target_name_variant)
		if target_name == "rootdummy" or target_name in ATTACHMENT_NODES:
			continue
		var source_name: String = _source_name(target_name, pose)
		if source_name.is_empty():
			mirrored[target_name] = pose[target_name]
			continue
		var source: Node3D = controller.find_node(source_name)
		var target: Node3D = controller.find_node(target_name)
		if source == null or target == null:
			mirrored[target_name] = pose[target_name]
			continue
		var source_transform: Transform3D = pose[source_name]
		var source_parent: Node3D = source.get_parent() as Node3D
		var target_parent: Node3D = target.get_parent() as Node3D
		var parent_map: Basis = _rest_basis(target_parent, rest, rig).inverse() * REFLECT_X * _rest_basis(source_parent, rest, rig)
		var bone_map: Basis = _rest_basis(source, rest, rig).inverse() * REFLECT_X * _rest_basis(target, rest, rig)
		mirrored[target_name] = Transform3D(
			parent_map * source_transform.basis * bone_map,
			parent_map * source_transform.origin
		)

	# Reflect the *actual existing mount transform* in actor space, not an
	# inferred weapon centreline and not the right-wrist-relative offset.
	# The second reflection on the mount's LOCAL right cancels negative
	# handedness: det(F * old_basis * F) stays positive and can be exported.
	# Keep the original weapon geometry: mirror its placement and longitudinal
	# direction using a proper rotation, without negative scale on the mesh.
	var pivot: Vector3 = _snapshot_global(root, pose, rig).origin
	for attachment_name in ATTACHMENT_NODES:
		if not pose.has(attachment_name):
			continue
		var attachment: Node3D = controller.find_node(attachment_name)
		if attachment == null:
			continue
		var parent: Node3D = attachment.get_parent() as Node3D
		if parent == null:
			continue
		# Both equipped hands exchange poses, so their mounts must exchange
		# sources as well. A lone weapon retains its mirrored placement.
		var source_attachment: Node3D = attachment
		if dual_wield and attachment_name in ["rhand", "lhand"]:
			var opposite := "lhand" if attachment_name == "rhand" else "rhand"
			if pose.has(opposite):
				source_attachment = controller.find_node(opposite)
		if source_attachment == null:
			continue
		var mount_before: Transform3D = _snapshot_global(source_attachment, pose, rig)
		var parent_after: Transform3D = _snapshot_global(parent, mirrored, rig)
		var desired_global := Transform3D(
			actor_reflection * mount_before.basis * REFLECT_X,
			pivot + actor_reflection * (mount_before.origin - pivot)
		)
		mirrored[attachment_name] = parent_after.affine_inverse() * desired_global
	return mirrored

static func _source_name(target: String, pose: Dictionary) -> String:
	if target.begins_with("l"):
		var right: String = "r" + target.substr(1)
		return right if pose.has(right) else ""
	if target.begins_with("r"):
		var left: String = "l" + target.substr(1)
		return left if pose.has(left) else ""
	return target

## Rebase selected mirrored rotations onto the parents that actually remain
## in the scene. Full-pose local rotations assume mirrored ancestors, which
## is wrong when, for example, the pelvis is not selected with the legs.
static func selected_updates(pose: Dictionary, mirrored: Dictionary, targets: Array[String], controller: Node3D, rig: Node3D) -> Dictionary:
	var nodes: Array[Node3D] = []
	for name in targets:
		var node: Node3D = controller.find_node(name)
		if node != null and mirrored.has(name) and node not in nodes: nodes.append(node)
	nodes.sort_custom(func(a: Node3D, b: Node3D): return a.get_path().get_name_count() < b.get_path().get_name_count())
	var combined := pose.duplicate()
	var updates := {}
	for node in nodes:
		var name := String(node.name)
		var desired := _snapshot_global(node, mirrored, rig)
		var parent_after := _snapshot_global(node.get_parent() as Node3D, combined, rig)
		# Keep native joint offsets, so an unmirrored parent cannot detach a limb.
		var local: Transform3D = mirrored[name]
		local.basis = parent_after.basis.inverse() * desired.basis
		if name in ATTACHMENT_NODES:
			local.origin = parent_after.affine_inverse() * desired.origin
		updates[name] = local
		combined[name] = local
	return updates

static func _snapshot_global(node: Node3D, pose: Dictionary, rig: Node3D) -> Transform3D:
	if node == null or node == rig:
		return Transform3D.IDENTITY
	var parent: Node3D = node.get_parent() as Node3D
	var local: Transform3D = pose.get(String(node.name), node.transform)
	return _snapshot_global(parent, pose, rig) * local

static func _rest_basis(node: Node3D, rest: Dictionary, rig: Node3D) -> Basis:
	if node == null or node == rig:
		return Basis.IDENTITY
	var rest_local: Transform3D = rest.get(node, node.transform)
	return _rest_basis(node.get_parent() as Node3D, rest, rig) * rest_local.basis
