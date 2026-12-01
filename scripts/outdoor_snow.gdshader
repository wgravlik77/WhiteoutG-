shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

varying vec3 position_in_world;

bool in_room(vec3 point, vec4 footprint, float roof) {
	return point.y < roof && point.x > footprint.x && point.x < footprint.y
		&& point.z > footprint.z && point.z < footprint.w;
}

void vertex() {
	position_in_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 point = position_in_world;
	if (in_room(point, vec4(-12.0, 12.0, -9.0, 9.0), 3.24)
		|| in_room(point, vec4(12.0, 25.0, -6.0, 10.0), 3.44)
		|| in_room(point, vec4(-12.0, 12.0, -39.0, -9.0), 6.51)
		|| in_room(point, vec4(-30.0, -12.0, -29.0, 9.0), 3.24)) {
		discard;
	}
	ALBEDO = vec3(0.65, 0.74, 0.85);
	ALPHA = 0.72 * smoothstep(0.55, 2.55, distance(point, CAMERA_POSITION_WORLD));
}
