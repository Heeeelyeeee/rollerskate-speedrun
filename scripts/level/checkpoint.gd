extends Area3D
class_name Checkpoint

## A speedrun checkpoint gate: skate through it to save your respawn point
## here (instead of back at the level start) and tick the HUD's checkpoint
## counter. Built as a glowing arch spanning the full width of the intended
## landing so it reads clearly regardless of which lane you land in. Origin
## sits at ground level; place it right where the skater's feet should be.

@export var width: float = 6.0
@export var height: float = 3.2
@export var color: Color = Color(0.1, 0.9, 1.0)

var _triggered: bool = false
var _gate_material: ShaderMaterial

func _ready() -> void:
	add_to_group("checkpoints")
	collision_layer = 0
	collision_mask = 2
	monitoring = true

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, 1.2)
	shape.shape = box
	shape.position = Vector3(0, height * 0.5, 0)
	add_child(shape)

	_build_visual()
	body_entered.connect(_on_body_entered)

func _build_visual() -> void:
	_gate_material = ToonMaterial.make(color, 0.0, false)
	_gate_material.set_shader_parameter("emission_color", color)
	_gate_material.set_shader_parameter("emission_energy", 2.2)
	_gate_material.set_shader_parameter("rim_amount", 0.0)

	for side in [-1.0, 1.0]:
		var pylon := MeshInstance3D.new()
		var pylon_mesh := BoxMesh.new()
		pylon_mesh.size = Vector3(0.15, height, 0.15)
		pylon.mesh = pylon_mesh
		pylon.position = Vector3(side * width * 0.5, height * 0.5, 0)
		pylon.material_override = _gate_material
		add_child(pylon)

	var bar := MeshInstance3D.new()
	var bar_mesh := BoxMesh.new()
	bar_mesh.size = Vector3(width + 0.15, 0.12, 0.12)
	bar.mesh = bar_mesh
	bar.position = Vector3(0, height, 0)
	bar.material_override = _gate_material
	add_child(bar)

func _on_body_entered(body: Node3D) -> void:
	if _triggered or not (body is Skater):
		return
	_triggered = true
	_gate_material.set_shader_parameter("emission_energy", 0.6)
	SpeedrunManager.reach_checkpoint()
	(body as Skater).update_checkpoint(global_transform)
