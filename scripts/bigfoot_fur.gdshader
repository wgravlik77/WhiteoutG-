shader_type spatial;

uniform vec4 tint : source_color;

float random_cell(vec2 p) {
	return fract(sin(dot(p, vec2(128.4, 311.1))) * 43158.5453);
}

float grain(vec2 p) {
	vec2 base = floor(p);
	vec2 fraction = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(random_cell(base), random_cell(base + vec2(1.0, 0.0)), fraction.x),
		mix(random_cell(base + vec2(0.0, 1.0)), random_cell(base + vec2(1.0, 1.0)), fraction.x), fraction.y);
}

void fragment() {
	// Thin streaks and broader clumps use the mesh UVs so they follow the limbs.
	float patch = grain(UV * vec2(13.0, 9.0));
	float hair = grain(vec2(UV.x * 232.0 + patch * 2.6, UV.y * 37.0));
	float underfur = grain(UV * vec2(42.0, 18.0));
	float variation = 0.60 + 0.34 * patch + 0.32 * hair + 0.14 * underfur;
	ALBEDO = tint.rgb * variation;
	ROUGHNESS = 0.98;
	SPECULAR = 0.12;
}
