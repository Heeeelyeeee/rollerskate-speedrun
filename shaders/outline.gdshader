shader_type spatial;
render_mode cull_front, unshaded, depth_draw_always;

uniform float outline_width : hint_range(0.0, 0.05) = 0.008;
uniform vec4 outline_color : source_color = vec4(0.05, 0.05, 0.08, 1.0);
// Hard-edged meshes (boxes) extrude each face along its own flat normal,
// which tears the hull open at corners and leaves silhouette plates viewed
// edge-on (zero apparent width). Blending the extrusion direction toward the
// object-space radial direction closes the corners so boxes get outlines too.
uniform float corner_fill : hint_range(0.0, 1.0) = 0.0;
// The hull is constant world-size, so at distance it shrinks below a pixel
// and vanishes. Scale width with view distance past distance_ref for a
// near-constant screen-space line weight.
uniform float distance_ref : hint_range(0.5, 50.0) = 6.0;
uniform float distance_scale_max : hint_range(1.0, 16.0) = 6.0;

void vertex() {
	vec3 dir = NORMAL;
	if (corner_fill > 0.0 && length(VERTEX) > 0.001) {
		vec3 mixed = mix(NORMAL, normalize(VERTEX), corner_fill);
		if (length(mixed) > 0.001) {
			dir = normalize(mixed);
		}
	}
	float view_dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float dist_scale = clamp(view_dist / distance_ref, 1.0, distance_scale_max);
	VERTEX += dir * outline_width * dist_scale;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
