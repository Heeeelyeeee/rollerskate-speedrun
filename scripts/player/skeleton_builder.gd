extends Skeleton3D
class_name SkaterSkeletonBuilder

var _bone_defs: Array = []

func _ready() -> void:
	_define_bones()
	_build_skeleton()
	_build_visuals()

func _define_bones() -> void:
	# Lanky proportions: long arms and legs, a short torso, and a small head --
	# the classic tall-street-skater silhouette instead
	# of an average-human build. Foot bones stay the same height above the
	# ground as before (hip height minus total leg length == 0.17) so ground
	# contact and the rollerblade meshes don't need to change.
	_bone_defs = [
		{"name": "Hips", "parent": "", "offset": Vector3(0, 1.00, 0)},
		{"name": "Spine", "parent": "Hips", "offset": Vector3(0, 0.22, 0)},
		{"name": "Chest", "parent": "Spine", "offset": Vector3(0, 0.16, 0)},
		{"name": "Head", "parent": "Chest", "offset": Vector3(0, 0.20, 0)},
		{"name": "UpperArmL", "parent": "Chest", "offset": Vector3(0.15, 0.06, 0)},
		{"name": "ForearmL", "parent": "UpperArmL", "offset": Vector3(0, -0.30, 0)},
		{"name": "HandL", "parent": "ForearmL", "offset": Vector3(0, -0.28, 0)},
		{"name": "UpperArmR", "parent": "Chest", "offset": Vector3(-0.15, 0.06, 0)},
		{"name": "ForearmR", "parent": "UpperArmR", "offset": Vector3(0, -0.30, 0)},
		{"name": "HandR", "parent": "ForearmR", "offset": Vector3(0, -0.28, 0)},
		{"name": "ThighL", "parent": "Hips", "offset": Vector3(0.10, -0.05, 0)},
		{"name": "ShinL", "parent": "ThighL", "offset": Vector3(0, -0.44, 0)},
		{"name": "FootL", "parent": "ShinL", "offset": Vector3(0, -0.34, 0.07)},
		{"name": "ThighR", "parent": "Hips", "offset": Vector3(-0.10, -0.05, 0)},
		{"name": "ShinR", "parent": "ThighR", "offset": Vector3(0, -0.44, 0)},
		{"name": "FootR", "parent": "ShinR", "offset": Vector3(0, -0.34, 0.07)},
	]

func _build_skeleton() -> void:
	clear_bones()
	for bone in _bone_defs:
		var idx: int = add_bone(bone["name"])
		var rest := Transform3D(Basis.IDENTITY, bone["offset"])
		set_bone_rest(idx, rest)
		set_bone_pose_position(idx, rest.origin)
		set_bone_pose_rotation(idx, Quaternion.IDENTITY)
	for bone in _bone_defs:
		if bone["parent"] != "":
			var idx: int = find_bone(bone["name"])
			var parent_idx: int = find_bone(bone["parent"])
			set_bone_parent(idx, parent_idx)

# A stylized street skater built entirely from hard-edged boxes -- no spheres
# or smooth cylinders, which read as a soft "blob" rather than a designed
# character. Flat panels with crisp corners and thick toon outlines is closer
# to JSR's actual poster-flat, papercraft look. Warm skin tone, a hot-magenta
# jacket over near-black baggy pants, a cyan cap/goggles, and yellow gloves/
# cuffs -- colors picked to NOT share a hue with the level (warm orange
# ramps, muted purple road) so the silhouette pops instead of camouflaging.
const SKIN_COLOR := Color(0.87, 0.65, 0.5)
const JACKET_COLOR := Color(0.86, 0.14, 0.5)
const PANTS_COLOR := Color(0.09, 0.08, 0.11)
const CAP_COLOR := Color(0.04, 0.66, 0.62)
const TRIM_COLOR := Color(0.92, 0.89, 0.82)
const GOGGLE_GLOW := Color(0.78, 1.0, 1.0)
const ACCENT_COLOR := Color(0.97, 0.82, 0.14)
const GEAR_COLOR := Color(0.13, 0.12, 0.17)
const WHEEL_GLOW := Color(0.6, 1.0, 0.25)

func _build_visuals() -> void:
	_build_head()
	_build_torso()
	_build_limbs()
	_build_hand("HandL")
	_build_hand("HandR")
	_build_rollerblade("FootL")
	_build_rollerblade("FootR")

