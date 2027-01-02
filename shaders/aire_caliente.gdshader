shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// El aire que sale de la tobera: tiembla y deforma lo que hay atrás.
uniform sampler2D pantalla : hint_screen_texture, filter_linear;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 q = UV * vec2(1.4, 0.5) - vec2(0.0, TIME * 2.6);
	vec2 n = vec2(texture(ruido, q).r, texture(ruido, q + 0.43).r) - 0.5;
	float borde = smoothstep(0.5, 0.15, abs(UV.x - 0.5)) * smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.35, UV.y);
	ALBEDO = texture(pantalla, SCREEN_UV + n * 0.030 * borde).rgb;
	ALPHA = borde;
}
