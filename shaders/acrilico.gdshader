shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded, fog_disabled;
// El acrílico de la cabina visto de adentro: rayas finas que prende el sol, polvo pegado y un reflejo del interior.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 hacia_el_sol = vec3(0.0, 0.5, -1.0);
varying vec3 p;

float raya(vec2 q, float gira) {
	vec2 r = mat2(vec2(cos(gira), sin(gira)), vec2(-sin(gira), cos(gira))) * q;
	float n = texture(ruido, vec2(r.x * 0.32, r.y * 7.0) + gira).r;
	return smoothstep(0.70, 0.80, n);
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
	ALPHA = clamp((rayas * 0.17 + polvo * 0.26 + 0.05) * prende + canto * 0.10, 0.0, 0.6);
}