func _build_head() -> void:
	var attach := _new_attachment("Head")

	# Block head: taller than wide, hard corners, reads as a designed shape
	# rather than a round "ball on a box."
	_mesh_on(attach, _box(Vector3(0.185, 0.205, 0.185)), Vector3.ZERO, _material(SKIN_COLOR))

	# Goggle strap across the eyes with glowing cyan lenses, sitting low
	# enough to clear the brim -- reads as a character silhouette from any
	# distance, and hides needing real eyes.
	var strap := _mesh_on(attach, _box(Vector3(0.17, 0.05, 0.05)), Vector3(0, -0.01, -0.09), _material(GEAR_COLOR, false))
	strap.rotation = Vector3(0.08, 0, 0)
	for side in [-1.0, 1.0]:
		_mesh_on(attach, _box(Vector3(0.05, 0.036, 0.02)), Vector3(0.05 * side, -0.008, -0.112), _emissive_material(GOGGLE_GLOW, 2.6))

	# Cap: a flat plate sitting on top of the skull (leaving the face and jaw
	# visibly skin-toned) with a big flat brim jutting forward -- a graphic
	# rectangular shape that breaks the head silhouette clearly even small.
	_mesh_on(attach, _box(Vector3(0.20, 0.09, 0.20)), Vector3(0, 0.10, 0.01), _material(CAP_COLOR))
	var brim := _mesh_on(attach, _box(Vector3(0.20, 0.03, 0.14)), Vector3(0, 0.045, -0.165), _material(CAP_COLOR, false))
	brim.rotation = Vector3(-0.14, 0, 0)

	# Small flat headphone pads at the ears -- no arcing band, which read as
	# a messy dark halo behind the head at a distance.
	for side in [-1.0, 1.0]:
		_mesh_on(attach, _box(Vector3(0.03, 0.09, 0.09)), Vector3(0.1 * side, -0.01, 0), _material(GEAR_COLOR))

func _build_torso() -> void:
	# Baggy pants waistband on the hips, narrower than before to match the
	# slimmer jacket and read as a lean frame rather than a stocky one.
	_mesh_on(_new_attachment("Hips"), _box(Vector3(0.16, 0.16, 0.13)), Vector3(0, 0.03, 0), _material(PANTS_COLOR))

	# Visible neck: a short skin-toned block bridging the collar up to the
	# head (which sits at local y=0.20, half-height 0.1025, so its underside
	# is at y=0.0975 -- the neck must stay below that or it buries itself
	# inside the head and turns the whole area into a dark overlapping mess).
	var chest := _new_attachment("Chest")
	_mesh_on(chest, _box(Vector3(0.09, 0.035, 0.09)), Vector3(0, 0.072, 0), _material(SKIN_COLOR))

	# Jacket: two stacked boxes -- wider at the chest/collar, narrower at the
	# waist -- for a simple hard-edged taper instead of a smooth barrel, plus
	# a collar plate and a zipper stripe for a graphic front-and-center accent.
	_mesh_on(chest, _box(Vector3(0.22, 0.21, 0.17)), Vector3(0, -0.075, 0), _material(JACKET_COLOR))
	_mesh_on(chest, _box(Vector3(0.17, 0.21, 0.13)), Vector3(0, -0.285, 0), _material(JACKET_COLOR))

	_mesh_on(chest, _box(Vector3(0.15, 0.035, 0.15)), Vector3(0, 0.05, 0), _material(GEAR_COLOR, false))
	_mesh_on(chest, _box(Vector3(0.02, 0.34, 0.012)), Vector3(0, -0.14, -0.115), _material(ACCENT_COLOR, false))

	# Shoulders where the sleeves socket in.
	for bone in ["UpperArmL", "UpperArmR"]:
		_mesh_on(_new_attachment(bone), _box(Vector3(0.09, 0.09, 0.09)), Vector3.ZERO, _material(JACKET_COLOR))

func _build_limbs() -> void:
	_add_box_segment("UpperArmL", "ForearmL", Vector2(0.09, 0.075), Vector2(0.075, 0.06), JACKET_COLOR)
	_add_box_segment("ForearmL", "HandL", Vector2(0.075, 0.06), Vector2(0.06, 0.05), JACKET_COLOR)
	_add_box_segment("UpperArmR", "ForearmR", Vector2(0.09, 0.075), Vector2(0.075, 0.06), JACKET_COLOR)
	_add_box_segment("ForearmR", "HandR", Vector2(0.075, 0.06), Vector2(0.06, 0.05), JACKET_COLOR)
	_add_box_segment("ThighL", "ShinL", Vector2(0.13, 0.11), Vector2(0.10, 0.085), PANTS_COLOR)
	_add_box_segment("ShinL", "FootL", Vector2(0.10, 0.085), Vector2(0.075, 0.065), PANTS_COLOR)
	_add_box_segment("ThighR", "ShinR", Vector2(0.13, 0.11), Vector2(0.10, 0.085), PANTS_COLOR)
	_add_box_segment("ShinR", "FootR", Vector2(0.10, 0.085), Vector2(0.075, 0.065), PANTS_COLOR)

	# Small joint blocks at elbows and knees, tinted to match the sleeve/pant
	# leg so bends read as clothed joints rather than exposed bone balls.
	for joint in [["ForearmL", 0.078, JACKET_COLOR], ["ForearmR", 0.078, JACKET_COLOR], ["ThighL", 0.115, PANTS_COLOR], ["ThighR", 0.115, PANTS_COLOR], ["ShinL", 0.098, PANTS_COLOR], ["ShinR", 0.098, PANTS_COLOR]]:
		_mesh_on(_new_attachment(joint[0]), _box(Vector3.ONE * joint[1]), Vector3.ZERO, _material(joint[2]))

