shader_type canvas_item;

// Thin arena barrier: a readable vertical veil instead of a fog cloud.

uniform vec4 barrier_tint : source_color = vec4(0.22, 0.44, 0.36, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.62;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float edge_x = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	float edge_y = smoothstep(0.0, 0.30, UV.y) * smoothstep(1.0, 0.70, UV.y);
	float wave = sin(UV.x * 46.0 + TIME * 2.2) * sin(UV.y * 26.0 - TIME * 1.5) * 0.5 + 0.5;
	vec3 col = mix(barrier_tint.rgb, vec3(0.72, 0.98, 0.80), wave * 0.35);
	float alpha = base.a * edge_x * edge_y * strength * (0.65 + wave * 0.35);
	COLOR = vec4(col, alpha);
}
