shader_type canvas_item;

// Lightweight procedural fog veil for a full-screen ColorRect overlay.
uniform float scroll_speed : hint_range(0.0, 0.2) = 0.025;
uniform float density : hint_range(0.0, 0.5) = 0.12;
uniform vec4 fog_color : source_color = vec4(0.72, 0.80, 0.94, 1.0);

void fragment() {
	vec2 uv = UV + vec2(TIME * scroll_speed, sin(TIME * 0.13) * 0.02);
	float n = sin(uv.x * 38.0 + uv.y * 19.0 + TIME * 0.35);
	n *= sin(uv.y * 27.0 - uv.x * 11.0 - TIME * 0.22);
	float veil = smoothstep(-0.15, 0.65, n) * density;
	float edge = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	COLOR = vec4(fog_color.rgb, veil * edge);
}
