extends MeshInstance3D
class_name ContactShadow

@export var max_distance: float = 5.0
@export var base_scale: float = 0.5
@export var base_alpha: float = 0.4

func _physics_process(_delta: float) -> void:
	var space_state := get_world_3d().direct_space_state
	var origin: Vector3 = global_position + Vector3.UP * 0.5
	var target: Vector3 = global_position + Vector3.DOWN * max_distance
	var query := PhysicsRayQueryParameters3D.create(origin, target, 13)
	var result := space_state.intersect_ray(query)
	if result.is_empty():
		visible = false
		return

	visible = true
	var hit_pos: Vector3 = result["position"]
	global_position = hit_pos + Vector3.UP * 0.02

	var dist: float = maxf(origin.distance_to(hit_pos) - 0.5, 0.0)
	var t: float = clamp(dist / max_distance, 0.0, 1.0)
	scale = Vector3.ONE * lerp(base_scale, base_scale * 0.4, t)

	var mat: ShaderMaterial = material_override
	if mat:
		mat.set_shader_parameter("opacity", lerp(base_alpha, 0.0, t))
