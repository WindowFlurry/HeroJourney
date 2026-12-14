shader_type canvas_item;
render_mode unshaded;

// 1px 描边：只画角色轮廓外侧，中心透明，原 Sprite 叠在上层。
uniform vec4 outline_color : source_color = vec4(1.0, 0.82, 0.40, 1.0);
uniform float thickness = 1.0;

void fragment() {
	vec4 center = texture(TEXTURE, UV);
	if (center.a > 0.05) {
		discard;
	}
	vec2 px = TEXTURE_PIXEL_SIZE * thickness;
	float near = 0.0;
	near += texture(TEXTURE, UV + vec2(px.x, 0.0)).a;
	near += texture(TEXTURE, UV + vec2(-px.x, 0.0)).a;
	near += texture(TEXTURE, UV + vec2(0.0, px.y)).a;
	near += texture(TEXTURE, UV + vec2(0.0, -px.y)).a;
	near += texture(TEXTURE, UV + vec2(px.x, px.y)).a;
	near += texture(TEXTURE, UV + vec2(-px.x, px.y)).a;
	near += texture(TEXTURE, UV + vec2(px.x, -px.y)).a;
	near += texture(TEXTURE, UV + vec2(-px.x, -px.y)).a;
	if (near > 0.05) {
		COLOR = outline_color;
	} else {
		discard;
	}
}
