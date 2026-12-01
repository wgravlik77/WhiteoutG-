shader_type spatial;

uniform vec4 tint : source_color;
uniform int finish = 0;
varying vec3 scene_position;
varying vec3 scene_normal;

float hash_at(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 t = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash_at(cell), hash_at(cell + vec2(1.0, 0.0)), t.x),
		mix(hash_at(cell + vec2(0.0, 1.0)), hash_at(cell + vec2(1.0)), t.x),
		t.y);
}

void vertex() {
	scene_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	scene_normal = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
}

void fragment() {
	vec2 ground = scene_position.xz;
	float fine = grain(ground * 48.0) - 0.5;
	float broad = grain(ground * 0.54) - 0.5;
	float variation = fine * 0.08 + broad * 0.21;
	if (finish == 1) {
		float along = mix(scene_position.x, scene_position.z, scene_normal.x);
		float across = mix(scene_position.y, scene_position.x, scene_normal.y);
		along = mix(along, scene_position.z, scene_normal.y);
		float fiber = grain(vec2(along * 2.8, across * 61.0));
		float knots = grain(vec2(along * 1.4, across * 4.4));
		variation = (fiber - 0.5) * 0.22 + (knots - 0.5) * 0.16;
	} else if (finish == 2) {
		float frozen = grain(ground * vec2(5.8, 0.47)) - 0.5;
		variation += frozen * 0.20;
	}
	ALBEDO = tint.rgb * (1.0 + variation);
	ROUGHNESS = 0.87;
}
