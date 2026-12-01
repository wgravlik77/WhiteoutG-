shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 radial = uv - vec2(0.5);
	float radius = length(radial * vec2(1.14, 0.94));
	float edge = smoothstep(0.35, 0.70, radius);
	vec3 source = texture(scene, uv).rgb;
	vec3 color = source;
	if (edge > 0.001) {
		vec2 pixel = SCREEN_PIXEL_SIZE;
		vec2 blur = pixel * (1.0 + edge * 2.4);
		vec3 haze = (
			texture(scene, uv + vec2(blur.x, blur.y)).rgb +
			texture(scene, uv + vec2(-blur.x, blur.y)).rgb +
			texture(scene, uv + vec2(blur.x, -blur.y)).rgb +
			texture(scene, uv - blur).rgb
		) * 0.25;
		vec2 split = radial * pixel * edge * 4.0;
		vec3 fringe = vec3(texture(scene, uv + split).r, source.g, texture(scene, uv - split).b);
		color = mix(source, haze, edge * 0.38);
		color += (fringe - source) * (edge * 0.48);
		color *= 1.0 - edge * 0.13;
	}
	COLOR = vec4(color, 1.0);
}
