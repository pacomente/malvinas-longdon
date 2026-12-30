shader_type spatial;
// El Atlántico Sur visto de muy bajo: olas grandes de verdad y, encima, las chicas y la espuma que arranca el viento.
uniform sampler2D olas : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 avance = vec3(0.0);
uniform float alto = 1.0;
uniform vec3 agua : source_color = vec3(0.030, 0.105, 0.150);
uniform vec3 claro : source_color = vec3(0.080, 0.290, 0.310);
uniform vec3 espuma : source_color = vec3(0.72, 0.76, 0.77);

varying vec2 punto;
varying float cresta;
varying float cerca;

// Dirección (x, z), largo de ola y altura
const vec4 OLAS[6] = { vec4(0.86, 0.50, 118.0, 1.45), vec4(0.97, -0.24, 71.0, 0.90), vec4(0.62, 0.78, 43.0, 0.52), vec4(0.99, 0.10, 27.0, 0.30), vec4(0.45, 0.89, 17.0, 0.17), vec4(0.80, -0.60, 12.0, 0.10) };

void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	punto = m.xz + avance.xz;
	cerca = 1.0 - smoothstep(500.0, 2600.0, distance(m.xz, CAMERA_POSITION_WORLD.xz));
	vec3 corre = vec3(0.0);
	vec3 n = vec3(0.0, 1.0, 0.0);
	for (int i = 0; i < 6; i++) {
		float k = TAU / OLAS[i].z;
		float f = k * dot(OLAS[i].xy, punto) - sqrt(9.8 * k) * TIME;
		float a = OLAS[i].w * alto * cerca;
		corre += vec3(OLAS[i].x * a * 0.8 * cos(f), a * sin(f), OLAS[i].y * a * 0.8 * cos(f));
		n.xz -= OLAS[i].xy * k * a * cos(f);
	}
	cresta = corre.y;
	VERTEX += corre;
	NORMAL = normalize(n);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
}

void fragment() {
	vec2 p = punto;
	vec3 a = texture(olas, p * 0.071 + TIME * vec2(0.030, 0.012)).rgb;
	vec3 b = texture(olas, p.yx * 0.019 - TIME * vec2(0.008, 0.014)).rgb;
	vec3 c = texture(olas, p * 0.0041 + TIME * vec2(0.0012, 0.0006)).rgb;
	NORMAL_MAP = a * 0.36 + b * 0.36 + c * 0.28;
	NORMAL_MAP_DEPTH = 1.25;
	// La espuma: en las crestas y estirada por el viento
	float veta = texture(ruido, p * vec2(0.012, 0.030)).r * 0.6 + texture(ruido, p * vec2(0.061, 0.11)).r * 0.4;
	float grande = texture(ruido, p * 0.0023).r;
	float e = smoothstep(0.60, 0.80, veta + cresta * 0.075 + (grande - 0.5) * 0.35);
	e *= mix(0.55, 1.0, cerca);
	ALBEDO = mix(mix(agua, claro, smoothstep(-0.5, 2.6, cresta) * 0.8), espuma, e * 0.8);
	// Manchones de sol y de sombra de nube
	float sombra = smoothstep(0.42, 0.60, texture(ruido, p * 0.00011).r);
	ALBEDO *= mix(0.55, 1.15, sombra);
	SPECULAR = mix(0.30, 0.5, sombra);
	ROUGHNESS = mix(mix(0.30, 0.17, cerca), 0.85, e);
}
