shader_type canvas_item;

uniform float opening : hint_range(0.0, 1.0) = 0.0;
uniform vec4 lid_color : source_color = vec4(0.047, 0.020, 0.082, 1.0);

void fragment() {
	float radius_x = mix(0.34, 0.58, opening);
	float radius_y = max(0.001, 0.82 * opening);
	float shape = mix(6.0, 2.0, opening);
	vec2 left = abs(UV - vec2(0.25, 0.5));
	vec2 right = abs(UV - vec2(0.75, 0.5));
	float left_eye = pow(left.x / radius_x, shape) + pow(left.y / radius_y, 2.0);
	float right_eye = pow(right.x / radius_x, shape) + pow(right.y / radius_y, 2.0);
	float edge = min(left_eye, right_eye);
	float aperture = 1.0 - smoothstep(0.90, 1.08, edge);
	COLOR = vec4(lid_color.rgb, lid_color.a * (1.0 - aperture));
}
