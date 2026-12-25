shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
// El pelo de Martín, que la máquina va sacando por franjas de la nuca a la frente.

uniform sampler2D pelo : source_color, filter_linear_mipmap;
uniform vec3 tinte : source_color = vec3(1.0);
// Pasadas hechas: 2.5 = dos franjas enteras y media de la tercera.
uniform float corte = 0.0;
const int FRANJAS = 6;
const float ORDEN[6] = { 4.0, 2.0, 0.0, 1.0, 3.0, 5.0 };

float azar(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 t = texture(pelo, UV);
	float borde = azar(UV2 * vec2(90.0, 14.0)) - 0.5;
	int franja = clamp(int(floor((UV2.x + borde * 0.02) * float(FRANJAS))), 0, FRANJAS - 1);
	if (1.0 - UV2.y + borde * 0.05 < (corte - ORDEN[franja]) * 1.05) {
		discard;
	}
	ALBEDO = t.rgb * tinte;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ROUGHNESS = 0.7;
	SPECULAR = 0.25;
}
