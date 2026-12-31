shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// La cortina de lluvia que cuelga de una nube, a kilómetros.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 tono : source_color = vec3(0.30, 0.36, 0.42);
uniform float tapa = 0.62;

void fragment() {
	vec2 q = UV;
	q.x += (1.0 - q.y) * 0.05;
	float hebras = texture(ruido, vec2(q.x * 0.55, q.y * 0.05 - TIME * 0.006)).r * 0.6 + texture(ruido, vec2(q.x * 1.5, q.y * 0.07 - TIME * 0.012)).r * 0.4;
	float ancho = smoothstep(0.02, 0.45, q.x) * smoothstep(0.98, 0.55, q.x);
	ALBEDO = tono;
	ALPHA = clamp(ancho * (0.45 + 0.75 * smoothstep(0.25, 0.75, hebras)) * mix(1.0, 0.80, q.y) * smoothstep(0.0, 0.65, q.y) * tapa, 0.0, 1.0);
}
