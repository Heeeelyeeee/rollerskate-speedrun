shader_type spatial;
render_mode blend_mix, cull_back, diffuse_toon, specular_toon;

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float toon_bands : hint_range(2.0, 6.0) = 3.0;
uniform vec4 rim_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float rim_amount : hint_range(0.0, 1.0) = 0.15;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.6;
// Shadowed bands are pulled toward this dusk violet instead of falling to
// black, so every material shares one shadow hue and the scene reads as a
// single screen-printed palette.
uniform vec4 shadow_color : source_color = vec4(0.30, 0.22, 0.44, 1.0);
// Fraction of a band over which the lit/shadow boundary blends. Zero is a
// razor edge (aliases badly on distant geometry); a small value keeps the
// bands graphic but stops them shimmering.
uniform float band_softness : hint_range(0.0, 0.5) = 0.08;
// Self-illumination (lit windows, glowing skate wheels). Energy above 1.0
// crosses the environment glow threshold and blooms.
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 0.0;

// Opt-in corrugated-steel look: darkens ALBEDO in horizontal object-space
// bands. Zero by default so every existing material is unaffected; enable
// per-material (containers, warehouse siding) without a second shader.
uniform float corrugation_strength : hint_range(0.0, 1.0) = 0.0;
uniform float corrugation_freq : hint_range(1.0, 40.0) = 12.0;

varying vec3 object_pos;

void vertex() {
	object_pos = VERTEX;
}

void fragment() {
	ALBEDO = albedo_color.rgb;
	ROUGHNESS = roughness_value;
	SPECULAR = 0.4;
	EMISSION = emission_color.rgb * emission_energy;

	if (corrugation_strength > 0.0) {
		float ridge = smoothstep(0.3, 0.7, sin(object_pos.y * corrugation_freq) * 0.5 + 0.5);
		ALBEDO *= mix(1.0, ridge * 0.35 + 0.65, corrugation_strength);
	}
}

void light() {
	float ndotl = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0);

	// Quantize N.L into bands, antialiasing each step edge over band_softness.
	float x = ndotl * toon_bands;
	float soft = max(band_softness, 0.001);
	float banded = clamp(
		(floor(x) + smoothstep(1.0 - soft, 1.0, fract(x))) / max(toon_bands - 1.0, 1.0),
		0.0, 1.0);

	// Lit bands take the sun's color; unlit bands (including cast shadows via
	// ATTENUATION) settle on the shared violet shadow tint instead of black.
	float lit = banded * ATTENUATION;
	vec3 light_mixed = mix(shadow_color.rgb, LIGHT_COLOR, lit);
	DIFFUSE_LIGHT += light_mixed * ALBEDO;

	float spec = pow(clamp(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0, 1.0), 48.0);
	SPECULAR_LIGHT += step(0.5, spec) * 0.3 * ATTENUATION * LIGHT_COLOR;

	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * rim_amount;
	DIFFUSE_LIGHT += rim * rim_color.rgb * mix(0.4, 1.0, lit);
}
