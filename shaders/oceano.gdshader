shader_type spatial;
// El Atlántico Sur visto de muy bajo: olas grandes de verdad y, encima, las chicas y la espuma que arranca el viento.
uniform sampler2D olas : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 avance = vec3(0.0);
uniform float alto = 1.0;
uniform vec3 agua : source_color = vec3(0.030, 0.105, 0.150);
uniform vec3 claro : source_color = vec3(0.080, 0.290, 0.310);
uniform vec3 espuma : source_color = vec3(0.72, 0.76, 0.77);

/// Un buque que navega: dónde está (x, z), hacia dónde apunta la proa y cuánta estela deja. 0 = no hay buque.
uniform vec2 buque = vec2(0.0);
uniform vec2 proa = vec2(0.0, -1.0);
uniform float estela = 0.0;
/// Hacia dónde está el sol y de qué color viene.
uniform vec3 sol = vec3(0.0, 0.5, -1.0);
uniform vec3 sol_color : source_color = vec3(1.0, 0.95, 0.88);
uniform float brillo = 1.0;

varying vec2 punto;
varying vec2 suelto;
varying float cresta;
varying float cerca;

// Dirección (x, z), largo de ola y altura
const vec4 OLAS[6] = { vec4(0.86, 0.50, 118.0, 1.45), vec4(0.97, -0.24, 71.0, 0.90), vec4(0.62, 0.78, 43.0, 0.52), vec4(0.99, 0.10, 27.0, 0.30), vec4(0.45, 0.89, 17.0, 0.17), vec4(0.80, -0.60, 12.0, 0.10) };

void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	punto = m.xz + avance.xz;
	suelto = m.xz;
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
	float hasta = distance(suelto, CAMERA_POSITION_WORLD.xz);
	float alado = 1.0 - smoothstep(40.0, 420.0, hasta);
	vec3 a = texture(olas, p * 0.071 + TIME * vec2(0.030, 0.012)).rgb;
	vec3 b = texture(olas, p.yx * 0.019 - TIME * vec2(0.008, 0.014)).rgb;
	vec3 c = texture(olas, p * 0.0041 + TIME * vec2(0.0012, 0.0006)).rgb;
	vec3 chica = texture(olas, p * 0.23 - TIME * vec2(0.05, 0.02)).rgb;
	NORMAL_MAP = mix(a * 0.36 + b * 0.36 + c * 0.28, a * 0.34 + b * 0.24 + c * 0.14 + chica * 0.28, alado);
	NORMAL_MAP_DEPTH = 1.45;
	// La espuma: rota en las crestas, y en hilos largos que estira el viento
	float grande = texture(ruido, p * 0.0023).r;
	// Dos medidas que no coinciden, y una girada: de arriba no se ve ninguna trama
	vec2 pg = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p;
	float de_arriba = smoothstep(90.0, 420.0, CAMERA_POSITION_WORLD.y + avance.y);
	float media = mix(texture(ruido, p * vec2(0.012, 0.030)).r, texture(ruido, pg * vec2(0.0083, 0.0191)).r, 0.5);
	media = 0.5 + (media - 0.5) * 1.35;
	float fina = texture(ruido, p * vec2(0.061, 0.11)).r;
	float encaje = texture(ruido, p * 0.21 + a.xy * 0.05).r * 0.55 + texture(ruido, p * 0.53).r * 0.45;
	float rompe = smoothstep(0.60, 0.86, media * 0.6 + fina * 0.4 + cresta * 0.085 + (grande - 0.5) * 0.40 + (texture(ruido, pg * 0.00071).r - 0.5) * 0.5 * de_arriba - 0.05 * de_arriba);
	// De cerca se ve que está hecha de burbujas y agujeros
	float calada = smoothstep(0.62 - rompe * 0.50, 0.80 - rompe * 0.42, encaje);
	float e = mix(rompe, rompe * calada * 1.25, alado);
	float hilos = smoothstep(0.66, 0.80, texture(ruido, vec2(dot(p, vec2(0.86, 0.50)) * 0.006, dot(p, vec2(-0.50, 0.86)) * 0.11)).r) * smoothstep(0.35, 0.65, grande);
	e = clamp(max(e, hilos * 0.42 * mix(0.6, calada, alado)), 0.0, 1.0);
	e *= mix(0.55, 1.0, cerca);
	if (estela > 0.0) {
		// Medio largo del buque: 62 m. Medio ancho: 7 m
		vec2 d = suelto - buque;
		float atras = 62.0 - dot(d, proa);
		float lado = abs(dot(d, vec2(-proa.y, proa.x)));
		float roto = texture(ruido, p * 0.045).r * 0.6 + texture(ruido, p * 0.17).r * 0.4;
		// La que levanta la proa y se abre
		float bigote = smoothstep(4.0 + atras * 0.03, 0.0, abs(lado - 1.5 - atras * 0.26)) * smoothstep(-2.0, 6.0, atras) * exp(-max(atras, 0.0) / 95.0);
		// La que corre pegada al casco
		float casco = 7.6 * smoothstep(-4.0, 46.0, atras);
		float pegada = smoothstep(4.5, 0.0, abs(lado - casco - 0.8)) * smoothstep(-3.0, 4.0, atras) * smoothstep(150.0, 118.0, atras) * 0.8;
		// La que revuelven las hélices
		float helices = smoothstep(6.0 + atras * 0.022, 2.0, lado) * smoothstep(112.0, 126.0, atras) * exp(-max(atras - 120.0, 0.0) / 420.0);
		float blanca = max(max(bigote * 1.1, pegada), helices) * estela;
		e = max(e * (1.0 - helices * 0.4 * estela), smoothstep(0.42, 0.86, blanca * 0.62 + roto * 0.62 * step(0.01, blanca)));
	}
	// En lo alto de la ola el agua es fina y deja pasar la luz
	float fino = smoothstep(0.2, 2.9, cresta);
	vec3 mira = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	float contra = pow(max(dot(normalize(vec3(mira.x, 0.0, mira.z)), normalize(vec3(sol.x, 0.0, sol.z))), 0.0), 2.0);
	vec3 cuerpo = mix(agua, claro, fino * 0.75);
	ALBEDO = mix(cuerpo, espuma, e * 0.88);
	// Manchones de sol y de sombra de nube
	float sombra = smoothstep(0.40, 0.60, texture(ruido, p * 0.00011).r);
	EMISSION = claro * sol_color * fino * fino * (0.10 + 0.40 * contra) * (1.0 - e) * mix(0.3, 1.0, sombra) * cerca * brillo;
	ALBEDO *= mix(0.60, 1.20, sombra);
	ALBEDO *= mix(1.0, 1.15, sombra);
	SPECULAR = mix(0.34, 0.66, sombra);
	ROUGHNESS = mix(mix(0.27, 0.13, cerca), 0.85, e);
}
