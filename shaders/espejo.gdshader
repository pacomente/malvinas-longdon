shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// Los espejos de la cúpula: lo que queda atrás, con el horizonte que se inclina con el avión, la cola y, si está tocado, el humo.
uniform vec3 arriba_lejos : source_color = vec3(0.62, 0.72, 0.82);
uniform vec3 arriba : source_color = vec3(0.25, 0.42, 0.68);
uniform vec3 suelo_a : source_color = vec3(0.16, 0.17, 0.08);
uniform vec3 suelo_b : source_color = vec3(0.34, 0.26, 0.13);
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
/// 1 sobre el mar.
uniform float mar = 0.0;
uniform float dano = 0.0;
uniform float alto = 60.0;
uniform float corrido = 0.0;
/// La base del avión en el mundo.
uniform mat3 avion = mat3(1.0);
uniform float lado = 1.0;
varying vec2 q;

void vertex() {
	q = UV - 0.5;
}

void fragment() {
	// Hacia atrás y un poco afuera; en el espejo la derecha y la izquierda se cruzan
	vec2 r = vec2(q.x * 0.85 + lado * 0.16, -q.y * 0.42 + 0.03);
	vec3 local = normalize(vec3(r.x, r.y, 1.0));
	vec3 d = normalize(avion * local);
	vec3 cielo = mix(arriba_lejos, arriba, smoothstep(0.0, 0.5, d.y));
	float n = texture(ruido, d.xz / max(d.y + 0.12, 0.05) * 0.05 + corrido * 0.00002).r;
	cielo = mix(cielo, vec3(0.86, 0.88, 0.90), smoothstep(0.46, 0.66, n) * smoothstep(0.0, 0.10, d.y) * 0.8);
	vec2 p = d.xz / max(-d.y, 0.004) * alto;
	float k = texture(ruido, (p + vec2(0.0, corrido)) * 0.004).r * 0.6 + texture(ruido, (p + vec2(0.0, corrido)) * 0.03).r * 0.4;
	vec3 abajo = mix(mix(suelo_a, suelo_b, smoothstep(0.35, 0.65, k)), mix(vec3(0.02, 0.06, 0.10), vec3(0.16, 0.25, 0.32), smoothstep(0.42, 0.7, k)), mar);
	abajo = mix(arriba_lejos * 0.8, abajo, smoothstep(0.0, 0.12, -d.y));
	vec3 c = mix(abajo, cielo, smoothstep(-0.004, 0.004, d.y - 0.03 * (texture(ruido, vec2(atan(d.x, d.z) * 0.6, 0.2)).r - 0.35) * (1.0 - mar)));
	// El humo propio
	float h = texture(ruido, vec2(local.x * 3.0, local.y * 2.0 - TIME * 0.9)).r;
	c = mix(c, vec3(0.05), smoothstep(0.25, 0.03, abs(local.x - lado * 0.02)) * smoothstep(0.30, 0.62, h) * clamp(dano * 1.6, 0.0, 0.92));
	// La cola: el timón parado y el lomo
	float timon = step(abs(local.x + lado * 0.02), 0.010) * step(local.y, 0.16) * step(-0.12, local.y);
	float lomo = smoothstep(0.012, 0.0, local.y + 0.115 + abs(local.x) * 0.55);
	c = mix(c, vec3(0.085, 0.095, 0.055), max(timon, lomo));
	// Vidrio viejo: borde oscuro, puntos y una veladura
	float b = max(abs(q.x), abs(q.y));
	c *= 1.0 - smoothstep(0.44, 0.5, b) * 0.7;
	c = mix(c, vec3(0.6), smoothstep(0.62, 0.72, texture(ruido, q * 2.3).r) * 0.16);
	ALBEDO = c * 0.82;
}
