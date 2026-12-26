shader_type spatial;
// Hormigón mojado: donde hay agua es más oscuro, liso y refleja el cielo.
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relieve : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D agua : filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	float moja = 0.55 + 0.45 * smoothstep(0.05, 0.9, texture(agua, UV).r);
	vec3 seco = texture(color, UV).rgb;
	ALBEDO = seco * mix(1.0, 0.5, moja);
	ROUGHNESS = mix(0.40, 0.13, moja);
	NORMAL_MAP = texture(relieve, UV).rgb;
	NORMAL_MAP_DEPTH = mix(0.9, 0.12, moja);
	SPECULAR = mix(0.5, 0.9, moja);
}
