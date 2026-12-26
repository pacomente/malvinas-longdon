shader_type canvas_item;
// Grano fino y bordes un poco más oscuros.
uniform sampler2D pantalla : hint_screen_texture, filter_nearest;
uniform float grano = 0.035;
uniform float borde = 0.42;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 c = texture(pantalla, SCREEN_UV).rgb;
	float n = azar(floor(FRAGCOORD.xy) + fract(TIME) * 91.7) - 0.5;
	c += n * grano * (0.35 + sqrt(max(dot(c, vec3(0.33)), 0.0)));
	vec2 d = SCREEN_UV - 0.5;
	c *= 1.0 - borde * smoothstep(0.18, 0.75, dot(d, d) * 1.7);
	COLOR = vec4(c, 1.0);
}
