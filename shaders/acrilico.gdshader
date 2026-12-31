shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded, fog_disabled;
// El acrílico de la cabina visto de adentro: rayas finas que prende el sol, polvo pegado y un reflejo del interior.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 hacia_el_sol = vec3(0.0, 0.5, -1.0);
/// Cuánto le pegaron, de 0 a 1: aparecen impactos con rajaduras.
uniform float dano = 0.0;
varying vec3 p;

float raya(vec2 q, float gira) {
	vec2 r = mat2(vec2(cos(gira), sin(gira)), vec2(-sin(gira), cos(gira))) * q;
	float n = texture(ruido, vec2(r.x * 0.32, r.y * 7.0) + gira).r;
	return smoothstep(0.70, 0.80, n);
}

float azar(float x) {
	return fract(sin(x * 91.3) * 4375.5);
}

/// Un impacto: el agujero, el blanco molido alrededor y las rajaduras que salen para todos lados.
float impacto(vec2 d, float cual, float mide) {
	float r = length(d) / mide;
	float a = atan(d.y, d.x) + (texture(ruido, d * 2.3 + cual).r - 0.5) * 0.10;
	float gajo = a / 6.2832 * 13.0;
	float i = floor(gajo);
	float largo = 0.35 + 0.75 * azar(i + cual * 7.0);
	// El ancho de la rajadura en ángulo: la misma finura cerca y lejos del centro
	float fina = (0.0024 + 0.0055 * max(0.0, largo - r)) / max(r, 0.05) * 13.0 / 6.2832;
	float raya = smoothstep(fina * 1.8, fina * 0.4, abs(fract(gajo) - 0.5 + (texture(ruido, d * 7.0).r - 0.5) * 0.04)) * step(r, largo);
	float arcos = smoothstep(0.012, 0.0, abs(r - (0.19 + 0.16 * azar(i + cual)))) * step(0.45, azar(i * 5.0 + cual)) + smoothstep(0.010, 0.0, abs(r - (0.42 + 0.22 * azar(i * 3.0 + cual)))) * step(0.62, azar(i * 9.0 + cual)) * 0.7;
	float molido = smoothstep(0.17, 0.05, r) * (0.55 + 0.45 * texture(ruido, d * 60.0).r);
	return clamp(raya * (1.0 - r * 0.6) + arcos * 0.8 * step(r, largo) + molido, 0.0, 1.0);
}

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec3 mira = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	float sol = max(dot(mira, normalize(hacia_el_sol)), 0.0);
	vec2 q = vec2(atan(p.x, p.y + 0.4) * 1.3, p.z);
	float rayas = raya(q, 0.4) + raya(q, 1.9) * 0.8 + raya(q, 2.7) * 0.6;
	float polvo = smoothstep(0.52, 0.74, texture(ruido, q * 0.9).r) * 0.5 + smoothstep(0.62, 0.70, texture(ruido, q * 4.3).r) * 0.3;
	float prende = pow(sol, 6.0) * 0.55 + pow(sol, 60.0) * 1.6 + 0.020;
	float canto = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 4.0);
	ALBEDO = mix(vec3(1.0, 0.95, 0.86), vec3(0.75, 0.86, 0.92), clamp(canto, 0.0, 1.0));
	float roto = 0.0;
	roto = max(roto, impacto(q - vec2(-0.78, -0.62), 1.0, 0.34) * step(0.08, dano));
	roto = max(roto, impacto(q - vec2(0.62, -0.78), 2.0, 0.42) * step(0.28, dano));
	roto = max(roto, impacto(q - vec2(0.12, -0.52), 3.0, 0.26) * step(0.48, dano));
	roto = max(roto, impacto(q - vec2(-0.34, -0.85), 4.0, 0.46) * step(0.68, dano));
	ALBEDO = mix(ALBEDO, vec3(0.86, 0.92, 0.95) * (0.55 + 0.9 * pow(sol, 3.0)), step(0.05, roto));
	ALPHA = clamp((rayas * 0.17 + polvo * 0.26 + 0.05) * prende + canto * 0.10, 0.0, 0.6);
	ALPHA = max(ALPHA, roto * 0.72);
}
