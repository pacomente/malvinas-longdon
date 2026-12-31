shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// La mira: un círculo de luz que se ve en el vidrio pero está enfocado en el infinito, así que no se corre al mover la cabeza.
uniform vec4 color : source_color = vec4(1.0, 0.45, 0.10, 1.0);
/// A cuántos radianes hacia abajo apunta: donde van a caer las bombas.
uniform float baja = 0.035;
varying vec3 dir;

void vertex() {
	dir = VERTEX;
}

void fragment() {
	// La mirada, en los ejes del avión
	vec3 d = normalize((inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	vec2 p = vec2(d.x, d.y) / max(-d.z, 0.01) + vec2(0.0, baja);
	float r = length(p);
	float w = fwidth(r) * 1.1;
	float a = atan(p.y, p.x);
	float grande = smoothstep(w * 1.6, 0.0, abs(r - 0.062)) * step(0.16, fract(a / TAU * 12.0 + 0.08));
	float punto = smoothstep(0.0036 + w, 0.0036, r);
	float cruz = smoothstep(w * 1.3, 0.0, min(abs(p.x), abs(p.y))) * step(0.020, r) * step(r, 0.036);
	float hay = max(max(grande, punto), cruz);
	ALBEDO = color.rgb * hay * 2.6 + vec3(0.004, 0.007, 0.006);
}
