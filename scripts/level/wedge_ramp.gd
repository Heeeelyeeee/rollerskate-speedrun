extends Node3D
class_name WedgeRamp

## A ramp shaped like a right-triangle wedge: flat on the ground, rising to
## `height` at local Z=0 (flush against a wall) and tapering to zero height
## at local Z=+run (out in the open). Unlike a rotated box, the underside
## stays flush with the ground the whole way, so a CharacterBody3D can ride
## smoothly onto the slope instead of catching on a floating edge.

@export var width: float = 4.0
@export var height: float = 4.0
@export var run: float = 11.0
@export var color: Color = Color(0.95, 0.55, 0.14)

func _ready() -> void:
	_build()

func _add_tri(st: SurfaceTool, p1: Vector3, p2: Vector3, p3: Vector3) -> void:
	# p1->p2->p3 counter-clockwise around the outward normal, but Godot treats
	# CLOCKWISE winding as front-facing, so vertices are submitted reversed --
	# submitting them in given order renders the whole solid inside-out
	# (invisible from outside, i.e. "transparent").
	var normal := (p2 - p1).cross(p3 - p1).normalized()
	st.set_normal(normal)
	st.add_vertex(p1)
	st.set_normal(normal)
	st.add_vertex(p3)
	st.set_normal(normal)
	st.add_vertex(p2)

func _build() -> void:
	var w2 := width * 0.5
	var a := Vector3(-w2, 0.0, 0.0)
	var b := Vector3(w2, 0.0, 0.0)
	var c := Vector3(-w2, height, 0.0)
	var d := Vector3(w2, height, 0.0)
	var e := Vector3(-w2, 0.0, run)
	var f := Vector3(w2, 0.0, run)

	# The slope face is its own mesh with no outline: the inverted-hull
	# outline technique breaks down at grazing view angles, which happen
	# constantly on a ramp (the camera looks straight along the slope while
	# climbing it). Its silhouette is carried instead by a boosted fresnel
	# rim, which is strongest at exactly the grazing angles where the
	# outline would have failed.
	var slope_st := SurfaceTool.new()
	slope_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_tri(slope_st, c, e, f)
	_add_tri(slope_st, c, f, d)
	var slope_mesh: ArrayMesh = slope_st.commit()

	var slope_material := ToonMaterial.make(color, 0.01, false)
	slope_material.set_shader_parameter("rim_amount", 0.45)
	var slope_instance := MeshInstance3D.new()
	slope_instance.mesh = slope_mesh
	slope_instance.material_override = slope_material
	add_child(slope_instance)

	# Side caps, bottom, and back aren't viewed edge-on the way the slope is,
	# so they keep a normal silhouette outline like every other level prop.
	var hull_st := SurfaceTool.new()
	hull_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# left side cap
	_add_tri(hull_st, a, e, c)
	# right side cap
	_add_tri(hull_st, b, d, f)
	# bottom (flush with ground, closes the solid so the outline shader works)
	_add_tri(hull_st, a, b, f)
	_add_tri(hull_st, a, f, e)
	# back (flush with the wall)
	_add_tri(hull_st, a, d, b)
	_add_tri(hull_st, a, c, d)
	var hull_mesh: ArrayMesh = hull_st.commit()

	var hull_instance := MeshInstance3D.new()
	hull_instance.mesh = hull_mesh
	var hull_material := ToonMaterial.make(color, 0.01, true)
	# Flat-shaded triangles need corner_fill to keep the inverted hull closed.
	hull_material.next_pass.set_shader_parameter("corner_fill", 0.6)
	hull_instance.material_override = hull_material
	add_child(hull_instance)

	var shape := ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array([a, b, c, d, e, f])

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
