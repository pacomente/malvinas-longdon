shader_type spatial;
// El cable en espiral de la radio: va de un punto a otro colgando. La malla es un tubo recto fijo; UV.x dice a qué altura del cable está cada vértice y UV.y en qué lado.
render_mode world_vertex_coords;

uniform vec3 desde;
uniform vec3 hasta;
uniform float cuelga = 0.14;
uniform float vueltas = 26.0;
uniform float radio = 0.0075;
uniform float grueso = 0.0024;

vec3 centro(float t) {
	float g = t * TAU * vueltas;
	vec3 p = mix(desde, hasta, t) - vec3(0.0, cuelga * (1.0 - pow(2.0 * t - 1.0, 2.0)), 0.0);
	return p + vec3(cos(g), sin(g) * 0.6, sin(g)) * radio * smoothstep(0.0, 0.08, t) * smoothstep(1.0, 0.92, t);
}

void vertex() {
	vec3 p = centro(UV.x);
	vec3 eje = normalize(centro(UV.x + 0.002) - centro(UV.x - 0.002));
	vec3 lado = normalize(cross(eje, vec3(0.31, 0.93, 0.17)));
	NORMAL = lado * cos(UV.y * TAU) + cross(eje, lado) * sin(UV.y * TAU);
	VERTEX = p + NORMAL * grueso;
}

void fragment() {
	ALBEDO = vec3(0.02);
	ROUGHNESS = 0.55;
}
