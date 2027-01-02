shader_type spatial;
render_mode cull_disabled;
// El poncho atado entre las piedras que hace de techo: cuelga en el medio, el viento lo infla de a ráfagas y tiene los bordes sueltos.
uniform sampler2D tela : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trama : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cuelga = 0.16;
uniform float viento = 1.0;
uniform float trasluz = 1.0;
varying vec3 lugar;

float alto(vec2 u, float t) {
	vec2 c = u * 2.0 - 1.0;
	float suelto = (1.0 - c.x * c.x) * (1.0 - c.y * c.y);
	float borde = (1.0 - c.x * c.x * c.y * c.y);
	float rafaga = 0.45 + 0.55 * sin(t * 0.83 + sin(t * 0.37) * 2.0);
	float ola = sin(u.x * 9.0 - t * 6.1) * 0.022 + sin(u.y * 7.0 + u.x * 4.0 - t * 8.7) * 0.015 + sin((u.x + u.y) * 21.0 - t * 15.0) * 0.004;
	float arrugas = sin(c.x * c.y * 9.0 + c.x * 5.0) * 0.012;
	return -cuelga * suelto + (rafaga * 0.075 * suelto + ola * borde * (0.4 + rafaga)) * viento + arrugas;
}

void vertex() {
	float t = TIME;
	VERTEX.y += alto(UV, t);
	vec2 e = vec2(0.01, 0.0);
	float dx = alto(UV + e.xy, t) - alto(UV - e.xy, t);
	float dz = alto(UV + e.yx, t) - alto(UV - e.yx, t);
	NORMAL = normalize(vec3(-dx / 0.052, 1.0, -dz / 0.044));
	lugar = VERTEX;
}

void fragment() {
	vec3 c = texture(tela, UV * 2.3).rgb;
	// Mojado: más oscuro donde junta agua
	float agua = smoothstep(0.25, 0.75, texture(tela, UV * 0.7).g * 2.0);
	ALBEDO = c * vec3(0.50, 0.52, 0.40) * mix(0.75, 0.5, agua);
	NORMAL_MAP = texture(trama, UV * 6.0).rgb;
	NORMAL_MAP_DEPTH = 0.5;
	ROUGHNESS = mix(0.85, 0.5, agua);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// La luz de las brasas y la de afuera lo atraviesan un poco
	BACKLIGHT = vec3(0.10, 0.085, 0.05) * trasluz;
}
