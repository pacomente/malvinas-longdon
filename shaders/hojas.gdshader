shader_type spatial;
render_mode cull_disabled, diffuse_burley, depth_prepass_alpha;
// Copas de los árboles: planos con ramitos de hojas que se mueven con la brisa.

uniform sampler2D hojas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tinte : source_color = vec3(1.0);
uniform float brisa = 0.035;

void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 1.3 + m.x * 0.9 + m.y) * brisa;
	VERTEX.y += cos(TIME * 1.7 + m.z * 1.1 + m.x) * brisa * 0.5;
}

void fragment() {
	vec4 t = texture(hojas, UV);
	ALBEDO = t.rgb * tinte;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	BACKLIGHT = vec3(0.22, 0.28, 0.08);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
