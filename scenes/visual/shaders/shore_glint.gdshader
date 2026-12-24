shader_type canvas_item;

// The cool water ramp is separated from the warmer sand, stone and grass ramps.
void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	float water = smoothstep(0.075, 0.16, COLOR.g - COLOR.r) * step(COLOR.r, COLOR.b);
	float wave = sin(px.y * 0.38 + sin(px.x * 0.085 + TIME) + TIME * 1.3);
	float ripple = smoothstep(0.87, 1.0, wave) * smoothstep(0.52, 0.95, sin(px.x * 0.12 + px.y * 0.6 - TIME));
	COLOR.rgb += vec3(0.13, 0.19, 0.17) * water * ripple;
}
