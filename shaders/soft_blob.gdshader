shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

// A flat-shaded circular blob with a soft alpha-falloff edge, optionally
// perturbed into an irregular "splat" shape. Used for both the player's
// fake contact shadow (wobble_amount=0, dark color) and wall graffiti tags
// (wobble_amount>0, bright colors).

uniform vec4 blob_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float edge_softness : hint_range(0.0, 1.0) = 0.4;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform float wobble_amount : hint_range(0.0, 0.3) = 0.0;
uniform float seed : hint_range(0.0, 100.0) = 0.0;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float angle = atan(centered.y, centered.x);
	float wobble = sin(angle * 5.0 + seed) * wobble_amount;
	float d = length(centered) - wobble;
	float alpha = (1.0 - smoothstep(0.5 - edge_softness * 0.5, 0.5, d)) * opacity;
	ALBEDO = blob_color.rgb;
	ALPHA = alpha;
}
