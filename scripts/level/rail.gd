extends Node3D
class_name Rail

const TUBE_SIDES := 8
const TUBE_RADIUS := 0.07
const TUBE_STEP := 0.4

@onready var path: Path3D = $Path3D

# Godot's Curve3D bezier bake produces an incorrect (roughly halved) baked
# length for perfectly straight 2-point curves with colinear handles (a
# reproducible engine quirk, not a config error here). Straight rails are
# mathematically trivial anyway, so a 2-point curve is treated as an exact
# line segment via plain vector math instead of relying on the bezier bake.
var _is_linear: bool = false
var _p0: Vector3
var _p1: Vector3

func _ready() -> void:
	add_to_group("grindable")
	_is_linear = path.curve.point_count == 2
	if _is_linear:
		_p0 = path.curve.get_point_position(0)
		_p1 = path.curve.get_point_position(1)
	_build_visual()

func get_curve_length() -> float:
	if _is_linear:
		return _p0.distance_to(_p1)
	return path.curve.get_baked_length()

func get_closest_offset(world_pos: Vector3) -> float:
	var local_pos: Vector3 = path.to_local(world_pos)
	if _is_linear:
		var dir: Vector3 = _p1 - _p0
		var len_sq: float = dir.length_squared()
		if len_sq < 0.0001:
			return 0.0
		var t: float = clamp((local_pos - _p0).dot(dir) / len_sq, 0.0, 1.0)
		return t * sqrt(len_sq)
	return path.curve.get_closest_offset(local_pos)

func get_transform_at(offset: float) -> Transform3D:
	var local_xform: Transform3D = _sample_local(offset)
	return path.global_transform * local_xform

func _sample_local(offset: float) -> Transform3D:
	if _is_linear:
		var dir: Vector3 = _p1 - _p0
		var len: float = dir.length()
		if len < 0.0001:
			return Transform3D(Basis.IDENTITY, _p0)
		var t: float = clamp(offset / len, 0.0, 1.0)
		var pos: Vector3 = _p0.lerp(_p1, t)
		return Transform3D(Basis.looking_at(dir / len, Vector3.UP), pos)
	return path.curve.sample_baked_with_rotation(offset, false, true)

func _build_visual() -> void:
	var length: float = get_curve_length()
	if length <= 0.0:
		return

	var sample_count: int = max(int(length / TUBE_STEP), 1)
	var rings: Array = []
	for i in range(sample_count + 1):
		var offset: float = min(i * TUBE_STEP, length)
		var xform: Transform3D = _sample_local(offset)
		var ring: Array = []
		for s in range(TUBE_SIDES):
			var angle: float = TAU * float(s) / float(TUBE_SIDES)
			var local_point := Vector3(cos(angle) * TUBE_RADIUS, sin(angle) * TUBE_RADIUS, 0.0)
			ring.append(xform * local_point)
		rings.append(ring)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(rings.size() - 1):
		var ring_a: Array = rings[i]
		var ring_b: Array = rings[i + 1]
		for s in range(TUBE_SIDES):
			var s_next: int = (s + 1) % TUBE_SIDES
			var a0: Vector3 = ring_a[s]
			var a1: Vector3 = ring_a[s_next]
			var b0: Vector3 = ring_b[s]
			var b1: Vector3 = ring_b[s_next]
			# Clockwise winding viewed from outside the tube: Godot front-faces
			# are clockwise, and generate_normals() derives normals from this
			# winding, so getting it backwards renders the tube inside-out (the
			# dark outline shell shows instead of the rail color).
			st.add_vertex(a0)
			st.add_vertex(a1)
			st.add_vertex(b0)
			st.add_vertex(a1)
			st.add_vertex(b1)
			st.add_vertex(b0)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Visual"
	mesh_instance.mesh = mesh
	mesh_instance.material_override = ToonMaterial.make(Color(0.85, 0.82, 0.75), 0.006)
	add_child(mesh_instance)
