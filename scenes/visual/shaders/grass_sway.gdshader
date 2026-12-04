shader_type canvas_item;

// Gentle foreground-only sway. Apply to grass tufts / ferns, never the ground tilemap.
uniform float wind_strength : hint_range(0.0, 0.35) = 0.08;
uniform float wind_speed : hint_range(0.1, 3.0) = 1.2;

void vertex() {
	float height_weight = clamp(1.0 - UV.y, 0.0, 1.0);
	float sway = sin(TIME * wind_speed + VERTEX.x * 0.09 + VERTEX.y * 0.03);
	VERTEX.x += sway * wind_strength * height_weight;
}
