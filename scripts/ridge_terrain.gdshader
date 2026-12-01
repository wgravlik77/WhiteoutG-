shader_type spatial;

uniform vec4 snow : source_color = vec4(0.70, 0.77, 0.83, 1.0);
uniform vec4 snow_shadow : source_color = vec4(0.45, 0.54, 0.64, 1.0);
uniform vec4 rock : source_color = vec4(0.30, 0.34, 0.41, 1.0);
uniform vec4 road : source_color = vec4(0.29, 0.33, 0.39, 1.0);

varying vec3 terrain_position;
varying vec3 terrain_normal;
varying float road_distance;

float hash_point(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float grain(vec2 point) {
	vec2 cell = floor(point);
	vec2 fraction = fract(point);
	vec2 blend = fraction * fraction * (3.0 - 2.0 * fraction);
	return mix(
		mix(hash_point(cell), hash_point(cell + vec2(1.0, 0.0)), blend.x),
		mix(hash_point(cell + vec2(0.0, 1.0)), hash_point(cell + vec2(1.0)), blend.x),
		blend.y
	);
}

void vertex() {
	terrain_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	terrain_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	road_distance = UV.x;
}

void fragment() {
	vec2 ground = terrain_position.xz;
	float drift = grain(ground * vec2(0.16, 0.22));
	float grain_detail = grain(ground * 13.0) - 0.5;
	float layering = grain(vec2(ground.x * 0.33 + ground.y * 0.16, terrain_position.y * 0.76));
	float exposed = smoothstep(0.18, 0.53, 1.0 - normalize(terrain_normal).y + (drift - 0.5) * 0.21);
	vec3 snow_color = mix(snow_shadow.rgb, snow.rgb, 0.48 + drift * 0.50);
	vec3 cliff_color = rock.rgb * (0.76 + 0.40 * layering);
	vec3 mountain = mix(snow_color, cliff_color, exposed);
	float lane = 1.0 - smoothstep(3.35, 4.80, road_distance + (drift - 0.52) * 0.5);
	float ruts = smoothstep(0.46, 0.87, road_distance) * (1.0 - smoothstep(1.15, 1.62, road_distance));
	vec3 packed_snow = mix(road.rgb * (0.99 + 0.26 * drift), road.rgb * 0.69, ruts * 0.62);
	ALBEDO = mix(mountain, packed_snow, lane) * (1.0 + grain_detail * 0.14);
	ROUGHNESS = mix(0.92, 0.64, lane);
}
