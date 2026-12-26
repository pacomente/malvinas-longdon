shader_type spatial;
// Agua quieta y fría: olitas de dos tamaños que corren con el viento.
uniform sampler2D olas : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	vec3 a = texture(olas, p * 0.09 + TIME * vec2(0.018, 0.007)).rgb;
	vec3 b = texture(olas, p.yx * 0.031 - TIME * vec2(0.006, 0.011)).rgb;
	NORMAL_MAP = mix(a, b, 0.5);
	NORMAL_MAP_DEPTH = 0.45;
	ALBEDO = vec3(0.045, 0.055, 0.070);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
