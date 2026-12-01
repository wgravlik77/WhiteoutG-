shader_type spatial;

uniform vec4 rubber : source_color = vec4(0.16, 0.18, 0.20, 1.0);

void fragment() {
	float shoulder = abs(UV.y - 0.5);
	float row = fract(UV.x * 35.0 + shoulder * 3.4);
	float lateral = fract(UV.y * 7.0);
	float lengthwise_cut = smoothstep(0.42, 0.50, lateral) * (1.0 - smoothstep(0.53, 0.62, lateral));
	float cross_cut = smoothstep(0.68, 0.73, row) * (1.0 - smoothstep(0.84, 0.92, row));
	float shoulder_rib = smoothstep(0.35, 0.39, shoulder) * (1.0 - smoothstep(0.39, 0.45, shoulder));
	float tread = (1.0 - smoothstep(0.30, 0.46, shoulder)) * max(cross_cut, lengthwise_cut * 0.75);
	ALBEDO = rubber.rgb * (0.83 + shoulder_rib * 0.21 - tread * 0.29);
	ROUGHNESS = 0.89;
	SPECULAR = 0.20;
}
