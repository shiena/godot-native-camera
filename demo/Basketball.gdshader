shader_type canvas_item;
render_mode unshaded;

uniform float spin_angle = 0.0;

void fragment() {
	vec2 p = 2.0 * UV - 1.0;
	float r = length(p);
	float edge = max(fwidth(r), 0.001);
	vec3 n = vec3(p, sqrt(max(0.0, 1.0 - dot(p, p))));
	vec3 light = normalize(vec3(-0.55, -0.72, 0.65));
	float diffuse = clamp(dot(n, light), 0.0, 1.0);

	// Tilt the panel pattern on the sphere while keeping the light fixed.
	vec3 pole = normalize(vec3(0.26, -0.94, 0.22));
	vec3 axis = normalize(cross(pole, vec3(0.36, 0.0, 1.0)));
	vec3 side = cross(pole, axis);
	vec3 panel = vec3(dot(n, axis), dot(n, pole), dot(n, side));
	float c = cos(spin_angle);
	float s = sin(spin_angle);
	panel.xz = vec2(c * panel.x - s * panel.z, s * panel.x + c * panel.z);
	float curve = abs(abs(panel.x) - 0.56 * (1.0 - panel.y * panel.y));
	float groove = min(min(abs(panel.x), abs(panel.y)), curve);
	float aa = max(fwidth(groove), 0.003);
	float seam = 1.0 - smoothstep(0.012 - aa, 0.016 + aa, groove);

	vec3 leather = mix(vec3(0.50, 0.145, 0.055), vec3(1.0, 0.57, 0.20), diffuse);
	// Fade the fine pebble pattern as the projected ball gets smaller.
	vec2 grain_uv = vec2(atan(panel.x, panel.z), asin(clamp(panel.y, -1.0, 1.0))) * 21.0;
	float detail = 1.0 - smoothstep(0.15, 0.55, max(fwidth(grain_uv.x), fwidth(grain_uv.y)));
	grain_uv.x += 0.5 * mod(floor(grain_uv.y), 2.0);
	float pebble = 1.0 - smoothstep(0.18, 0.48, length(fract(grain_uv) - 0.5));
	leather += vec3((pebble - 0.38) * 0.065 * detail);
	float sheen = pow(max(dot(n, normalize(light + vec3(0.0, 0.0, 1.0))), 0.0), 16.0);
	leather += vec3(0.16, 0.12, 0.07) * sheen;
	vec3 color = mix(leather, mix(vec3(0.12, 0.06, 0.09), vec3(0.28, 0.15, 0.12), diffuse), seam);
	COLOR = vec4(color, 1.0 - smoothstep(1.0 - edge, 1.0, r));
}
