shader_type spatial;
render_mode depth_prepass_alpha;
// Pelo al ras: puntitos oscuros sobre la piel, más ralos hacia el borde (color de vértice).

uniform vec3 color : source_color = vec3(0.09, 0.07, 0.055);

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float grano = azar(floor(UV * 1400.0));
	ALBEDO = color * (0.8 + 0.4 * grano);
	ALPHA = clamp(COLOR.r * (0.80 + 0.18 * grano), 0.0, 1.0);
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
}
