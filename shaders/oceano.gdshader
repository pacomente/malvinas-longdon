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
/// Medio largo y medio ancho del buque.
uniform vec2 buque_mide = vec2(62.0, 7.0);
/// Hacia dónde está el sol y de qué color viene.
uniform vec3 sol = vec3(0.0, 0.5, -1.0);
uniform vec3 sol_color : source_color = vec3(1.0, 0.95, 0.88);
uniform float brillo = 1.0;
/// Lo que pasa a ras y deja un camino blanco: lugar (x, z), rumbo y cuánto. Ver scripts/surcos.gd.
uniform vec4 surcos[3];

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

// Las olas chicas, que solo están en la luz: dirección y largo
const vec3 CHICAS[9] = { vec3(0.93, 0.36, 9.3), vec3(0.55, 0.83, 7.1), vec3(0.99, -0.12, 5.7), vec3(0.72, -0.69, 4.3), vec3(0.80, 0.60, 3.4), vec3(0.35, 0.94, 2.6), vec3(0.97, 0.24, 2.0), vec3(0.88, -0.47, 1.5), vec3(0.62, 0.78, 1.1) };

/// Hilos y agujeros, como queda la espuma cuando se deshace. 1 = hilo.
float encaje(vec2 q) {
	float n = texture(ruido, q).r;
	return 1.0 - smoothstep(0.0, 0.085, abs(n - 0.5));
}

