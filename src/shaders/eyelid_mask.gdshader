shader_type canvas_item;

uniform float open_amount : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform float edge_blur_amount : hint_range(0.0, 1.0, 0.01) = 0.5;
uniform float eye_size : hint_range(0.1, 1.0, 0.01) = 0.75;
uniform float eye_separation : hint_range(0.0, 1.0, 0.01) = 0.5;

float eyelid_distance(vec2 uv, float center_x, float v) {
	float x = (uv.x - center_x) / eye_size;
	float d1 = 2.0 * v * x * x - v / 2.0 + 0.5 - (uv.y + v / 2.0);
	float d2 = 2.0 * v * x * x - v / 2.0 - 0.5 + (uv.y - v / 2.0);
	return max(d1, d2);
}

void fragment() {
	float v = open_amount * (1.0 + edge_blur_amount);
	float left_center = 0.5 - eye_separation * 0.5;
	float right_center = 0.5 + eye_separation * 0.5;

	float d = min(
		eyelid_distance(UV, left_center, v),
		eyelid_distance(UV, right_center, v)
	);

	float blur = edge_blur_amount * 0.5;
	float alpha = blur > 0.0
		? smoothstep(-blur, 0.0, d)
		: step(0.0, d);

	COLOR.a = alpha;
}
