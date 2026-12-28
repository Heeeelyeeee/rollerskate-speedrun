extends Area3D
class_name FinishLine

## The end of a speedrun course -- skating through stops the timer, saves a
## new best if this run beat it, and (via SpeedrunManager's run_finished
## signal) pops the results screen. Origin sits at ground level.

@export var width: float = 7.0
@export var height: float = 3.6
@export var color: Color = Color(1.0, 0.85, 0.2)

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, 1.4)
	shape.shape = box
	shape.position = Vector3(0, height * 0.5, 0)
	add_child(shape)

	_build_visual()
	body_entered.connect(_on_body_entered)

func _build_visual() -> void:
	var mat := ToonMaterial.make(color, 0.0, false)
	mat.set_shader_parameter("emission_color", color)
	mat.set_shader_parameter("emission_energy", 2.6)
	mat.set_shader_parameter("rim_amount", 0.0)

	for side in [-1.0, 1.0]:
		var pylon := MeshInstance3D.new()
		var pylon_mesh := BoxMesh.new()
		pylon_mesh.size = Vector3(0.2, height, 0.2)
		pylon.mesh = pylon_mesh
		pylon.position = Vector3(side * width * 0.5, height * 0.5, 0)
		pylon.material_override = mat
		add_child(pylon)

	var bar := MeshInstance3D.new()
	var bar_mesh := BoxMesh.new()
	bar_mesh.size = Vector3(width + 0.2, 0.16, 0.16)
	bar.mesh = bar_mesh
	bar.position = Vector3(0, height, 0)
	bar.material_override = mat
	add_child(bar)

func _on_body_entered(body: Node3D) -> void:
	if not (body is Skater):
		return
	SpeedrunManager.finish_run()
