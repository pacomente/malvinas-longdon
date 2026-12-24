shader_type spatial;
// Pantalla de la tele en blanco y negro. Nunca muestra el partido: sin señal hay lluvia; con señal, un resplandor que cambia.

uniform float senal : hint_range(0.0, 1.0) = 0.0;
uniform float brillo = 1.0;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float lluvia = azar(floor(UV * vec2(210.0, 150.0)) + floor(TIME * 30.0) * 7.13);
	float franja = smoothstep(0.12, 0.0, abs(fract(UV.y + TIME * 0.35) - 0.5));
	float resplandor = brillo * (0.75 + 0.25 * sin(UV.y * 3.0 + TIME * 0.6)) * (1.0 - 0.35 * dot(c, c));
	float renglones = 0.88 + 0.12 * sin(UV.y * 900.0);
	float luz = mix(lluvia * 0.75 + franja * 0.25, resplandor * 0.9 + lluvia * 0.08, senal) * renglones;
	luz *= smoothstep(1.35, 0.6, length(c));
	ALBEDO = vec3(0.02);
	ROUGHNESS = 0.15;
	EMISSION = vec3(0.74, 0.86, 1.0) * luz * 1.5;
}