void fragment() {
	vec2 p = punto;
	float hasta = distance(suelto, CAMERA_POSITION_WORLD.xz);
	float alado = 1.0 - smoothstep(60.0, 520.0, hasta);
	vec2 a = texture(olas, p * 0.071 + TIME * vec2(0.030, 0.012)).rg * 2.0 - 1.0;
	vec2 b = texture(olas, p.yx * 0.019 - TIME * vec2(0.008, 0.014)).rg * 2.0 - 1.0;
	vec2 c = texture(olas, p * 0.0041 + TIME * vec2(0.0012, 0.0006)).rg * 2.0 - 1.0;
	vec2 fina_ = texture(olas, p * 0.23 - TIME * vec2(0.05, 0.02)).rg * 2.0 - 1.0;
	float grande = texture(ruido, p * 0.0023).r;
	// La pendiente de cada ola, sumada. "Junta" dice dónde se amontona el agua: ahí rompe
	vec2 baja = vec2(0.0);
	float junta = 0.0;
	// De lejos se las tuerce y se las apaga: si no, desde arriba se ven renglones
	vec2 pl = p + (c * 60.0 + b * 14.0) * smoothstep(150.0, 900.0, hasta);
	for (int i = 0; i < 6; i++) {
		float k = TAU / OLAS[i].z;
		float f = k * dot(OLAS[i].xy, pl) - sqrt(9.8 * k) * TIME;
		float h = OLAS[i].w * alto * k * (1.0 - smoothstep(OLAS[i].z * 14.0, OLAS[i].z * 50.0, hasta));
		baja += OLAS[i].xy * h * cos(f);
		junta += h * sin(f);
	}
	vec2 tuerce = (b + a * 0.4) * 2.6;
	for (int i = 0; i < 9; i++) {
		float l = CHICAS[i].z;
		float ve = 1.0 - smoothstep(l * 26.0, l * 95.0, hasta);
		if (ve > 0.0) {
			float k = TAU / l;
			float f = k * dot(CHICAS[i].xy, p) - sqrt(9.8 * k) * TIME + dot(tuerce, vec2(1.0, 0.7)) * (1.0 + float(i) * 0.25);
			float h = 0.085 * (0.45 + grande) * ve;
			// Punta afilada y valle ancho
			float s1 = sin(f);
			baja += CHICAS[i].xy * h * cos(f) * (1.0 + 0.6 * s1);
			junta += h * 0.55 * s1;
		}
	}
	vec2 resto = mix(a * 0.34 + b * 0.34 + c * 0.24, a * 0.30 + b * 0.24 + c * 0.12 + fina_ * 0.30, alado);
	vec3 n = normalize(vec3(-baja.x + resto.x * 0.62, 1.0, -baja.y + resto.y * 0.62));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// La espuma. Primero, dónde: en los lomos que se amontonan, a rachas
	vec2 pg = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p;
	float racha = mix(texture(ruido, p * vec2(0.012, 0.030)).r, texture(ruido, pg * vec2(0.0083, 0.0191)).r, 0.5);
	float rota = texture(ruido, p * vec2(0.061, 0.11) + a * 0.03).r;
	float hay = junta * 0.95 + (racha - 0.5) * 1.15 + (grande - 0.5) * 0.55 + (rota - 0.5) * 0.42;
	float rompe = smoothstep(0.30, 0.46, hay);
	float queda = smoothstep(0.10, 0.40, hay);
	// Después, cómo: tupida donde rompe y en encaje donde se deshace
	vec2 pe = p + a * 0.7;
	float grano = texture(ruido, p * 0.53).r * 0.5 + texture(ruido, p * 1.7).r * 0.5;
	float tupida = rompe * mix(0.75, smoothstep(0.26, 0.58, grano + rompe * 0.28), alado);
	float red = max(encaje(pe * 0.052), max(encaje(pe.yx * 0.117 + 0.3) * 0.8, encaje(pe * 0.31 + 0.6) * 0.6));
	float deshecha = queda * mix(0.22, red * (0.35 + 0.65 * grano) * 0.75, alado);
	// Hilos largos que estira el viento
	float hilos = smoothstep(0.62, 0.80, texture(ruido, vec2(dot(p, vec2(0.86, 0.50)) * 0.005, dot(p, vec2(-0.50, 0.86)) * 0.085)).r) * smoothstep(0.40, 0.66, grande) * mix(0.25, 0.10 + 0.45 * red, alado);
	float e = clamp(max(max(tupida, deshecha), hilos * 0.55), 0.0, 1.0);
	e *= mix(0.60, 1.0, cerca);
	if (estela > 0.0) {
		vec2 d = suelto - buque;
		float atras = buque_mide.x - dot(d, proa);
		float lado = abs(dot(d, vec2(-proa.y, proa.x)));
		float roto = texture(ruido, p * 0.045).r * 0.6 + texture(ruido, p * 0.17).r * 0.4;
		// La que levanta la proa y se abre
		float bigote = smoothstep(4.0 + atras * 0.03, 0.0, abs(lado - 1.5 - atras * 0.26)) * smoothstep(-2.0, 6.0, atras) * exp(-max(atras, 0.0) / 95.0);
		// La que corre pegada al casco
		float casco = (buque_mide.y + 0.6) * smoothstep(-4.0, 46.0, atras);
		float pegada = smoothstep(4.5, 0.0, abs(lado - casco - 0.8)) * smoothstep(-3.0, 4.0, atras) * smoothstep(26.0, -6.0, atras - buque_mide.x * 2.0) * 0.8;
		// La que revuelven las hélices
		float helices = smoothstep(buque_mide.y - 1.0 + atras * 0.022, 2.0, lado) * smoothstep(-12.0, 2.0, atras - buque_mide.x * 2.0) * exp(-max(atras - buque_mide.x * 2.0, 0.0) / 420.0);
		float blanca = max(max(bigote * 1.1, pegada), helices) * estela;
		e = max(e * (1.0 - helices * 0.4 * estela), smoothstep(0.42, 0.86, blanca * 0.62 + roto * 0.62 * step(0.01, blanca)));
	}
	for (int i = 0; i < 3; i++) {
		if (surcos[i].w > 0.0) {
			vec2 d = suelto - surcos[i].xy;
			vec2 va = -vec2(sin(surcos[i].z), cos(surcos[i].z));
			float atras = -dot(d, va);
			if (atras > 0.0 && atras < 620.0) {
				float lado = abs(dot(d, vec2(-va.y, va.x)));
				float ancho = 1.8 + atras * 0.020;
				float roto = texture(ruido, p * 0.06).r * 0.55 + texture(ruido, p * 0.21).r * 0.45;
				// Un lomo blanco al medio y los dos bordes que se abren
				float medio = smoothstep(ancho, ancho * 0.25, lado) * exp(-atras / 170.0);
				float bordes = smoothstep(1.6 + atras * 0.012, 0.0, abs(lado - ancho * 1.5)) * exp(-atras / 90.0) * 0.7;
				float sopla = max(medio, bordes) * smoothstep(3.0, 20.0, atras) * surcos[i].w;
				e = max(e, smoothstep(0.46, 0.84, sopla * 0.66 + roto * 0.62 * step(0.02, sopla)));
			}
		}
	}
	// En lo alto de la ola el agua es fina y deja pasar la luz
	float fino = smoothstep(0.2, 2.9, cresta);
	vec3 mira = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	float contra = pow(max(dot(normalize(vec3(mira.x, 0.0, mira.z)), normalize(vec3(sol.x, 0.0, sol.z))), 0.0), 2.0);
	// El aire que queda abajo de la espuma pone el agua turquesa
	vec3 cuerpo = mix(agua * 0.75, claro, clamp(fino * 0.55 + queda * 0.30 * alado, 0.0, 1.0));
	ALBEDO = mix(cuerpo, espuma, e);
	// Manchones de sol y de sombra de nube
	float sombra = smoothstep(0.40, 0.60, texture(ruido, p * 0.00011).r);
	EMISSION = claro * sol_color * fino * fino * (0.10 + 0.40 * contra) * (1.0 - e) * mix(0.3, 1.0, sombra) * cerca * brillo;
	ALBEDO *= mix(0.60, 1.25, sombra);
	SPECULAR = mix(0.34, 0.66, sombra);
	// Lo que de lejos no se distingue como ola queda como aspereza
	ROUGHNESS = mix(mix(0.07, 0.30, smoothstep(30.0, 1800.0, hasta)), 0.85, e);
}
