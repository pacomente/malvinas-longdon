shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, shadows_disabled;
// El acrílico de la cabina: de frente se ve al piloto y de costado refleja el cielo.
uniform vec3 tinte : source_color = vec3(0.10, 0.14, 0.14);
/// Cuánto se ve el vidrio mirado de frente.
uniform float turbio = 0.13;

void fragment() {
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = tinte;
	METALLIC = 0.0;
	SPECULAR = 0.75;
	ROUGHNESS = 0.05;
	ALPHA = mix(turbio, 0.80, borde);
}
