shader_type spatial;
render_mode unshaded, depth_test_disabled, fog_disabled, cull_disabled;

// Screen-space ink lines: draws outline_color wherever the depth or normal
// buffer is discontinuous. Unlike the inverted-hull outline (which only ever
// shows silhouette rims), this catches interior edges too -- box corners,
// ramp creases, rooftop clutter -- with constant screen-space width, on every
// opaque object in the frame at once.

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
uniform vec4 line_color : source_color = vec4(0.05, 0.05, 0.08, 1.0);
uniform float line_px : hint_range(0.5, 4.0) = 1.5;
uniform float depth_threshold : hint_range(0.01, 0.5) = 0.09;
uniform float normal_threshold : hint_range(0.05, 1.5) = 0.45;
// Lines dissolve into the fog instead of scribbling on the horizon.
uniform float fade_start : hint_range(5.0, 200.0) = 45.0;
uniform float fade_end : hint_range(10.0, 300.0) = 90.0;
// Soft ink vignette in the same color as the lines, framing the screen so the
// bright flat colors don't bleed off the edges of the frame.
uniform float vignette_amount : hint_range(0.0, 1.0) = 0.32;
uniform float vignette_start : hint_range(0.3, 1.5) = 0.62;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float linear_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 view = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -view.z / view.w;
}

void fragment() {
	vec2 px = line_px / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;

	float dc = linear_depth(uv, INV_PROJECTION_MATRIX);
	float dr = linear_depth(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float dl = linear_depth(uv - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float du = linear_depth(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float dd = linear_depth(uv - vec2(0.0, px.y), INV_PROJECTION_MATRIX);

	vec3 nc = texture(normal_tex, uv).rgb * 2.0 - 1.0;
	vec3 nr = texture(normal_tex, uv + vec2(px.x, 0.0)).rgb * 2.0 - 1.0;
	vec3 nl = texture(normal_tex, uv - vec2(px.x, 0.0)).rgb * 2.0 - 1.0;
	vec3 nu = texture(normal_tex, uv + vec2(0.0, px.y)).rgb * 2.0 - 1.0;
	vec3 nd = texture(normal_tex, uv - vec2(0.0, px.y)).rgb * 2.0 - 1.0;

	// Depth discontinuity, relative to distance. Grazing surfaces (view-space
	// normal z near 0, e.g. the ground stretching to the horizon) legitimately
	// have steep depth gradients, so the threshold is relaxed for them.
	float depth_delta = max(max(abs(dr - dc), abs(dl - dc)), max(abs(du - dc), abs(dd - dc)));
	float grazing = clamp(nc.z, 0.12, 1.0);
	float depth_edge = step(depth_threshold * dc / grazing, depth_delta);

	// Normal discontinuity (interior creases like box corners).
	float normal_delta = max(
		max(1.0 - dot(nc, nr), 1.0 - dot(nc, nl)),
		max(1.0 - dot(nc, nu), 1.0 - dot(nc, nd)));
	float normal_edge = step(normal_threshold, normal_delta);

	float edge = max(depth_edge, normal_edge);
	float fade = 1.0 - smoothstep(fade_start, fade_end, dc);

	float vig = vignette_amount
		* smoothstep(vignette_start, 1.42, length(SCREEN_UV * 2.0 - 1.0));

	ALBEDO = line_color.rgb;
	ALPHA = clamp(edge * fade * line_color.a + vig, 0.0, 1.0);
}
