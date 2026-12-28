shader_type spatial;
render_mode blend_mix, cull_back, diffuse_toon, specular_toon;

// Same toon lighting model as toon.gdshader (banded diffuse + rim), plus
// gentle vertex waves and a scrolling posterized highlight so open water
// doesn't read as a dead flat-colored slab.

uniform vec4 albedo_color : source_color = vec4(0.05, 0.22, 0.32, 1.0);
uniform float toon_bands : hint_range(2.0, 6.0) = 2.0;
uniform vec4 rim_color : source_color = vec4(0.4, 0.85, 0.9, 1.0);
uniform float rim_amount : hint_range(0.0, 1.0) = 0.35;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.2;
uniform vec4 shadow_color : source_color = vec4(0.30, 0.22, 0.44, 1.0);
uniform float band_softness : hint_range(0.0, 0.5) = 0.08;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 0.0;

uniform float wave_height : hint_range(0.0, 0.5) = 0.06;
uniform float wave_freq : hint_range(0.1, 2.0) = 0.35;
uniform float wave_speed : hint_range(0.0, 2.0) = 0.5;
uniform vec4 highlight_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float highlight_strength : hint_range(0.0, 1.0) = 0.35;

varying vec3 world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin((wp.x + wp.z) * wave_freq + TIME * wave_speed) * 0.5
		+ sin((wp.x * 0.6 - wp.z * 0.8) * wave_freq * 1.7 - TIME * wave_speed * 1.3) * 0.5;
	VERTEX.y += w * wave_height;
	world_pos = wp;
}

void fragment() {
	ALBEDO = albedo_color.rgb;
	ROUGHNESS = roughness_value;
	SPECULAR = 0.5;
	EMISSION = emission_color.rgb * emission_energy;

	// Posterized scrolling highlight streaks, like light glinting off ripples.
	float streak = sin((world_pos.x - world_pos.z) * 0.6 + TIME * (wave_speed * 1.4));
	float band = step(0.92, streak);
	ALBEDO = mix(ALBEDO, highlight_color.rgb, band * highlight_strength);
}

void light() {
	float ndotl = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0);
	float x = ndotl * toon_bands;
	float soft = max(band_softness, 0.001);
	float banded = clamp(
		(floor(x) + smoothstep(1.0 - soft, 1.0, fract(x))) / max(toon_bands - 1.0, 1.0),
		0.0, 1.0);

	float lit = banded * ATTENUATION;
	vec3 light_mixed = mix(shadow_color.rgb, LIGHT_COLOR, lit);
	DIFFUSE_LIGHT += light_mixed * ALBEDO;

	float spec = pow(clamp(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0, 1.0), 48.0);
	SPECULAR_LIGHT += step(0.5, spec) * 0.35 * ATTENUATION * LIGHT_COLOR;

	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * rim_amount;
	DIFFUSE_LIGHT += rim * rim_color.rgb * mix(0.4, 1.0, lit);
}
