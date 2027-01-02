shader_type spatial;
// La pintura de los buques, las lanchas y el helicóptero de San Carlos: chapas soldadas, óxido que chorrea desde la borda y desde cada agujero,
// sal, mugre y la línea de flotación. Un solo color por material: lo que da la textura sale de acá. En el modelo la proa mira a +X.
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tono : source_color = vec4(0.5);
uniform float oxido = 1.0;
/// Alto de la línea de flotación pintada, en metros. Negativo: no lleva.
uniform float flota = -100.0;
/// Cuánto mide cada chapa.
uniform vec2 chapa = vec2(6.0, 2.2);
uniform float aspero = 0.62;
uniform float mugre = 1.0;

varying vec3 p;
varying vec3 nm;

float azar(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() { p = VERTEX; nm = NORMAL; }

void fragment() {
	vec3 a = abs(normalize(nm));
	bool plana = a.y > 0.72;
	bool frente = !plana && a.x > a.z;
	vec2 q = plana ? p.xz : frente ? p.zy : p.xy;
	float cerca = 1.0 - smoothstep(0.06, 0.5, fwidth(q.x) + fwidth(q.y));
	vec3 c = tono.rgb;
	float fila = floor(q.y / chapa.y);
	vec2 cual = vec2(floor(q.x / chapa.x + fila * 0.37), fila);
	c *= 1.0 + (azar(cual) - 0.5) * 0.13;
	// La soldadura, apenas hundida
	vec2 b = vec2(fract(q.x / chapa.x + fila * 0.37) * chapa.x, fract(q.y / chapa.y) * chapa.y);
	float raya = min(min(b.x, chapa.x - b.x), min(b.y, chapa.y - b.y));
	c *= 1.0 - 0.30 * smoothstep(0.035, 0.010, raya) * cerca;
	float grande = texture(ruido, q * 0.021).r;
	float medio = texture(ruido, q * 0.13 + 0.3).r;
	float fino = texture(ruido, q * 0.9).r;
	// Óxido: hilos angostos que caen
	float hilo = texture(ruido, vec2(q.x * 0.31, q.y * 0.012 + 0.2)).r * 0.55 + texture(ruido, vec2(q.x * 1.3, q.y * 0.035)).r * 0.45;
	float corre = plana ? 0.0 : smoothstep(0.555, 0.68, hilo) * smoothstep(0.34, 0.56, grande);
	float pica = smoothstep(0.63, 0.72, medio * 0.6 + fino * 0.4);
	float ox = clamp(corre * 0.85 + pica * 0.55, 0.0, 1.0) * oxido;
	c = mix(c, mix(vec3(0.20, 0.075, 0.028), vec3(0.36, 0.17, 0.075), fino), ox * 0.8);
	// Mugre y sal
	c *= mix(1.0, 0.72, smoothstep(0.48, 0.68, medio) * 0.7 * mugre);
	c = mix(c, vec3(0.62, 0.64, 0.62), (plana ? 0.05 : 0.16) * smoothstep(0.50, 0.66, hilo * 0.5 + fino * 0.5) * oxido);
	if (flota > -50.0) {
		float linea = p.y + (medio - 0.5) * 0.25;
		c = mix(vec3(0.016, 0.017, 0.018), c, smoothstep(flota - 0.03, flota + 0.03, p.y));
		c = mix(vec3(0.15, 0.022, 0.018), c, smoothstep(-0.7, -0.6, p.y));
		// Verdín y espuma seca donde moja
		c = mix(c, vec3(0.10, 0.13, 0.085), smoothstep(flota + 0.9, flota - 0.2, linea) * 0.55);
	}
	ALBEDO = c;
	ROUGHNESS = clamp(aspero + ox * 0.3 + (fino - 0.5) * 0.25, 0.2, 1.0);
	SPECULAR = 0.35;
	AO = mix(1.0, 0.75, smoothstep(0.52, 0.66, medio));
}
