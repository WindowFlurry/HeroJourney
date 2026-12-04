shader_type canvas_item;
render_mode unshaded;

// Lookdev colour grade: desaturate the lime base, split-tone warm highlights /
// cool shadows, vignette and a light film grain. Tune on the grade_rect material.

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;

uniform float saturation : hint_range(0.0, 1.5) = 0.72;
uniform float contrast : hint_range(0.5, 2.0) = 1.10;
uniform float exposure : hint_range(0.5, 1.5) = 1.0;
uniform vec3 lift = vec3(0.012, 0.016, 0.030);
uniform vec3 shadow_tint = vec3(0.62, 0.70, 0.92);
uniform vec3 highlight_tint = vec3(1.00, 0.88, 0.72);
uniform float split_strength : hint_range(0.0, 1.0) = 0.35;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.42;
uniform float grain_strength : hint_range(0.0, 0.1) = 0.030;
uniform bool grain_enabled = true;
uniform bool split_enabled = true;
uniform float sun_glow : hint_range(0.0, 1.0) = 0.0;
uniform float directional_light : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb * exposure;
	float l = dot(c, vec3(0.299, 0.587, 0.114));

	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5 + lift;

	float hi = smoothstep(0.45, 1.0, l);
	float lo = 1.0 - smoothstep(0.0, 0.55, l);
	if (split_enabled) {
		c = mix(c, c * highlight_tint, hi * split_strength);
		c = mix(c, c * shadow_tint, lo * split_strength);
	}

	// Broad top-left → bottom-right falloff.
	float dl = clamp(SCREEN_UV.x * 0.55 + (1.0 - SCREEN_UV.y) * 0.45, 0.0, 1.0);
	c *= mix(1.0 - directional_light, 1.0 + directional_light * 0.35, dl);

	// Warm sunset corner, top-left.
	float sg = smoothstep(0.85, 0.0, distance(SCREEN_UV, vec2(0.12, 0.06)));
	c += vec3(0.10, 0.055, 0.018) * sg * sun_glow;

	vec2 d = SCREEN_UV - vec2(0.5);
	float v = smoothstep(0.30, 0.80, length(d));
	c *= 1.0 - v * vignette_strength;

	if (grain_enabled) {
		float n = fract(sin(dot(SCREEN_UV * vec2(1920.0, 1080.0), vec2(12.9898, 78.233)) + TIME) * 43758.5453);
		c += (n - 0.5) * grain_strength;
	}

	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
