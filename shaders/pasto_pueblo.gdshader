shader_type spatial;
// Pasto corto de otoño, amarillento y húmedo, en manchas.
uniform sampler2D tupido : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ralo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D manchas : filter_linear_mipmap, repeat_enable;
uniform vec3 tinte = vec3(1.0);
// 0 sin nieve, 1 todo blanco
uniform float nieve = 0.0;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	float n = texture(manchas, p * 0.017).r;
	vec3 a = mix(texture(tupido, p * 0.5).rgb, texture(tupido, p.yx * 0.12).rgb, 0.4) * vec3(0.62, 0.72, 0.55);
	vec3 b = mix(texture(ralo, p * 0.45).rgb, texture(ralo, p.yx * 0.1).rgb, 0.4) * vec3(1.25, 1.15, 1.05);
	ALBEDO = mix(a, b, smoothstep(0.35, 0.65, n)) * (0.7 + 0.5 * texture(manchas, p * 0.005).r) * tinte;
	ALBEDO = mix(ALBEDO, vec3(0.72, 0.74, 0.78), smoothstep(1.0 - nieve, 1.25 - nieve, 0.35 * n + 0.65 * texture(manchas, p * 0.21).r + 0.12) * step(0.001, nieve));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
