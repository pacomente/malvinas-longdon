shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
// De lejos y a contraluz un hombre es una mancha oscura: apaga los brillos y las arrugas, que lo confundían con las piedras mojadas.

uniform vec3 color : source_color = vec3(0.035, 0.042, 0.055);
uniform float cuanto = 0.8;

void fragment() {
	ALBEDO = color;
	ALPHA = cuanto * smoothstep(5.0, 16.0, length(VERTEX));
}