func _build_hand(bone_name: String) -> void:
	var attach := _new_attachment(bone_name)
	# Fingerless glove block with a strapped cuff at the wrist.
	_mesh_on(attach, _box(Vector3(0.08, 0.09, 0.075)), Vector3(0, -0.015, 0), _material(ACCENT_COLOR))
	_mesh_on(attach, _box(Vector3(0.072, 0.03, 0.068)), Vector3(0, 0.032, 0), _material(GEAR_COLOR))

func _build_rollerblade(bone_name: String) -> void:
	var attach := _new_attachment(bone_name)

	# -Z is forward (matches the face's goggles / look_at convention), so the
	# boot is biased toward -Z to give it a longer toe than heel.
	_mesh_on(attach, _box(Vector3(0.10, 0.09, 0.24)), Vector3(0, 0.03, -0.05), _material(ACCENT_COLOR))

	# Cropped pant cuff sitting right at the top of the boot.
	_mesh_on(attach, _box(Vector3(0.13, 0.05, 0.13)), Vector3(0, 0.075, -0.03), _material(PANTS_COLOR, false))

	# Ankle strap raked forward, and a pale toe cap.
	var strap := _mesh_on(attach, _box(Vector3(0.105, 0.08, 0.11)), Vector3(0, 0.10, -0.01), _material(GEAR_COLOR))
	strap.rotation = Vector3(-0.18, 0, 0)
	_mesh_on(attach, _box(Vector3(0.085, 0.055, 0.05)), Vector3(0, 0.005, -0.16), _material(TRIM_COLOR))

	# Low frame rail holding a row of glowing wheels. Wheels keep a low
	# radial-segment count so they read as faceted blocks, not smooth discs,
	# matching the rest of the boxy shape language.
	_mesh_on(attach, _box(Vector3(0.028, 0.045, 0.27)), Vector3(0, -0.045, -0.04), _material(GEAR_COLOR))
	var wheel_mesh := CylinderMesh.new()
	wheel_mesh.top_radius = 0.042
	wheel_mesh.bottom_radius = 0.042
	wheel_mesh.height = 0.042
	wheel_mesh.radial_segments = 8
	var wheel_material := _emissive_material(WHEEL_GLOW, 1.5)
	for z in [-0.14, -0.08, -0.02, 0.04]:
		var wheel := MeshInstance3D.new()
		wheel.mesh = wheel_mesh
		wheel.transform = Transform3D(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, -0.082, z))
		wheel.material_override = wheel_material
		attach.add_child(wheel)

func _add_box_segment(bone_name: String, child_name: String, near_size: Vector2, far_size: Vector2, color: Color) -> void:
	var attach := _new_attachment(bone_name)
	var reach: Vector3 = _find_offset(child_name)
	var length: float = max(reach.length(), 0.02)
	var half := length * 0.5

	# Two stacked boxes -- proximal (near) half wider, distal (far) half
	# narrower -- give a simple hard-edged taper instead of a smooth cylinder.
	# _look_transform aims local +Y at the child bone, so each box's Y size
	# is its length along the limb and the transform position places it at
	# the correct point along that axis.
	var near_mesh := _box(Vector3(near_size.x, half, near_size.y))
	_mesh_on(attach, near_mesh, Vector3.ZERO, _material(color)).transform = _look_transform(reach * 0.25, reach)

	var far_mesh := _box(Vector3(far_size.x, half, far_size.y))
	_mesh_on(attach, far_mesh, Vector3.ZERO, _material(color)).transform = _look_transform(reach * 0.75, reach)

func _find_offset(bone_name: String) -> Vector3:
	for bone in _bone_defs:
		if bone["name"] == bone_name:
			return bone["offset"]
	return Vector3.DOWN * 0.2

func _new_attachment(bone_name: String) -> BoneAttachment3D:
	var attach := BoneAttachment3D.new()
	attach.name = bone_name + "Attach"
	add_child(attach)
	attach.bone_name = bone_name
	return attach

func _material(color: Color, with_outline: bool = true) -> ShaderMaterial:
	var mat := ToonMaterial.make(color, 0.014, with_outline)
	mat.set_shader_parameter("rim_amount", 0.25)
	return mat

func _emissive_material(color: Color, energy: float) -> ShaderMaterial:
	var mat := ToonMaterial.make(color, 0.0, false)
	mat.set_shader_parameter("emission_color", color)
	mat.set_shader_parameter("emission_energy", energy)
	mat.set_shader_parameter("rim_amount", 0.0)
	return mat

func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box

func _mesh_on(attach: BoneAttachment3D, mesh: Mesh, local_offset: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	mesh_instance.position = local_offset
	mesh_instance.material_override = material
	attach.add_child(mesh_instance)
	return mesh_instance

func _look_transform(pos: Vector3, direction: Vector3) -> Transform3D:
	if direction.length() < 0.001:
		return Transform3D(Basis.IDENTITY, pos)
	var y_axis: Vector3 = direction.normalized()
	var reference: Vector3 = Vector3.RIGHT if absf(y_axis.dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
	var x_axis: Vector3 = reference.cross(y_axis).normalized()
	var z_axis: Vector3 = x_axis.cross(y_axis).normalized()
	return Transform3D(x_axis, y_axis, z_axis, pos)
