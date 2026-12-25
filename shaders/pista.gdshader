shader_type spatial;
// Terreno de la pista de entrenamiento. El color de vértice dice dónde hay tierra pisada (rojo) y dónde barro (verde).
uniform sampler2D tupido : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ralo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tupido_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ralo_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D manchas : filter_linear_mipmap, repeat_enable;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	float n = texture(manchas, p * 0.021).r;
	float fino = texture(manchas, p * 0.19).r;
	float tierra = smoothstep(0.25, 0.75, COLOR.r + (fino - 0.5) * 0.7);
	float barro = smoothstep(0.3, 0.8, COLOR.g + (fino - 0.5) * 0.5);
	float k = max(smoothstep(0.42, 0.62, n), tierra);
	// Dos escalas, para que no se note la repetición
	vec3 a = mix(texture(tupido, p * 0.55).rgb, texture(tupido, p.yx * 0.13).rgb, 0.4);
	vec3 b = mix(texture(ralo, p * 0.5).rgb, texture(ralo, p.yx * 0.11).rgb, 0.4);
	vec3 color = mix(a * vec3(0.36, 0.56, 0.42), b * vec3(1.05, 1.55, 2.0), k);
	color = mix(color, vec3(0.120, 0.088, 0.058) * (0.55 + b.g * 2.4 + (fino - 0.5) * 0.5), tierra * 0.85);
	color = mix(color, vec3(0.050, 0.036, 0.024) * (0.7 + b.g * 1.4), barro);
	// Charcos donde el barro está más bajo
	float charco = barro * smoothstep(0.50, 0.60, texture(manchas, p * 0.11 + 0.3).r);
	ALBEDO = mix(color * (0.75 + 0.5 * texture(manchas, p * 0.006).r), vec3(0.022, 0.018, 0.013), charco * 0.8);
	NORMAL_MAP = mix(texture(tupido_normal, p * 0.55).rgb, texture(ralo_normal, p * 0.5).rgb, k);
	NORMAL_MAP_DEPTH = mix(1.0, 0.05, charco) + tierra * 0.5 * (1.0 - charco);
	ROUGHNESS = mix(mix(0.97, 0.55, barro), 0.07, charco);
	SPECULAR = mix(0.15, 0.5, barro);
}
