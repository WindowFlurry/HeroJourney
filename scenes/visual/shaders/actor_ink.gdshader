shader_type canvas_item;

// Snap the quad and samples to the map's logical pixels, not the physics transform.
// These sprites are centered, with no texture offset. Keep colour/alpha modulation
// separate so fading dash copies and hit flashes still work.
varying vec2 grid;
varying vec2 extent;
varying vec2 uv_step;
varying vec4 tint;

void vertex() {
	vec2 s = vec2(length(MODEL_MATRIX[0].xy), length(MODEL_MATRIX[1].xy));
	grid = round(VERTEX * s);
	extent = abs(grid);
	uv_step = TEXTURE_PIXEL_SIZE * abs(VERTEX) / max(abs(grid), vec2(1.0));
	VERTEX = grid / max(s, vec2(0.001));
	tint = COLOR;
}

void fragment() {
	vec2 uv = UV + (floor(grid) + 0.5 - grid) * uv_step;
	vec4 pixel = texture(TEXTURE, uv);
	if (pixel.a == 0.0) {
		// Ink only exposed bright edges. A dark original outline needs no extra width.
		// Sample in the current frame only, even when a sword touches its edge.
		vec2 edge = extent - abs(grid);
		vec2 dx = vec2(uv_step.x * step(1.0, edge.x), 0.0);
		vec2 dy = vec2(0.0, uv_step.y * step(1.0, edge.y));
		vec4 a = texture(TEXTURE, uv - dx);
		vec4 b = texture(TEXTURE, uv + dx);
		vec4 c = texture(TEXTURE, uv - dy);
		vec4 d = texture(TEXTURE, uv + dy);
		vec3 bright = max(max(a.rgb * a.a, b.rgb * b.a), max(c.rgb * c.a, d.rgb * d.a));
		pixel = vec4(0.115, 0.084, 0.15, step(0.38, max(bright.r, max(bright.g, bright.b))));
	} else {
		pixel.rgb = max(vec3(0.0), (pixel.rgb - 0.32) * 1.12 + 0.34);
	}
	COLOR = pixel * tint;
}
