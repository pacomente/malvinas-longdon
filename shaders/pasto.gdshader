shader_type spatial;
// Terreno del campo de tiro: pasto tupido y pasto ralo mezclados en manchas, más gastado donde se camina y tierra en el espaldón.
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
	float gastado = smoothstep(7.0, 2.5, length(vec2(p.x * 0.8, p.y + 0.5) - vec2(0.0, clamp(p.y, -14.0, 0.0))) + (n - 0.5) * 6.0);
	float tierra = smoothstep(-107.0, -111.0, p.y + (n - 0.5) * 5.0) * smoothstep(14.0, 9.0, abs(p.x) + (n - 0.5) * 6.0);
	float k = clamp(max(smoothstep(0.42, 0.62, n), max(gastado, tierra)), 0.0, 1.0);
	// Dos escalas, para que no se note la repetición
	vec3 a = mix(texture(tupido, p * 0.55).rgb, texture(tupido, p.yx * 0.13).rgb, 0.4);
	vec3 b = mix(texture(ralo, p * 0.5).rgb, texture(ralo, p.yx * 0.11).rgb, 0.4);
	vec3 color = mix(a * vec3(0.36, 0.56, 0.42), b * vec3(1.05, 1.55, 2.0), k);
	color = mix(color, vec3(0.085, 0.062, 0.040) * (0.7 + b.g * 1.6), max(tierra, gastado * 0.6));
	ALBEDO = color * (0.75 + 0.5 * texture(manchas, p * 0.006).r);
	NORMAL_MAP = mix(texture(tupido_normal, p * 0.55).rgb, texture(ralo_normal, p * 0.5).rgb, k);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = 0.97;
	SPECULAR = 0.15;
}
