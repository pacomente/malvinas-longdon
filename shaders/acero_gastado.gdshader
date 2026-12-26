shader_type spatial;
render_mode specular_schlick_ggx;
// Acero pavonado con uso: en los cantos se fue el negro y asoma el metal, y en lo plano hay marcas de aceite, dedos y tierra.
// Los cantos se encuentran solos, por lo rápido que gira la superficie ahí.

uniform vec3 pavonado : source_color = vec3(0.036, 0.037, 0.040);
uniform vec3 pelado : source_color = vec3(0.34, 0.33, 0.31);
uniform vec3 tierra : source_color = vec3(0.13, 0.10, 0.07);
uniform float metal : hint_range(0.0, 1.0) = 0.85;
uniform float lustre : hint_range(0.0, 1.0) = 0.38;
uniform float gasto : hint_range(0.0, 1.0) = 0.75;
uniform sampler2D ruido : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 lugar;
varying vec3 hacia;

void vertex() {
	lugar = VERTEX;
	hacia = NORMAL;
}

float marcas(vec3 p, vec3 n) {
	vec3 k = pow(abs(n), vec3(4.0));
	k /= k.x + k.y + k.z;
	return texture(ruido, p.yz).r * k.x + texture(ruido, p.xz).r * k.y + texture(ruido, p.xy).r * k.z;
}

void fragment() {
	vec3 n = normalize(hacia);
	float grueso = marcas(lugar * 4.0, n);
	float fino = marcas(lugar * vec3(26.0, 26.0, 7.0), n);
	float gira = length(fwidth(n)) / max(length(fwidth(lugar)), 0.00002);
	float canto = smoothstep(90.0, 420.0, gira);
	float ido = smoothstep(0.42, 0.78, canto * gasto + (fino - 0.5) * 0.7);
	// Rayones sueltos en lo plano
	ido = max(ido, smoothstep(0.70, 0.80, fino) * smoothstep(0.5, 0.7, grueso) * 0.55 * gasto);
	float sucio = smoothstep(0.55, 0.85, grueso) * (1.0 - ido) * 0.22;
	ALBEDO = mix(mix(pavonado * mix(0.9, 1.15, grueso), pelado, ido), tierra, sucio);
	METALLIC = mix(mix(metal, 1.0, ido), 0.0, sucio);
	ROUGHNESS = clamp(mix(lustre + (grueso - 0.5) * 0.35 + (fino - 0.5) * 0.12, 0.30, ido * 0.6) + sucio * 0.4, 0.12, 1.0);
	SPECULAR = 0.5;
}
