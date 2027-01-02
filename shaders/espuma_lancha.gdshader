shader_type spatial;
// La espuma que dejan las lanchas: manchones que se corren para atrás y se deshacen hacia los bordes.
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float corre = 0.35;

void fragment() {
	float g = texture(ruido, UV * vec2(0.9, 0.5) - vec2(TIME * corre * 0.25, 0.0)).r;
	float f = texture(ruido, UV * vec2(3.1, 1.7) - vec2(TIME * corre * 0.8, 0.13)).r;
	float hay = COLOR.a * 1.25 - 0.55 + (g - 0.5) * 1.1 + (f - 0.5) * 1.3;
	ALBEDO = vec3(0.80, 0.86, 0.88);
	ROUGHNESS = 0.9;
	ALPHA = smoothstep(0.0, 0.42, hay) * 0.72 * smoothstep(0.0, 0.3, COLOR.a);
}
