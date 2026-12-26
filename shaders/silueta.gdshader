shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// Un borde de luz fría alrededor del cuerpo: de noche separa la silueta del fondo.

uniform vec3 color : source_color = vec3(0.55, 0.68, 0.9);
uniform float fuerza = 0.12;

void fragment() {
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.7);
	// De lejos un poco más, que es donde cuesta verlos
	float lejos = smoothstep(12.0, 42.0, length(VERTEX));
	ALBEDO = color * (borde * mix(0.35, 1.0, lejos) + 0.05 * lejos) * fuerza;
}
