extends RefCounted
class_name ToonMaterial

const TOON_SHADER := preload("res://shaders/toon.gdshader")
const OUTLINE_SHADER := preload("res://shaders/outline.gdshader")

static func make(color: Color, outline_width: float = 0.006, with_outline: bool = true) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TOON_SHADER
	mat.set_shader_parameter("albedo_color", color)

	if with_outline:
		var outline := ShaderMaterial.new()
		outline.shader = OUTLINE_SHADER
		outline.set_shader_parameter("outline_width", outline_width)
		mat.next_pass = outline

	return mat
