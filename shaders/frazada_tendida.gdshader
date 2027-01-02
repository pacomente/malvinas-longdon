shader_type spatial;
render_mode cull_disabled;
// Una frazada colgada de una soga: arriba está quieta, abajo la levanta el viento.
uniform sampler2D tela : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

float sale(vec2 u, float t) {
	float suelto = u.y * u.y;
	float rafaga = 0.55 + 0.45 * sin(t * 0.9 + sin(t * 0.41) * 2.0);
	return suelto * (0.30 * rafaga + sin(u.x * 5.0 - t * 4.2) * 0.07 + sin(u.x * 11.0 + u.y * 4.0 - t * 7.3) * 0.03) + sin(u.x * 24.0) * 0.012;
}

void vertex() {
	float s = sale(UV, TIME);
	VERTEX.z += s;
	VERTEX.y += abs(s) * 0.35 * UV.y;
	vec2 e = vec2(0.01, 0.0);
	NORMAL = normalize(vec3(-(sale(UV + e.xy, TIME) - s) / 0.012, (sale(UV + e.yx, TIME) - s) / 0.012, 1.0));
}

void fragment() {
	ALBEDO = texture(tela, UV * vec2(1.3, 1.2)).rgb * 0.95;
	ROUGHNESS = 0.95;
	// El sol de atrás la atraviesa
	BACKLIGHT = ALBEDO * 0.45;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
