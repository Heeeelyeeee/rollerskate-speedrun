shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.92, 0.8, 0.5);

// Manual billboard: strip rotation/scale from the view-space transform so
// the quad always faces the camera, Godot-4-custom-shader style (no
// built-in `billboard` render_mode exists for spatial shaders here).
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0],
		INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]
	);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float d = 1.0 - clamp(length(c), 0.0, 1.0);
	ALBEDO = tint.rgb;
	ALPHA = d * d * tint.a;
}
