shader_type sky;

// Posterized sunset: banded gradient from a hot orange horizon through
// magenta up to deep violet, a stylized sun disc with a halo ring tracking
// the directional light, and a sprinkle of stars near the zenith. Flat
// color bands on purpose -- it should read like screen-printed ink, same
// as the toon world below it.

uniform vec3 top_color : source_color = vec3(0.10, 0.05, 0.28);
uniform vec3 mid_color : source_color = vec3(0.78, 0.22, 0.52);
uniform vec3 horizon_color : source_color = vec3(1.0, 0.58, 0.22);
uniform vec3 ground_color : source_color = vec3(0.16, 0.12, 0.2);
uniform float bands : hint_range(2.0, 16.0) = 7.0;
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.6);
uniform float sun_size : hint_range(0.99, 0.9999) = 0.9985;
uniform float star_density : hint_range(0.0, 1.0) = 0.35;
// Flat two-tone clouds, posterized like everything else: a sunlit cream face
// with a violet underside, drifting slowly so the sky feels alive.
uniform vec3 cloud_lit_color : source_color = vec3(1.0, 0.84, 0.72);
uniform vec3 cloud_shadow_color : source_color = vec3(0.52, 0.32, 0.58);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.42;
uniform float cloud_speed : hint_range(0.0, 0.05) = 0.006;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 4; i++) {
		v += value_noise(p) * amp;
		p = p * 2.1 + vec2(17.7, 9.2);
		amp *= 0.5;
	}
	return v;
}

void sky() {
	float h = EYEDIR.y;
	if (h < 0.0) {
		COLOR = mix(ground_color, horizon_color * 0.55, smoothstep(-0.06, 0.0, h));
	} else {
		// Banded vertical gradient.
		float t = clamp(pow(h * 1.7, 0.8), 0.0, 1.0);
		float tq = floor(t * bands) / (bands - 1.0);
		vec3 col;
		if (tq < 0.5) {
			col = mix(horizon_color, mid_color, tq * 2.0);
		} else {
			col = mix(mid_color, top_color, (tq - 0.5) * 2.0);
		}

		// Sun disc + flat halo ring, following the DirectionalLight.
		vec3 sun_dir = LIGHT0_ENABLED ? LIGHT0_DIRECTION : normalize(vec3(0.0, 0.35, -1.0));
		float s = dot(EYEDIR, sun_dir);
		float disc = step(sun_size, s);
		float ring = step(sun_size - 0.004, s) * (1.0 - step(sun_size - 0.0015, s));
		float glow = smoothstep(sun_size - 0.06, sun_size, s) * 0.35;
		col = mix(col, sun_color, clamp(disc + ring * 0.8 + glow, 0.0, 1.0));

		// Drifting posterized clouds, projected onto a virtual plane overhead
		// so they stay puffy instead of stretching at the horizon. Two hard
		// tones: a shadowed violet base with a sunlit cream core.
		vec2 cloud_uv = EYEDIR.xz / max(h, 0.08) * 0.9 + TIME * cloud_speed;
		float dens = fbm(cloud_uv);
		float horizon_fade = smoothstep(0.04, 0.22, h);
		float cloud_base = step(1.0 - cloud_coverage * 0.6, dens) * horizon_fade;
		float cloud_core = step(1.0 - cloud_coverage * 0.36, dens) * horizon_fade;
		col = mix(col, cloud_shadow_color, cloud_base * 0.85);
		col = mix(col, cloud_lit_color, cloud_core * 0.9);

		// Static stars fading in toward the zenith, clear of the sun.
		vec2 cell = floor(EYEDIR.xz / max(h, 0.15) * 28.0);
		float star = step(1.0 - star_density * 0.04, hash21(cell));
		star *= smoothstep(0.35, 0.7, h) * (1.0 - smoothstep(sun_size - 0.15, sun_size, s));
		star *= 1.0 - cloud_base;
		col += vec3(0.9, 0.85, 1.0) * star * 0.7;

		COLOR = col;
	}
}
