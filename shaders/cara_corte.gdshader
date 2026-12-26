shader_type spatial;
// La cabeza de Martín: donde ya pasó la máquina se ve el pelo al ras. Las franjas son las mismas de pelo_corte.gdshader.

uniform sampler2D con_pelo : source_color, filter_linear_mipmap;
uniform sampler2D rapada : source_color, filter_linear_mipmap;
uniform sampler2D relieve : hint_normal, filter_linear_mipmap;
uniform vec3 tinte : source_color = vec3(1.0);
uniform float corte = 0.0;
const int FRANJAS = 6;
const float ORDEN[6] = { 4.0, 2.0, 0.0, 1.0, 3.0, 5.0 };

float azar(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float borde = azar(UV2 * vec2(90.0, 14.0)) - 0.5;
	int franja = clamp(int(floor((UV2.x + borde * 0.02) * float(FRANJAS))), 0, FRANJAS - 1);
	bool pasada = 1.0 - UV2.y + borde * 0.05 < (corte - ORDEN[franja]) * 1.05;
	ALBEDO = (pasada ? texture(rapada, UV).rgb : texture(con_pelo, UV).rgb) * tinte;
	NORMAL_MAP = texture(relieve, UV).rgb;
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
}
