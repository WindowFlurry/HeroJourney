shader_type canvas_item;

// Boss fog wall: layered fractal clouds, deep teal base, pale mist top.
// `dissolve` erases the wall through the same noise, so the reveal reads as
// the fog thinning rather than a rectangle sliding away.

uniform sampler2D cloud_tex : repeat_enable, filter_linear;
uniform vec4 top_color : source_color = vec4(0.62, 0.72, 0.66, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.08, 0.16, 0.15, 1.0);
uniform float density : hint_range(0.0, 1.0) = 1.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float flow_speed : hint_range(0.0, 0.2) = 0.012;

void fragment() {
	vec2 uv = UV;
	float n1 = texture(cloud_tex, uv * 1.15 + vec2(TIME * flow_speed, TIME * flow_speed * 0.35)).r;
	float n2 = texture(cloud_tex, uv * 2.10 - vec2(TIME * flow_speed * 0.6, TIME * flow_speed * 0.2)).r;
	float n3 = texture(cloud_tex, uv * 3.50 + vec2(TIME * flow_speed * 0.25, TIME * flow_speed * 0.5)).r;
	float n = n1 * 0.54 + n2 * 0.30 + n3 * 0.16;

	float edge = smoothstep(0.0, 0.16, min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y)));
	float body = smoothstep(0.14, 0.66, n);
	float alpha = density * edge * (0.50 + 0.50 * body);
	alpha *= 1.0 - dissolve;

	float grad = clamp(uv.y * 0.72 + n * 0.28, 0.0, 1.0);
	vec3 col = mix(bottom_color.rgb, top_color.rgb, grad);
	col += vec3(0.07, 0.10, 0.09) * smoothstep(0.70, 0.96, n);

	COLOR = vec4(col, alpha);
}
