shader_type spatial;
render_mode cull_back;
// Las islas vistas desde los aviones. La altura sale de una textura (dos canales); el color, el relieve y las sombras de los cerros, de otras dos.
// De cerca se suman pasto y piedra escaneados, y las capas de la cuarcita.
uniform sampler2D alturas : filter_nearest, repeat_disable;
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relieve : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pasto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pasto_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedra_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 avance = vec3(0.0);
/// El centro del pedazo, contado desde el centro de las islas.
instance uniform vec2 medio = vec2(0.0);
instance uniform float con_sombra = 1.0;
/// 1: la isla también termina en el mar por la derecha, donde la textura está cortada. Lo mismo hace Vuelo.relieve.
uniform float cierra = 0.0;
/// 1: la cámara puede estar parada en la orilla. De cerca hay canto rodado abajo y el pasto es más verde.
uniform float a_pie = 0.0;

const float FONDO = -40.0;
const float ALTO = 680.0;
const vec2 MIDEN = vec2(8000.0, 20000.0);

varying vec3 punto;

void vertex() {
	vec2 donde = VERTEX.xz + medio;
	ivec2 mide = textureSize(alturas, 0);
	ivec2 cual = ivec2(round((donde / MIDEN + 0.5) * vec2(mide - 1)));
	vec2 q = texelFetch(alturas, clamp(cual, ivec2(0), mide - 1), 0).rg * 255.0;
	VERTEX.y = FONDO + (q.r * 256.0 + q.g) / 65535.0 * ALTO;
	if (cierra > 0.5) {
		VERTEX.y = mix(VERTEX.y, FONDO, smoothstep(2700.0, 3800.0, donde.x + sin(donde.y * 0.0011) * 260.0 + sin(donde.y * 0.0041) * 90.0));
	}
	punto = vec3(donde.x, VERTEX.y, donde.y);
	VERTEX.y -= UV.x * 40.0;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

/// La misma textura a dos tamaños y girada: así no se nota que se repite.
vec3 doble(sampler2D t, vec2 q, float chico, float grande) {
	vec2 r = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * q;
	return texture(t, q * chico).rgb * 0.6 + texture(t, r * grande + 0.37).rgb * 0.4;
}

/// Las capas de cuarcita, paradas y todas para el mismo lado.
float capas(vec2 q, float y) {
	vec2 r = mat2(vec2(0.913, -0.408), vec2(0.408, 0.913)) * q;
	r.x += y * 0.7;
	r += (vec2(texture(ruido, q * 0.0043).r, texture(ruido, q.yx * 0.0051).r) - 0.5) * vec2(11.0, 20.0);
	return texture(ruido, r * vec2(0.026, 0.0052)).r * 0.45 + texture(ruido, r * vec2(0.071, 0.017) + 0.3).r * 0.30 + texture(ruido, r * vec2(0.19, 0.055) + 0.6).r * 0.25;
}

void fragment() {
	vec2 q = punto.xz;
	float n1 = texture(ruido, q * 0.0013).r;
	float n2 = texture(ruido, q * 0.0071).r;
	float n3 = texture(ruido, q.yx * 0.031 + punto.y * 0.013).r;
	float n4 = texture(ruido, q * 0.13).r;
	float n3b0 = texture(ruido, q * 0.023 + 0.7).r;
	float lejos = length(VERTEX);
	float de_cerca = 1.0 - smoothstep(300.0, 2400.0, lejos);
	float al_lado = 1.0 - smoothstep(60.0, 500.0, lejos);
	// La textura grande tiene un punto cada diez metros: se la corre con el ruido para que los bordes salgan rotos y no borrosos
	vec2 corre = (vec2(n3, n2) - 0.5) * 30.0 + (vec2(n4, n3) - 0.5) * 14.0 * de_cerca;
	vec2 base = q / MIDEN + 0.5;
	vec2 uv = base + corre / MIDEN;
	vec3 hoja = texture(relieve, base + corre * 0.35 / MIDEN).rgb;
	vec3 rel = vec3(hoja.xy * 2.0 - 1.0, 0.0);
	rel.z = sqrt(max(1.0 - dot(rel.xy, rel.xy), 0.02));
	vec3 c = texture(color, uv).rgb;
	float gris = dot(c, vec3(0.333));
	// Piedra: donde está muy parado, y las costillas que asoman del pasto en los altos
	float cap = capas(q, punto.y);
	float cap_del_suelo = cap;
	float parado = smoothstep(0.86, 0.72, rel.z + (n3 - 0.5) * 0.16);
	float de_mapa = smoothstep(0.050, 0.016, max(c.r, c.g) - c.b) * smoothstep(0.05, 0.12, gris);
	float asoma = smoothstep(0.605, 0.665, cap + (0.93 - rel.z) * 0.34 + (n2 - 0.5) * 0.22 + (n4 - 0.5) * 0.10 - 0.085 * (1.0 - smoothstep(70.0, 220.0, punto.y)));
	float roca = clamp(max(max(parado, asoma), de_mapa * smoothstep(0.40, 0.56, cap * 0.6 + n3 * 0.4)), 0.0, 1.0);
	// El pasto
	// Este sombreador se lleva la mayor parte de cada cuadro del vuelo: lo que en ese punto no se va a ver, no se calcula
	bool fino = de_cerca > 0.001;
	vec3 suelo = c;
	if (fino) {
		vec3 p1 = doble(pasto, q, 0.105, 0.0231) / vec3(0.43, 0.31, 0.20);
		p1 = clamp(p1, vec3(0.25), vec3(2.2));
		float brillo_pasto = dot(p1, vec3(0.333));
		suelo *= mix(vec3(1.0), mix(vec3(brillo_pasto), p1, 0.5), 0.85 * de_cerca);
	}
	suelo *= 0.62 + 0.42 * n2 + 0.32 * n3 + (n4 - 0.5) * 0.5 * de_cerca;
	// Matas de coirón más claras, murtilla rojiza y musgo, cada una en su manchón
	float matas = smoothstep(0.50, 0.62, n4 * 0.55 + n3 * 0.45);
	suelo *= mix(vec3(1.0), vec3(1.30, 1.24, 1.02), matas * 0.6 * mix(0.4, 1.0, de_cerca));
	suelo *= mix(vec3(1.0), vec3(1.04, 0.70, 0.50), smoothstep(0.56, 0.66, n2 * 0.7 + n4 * 0.3) * 0.65);
	suelo *= mix(vec3(1.0), vec3(0.74, 0.92, 0.52), smoothstep(0.56, 0.68, n1 * 0.6 + n3 * 0.4) * 0.5);
	// La cuarcita: gris clara, partida en capas, con líquenes y grietas oscuras
	// En la pared la piedra se mira de frente: desde arriba saldría estirada
	float pared = smoothstep(0.90, 0.66, rel.z);
	float de_costado = smoothstep(0.35, 0.65, abs(rel.x) / max(abs(rel.x) + abs(rel.y), 0.001));
	vec2 cara_x = vec2(q.y, -punto.y * 1.25);
	vec2 cara_z = vec2(q.x, -punto.y * 1.25);
	vec3 pena = vec3(0.0);
	if (roca > 0.001) {
		// Repisas y rajaduras de la pared
		float largo = mix(q.x, q.y, de_costado) + (n3 - 0.5) * 34.0 + (n2 - 0.5) * 90.0;
		float sube = punto.y + (n3b0 - 0.5) * 30.0 + (n2 - 0.5) * 60.0;
		float repisa = texture(ruido, vec2(largo * 0.0055, sube * 0.019 + largo * 0.006)).r * 0.6 + texture(ruido, vec2(largo * 0.031, sube * 0.052 + largo * 0.02)).r * 0.4;
		float raja = texture(ruido, vec2(largo * 0.019 + sube * 0.009, sube * 0.0085)).r;
		cap = mix(cap, repisa, pared * 0.85);
		pena = mix(vec3(0.150, 0.152, 0.150), vec3(0.330, 0.325, 0.305), smoothstep(0.34, 0.68, cap * 0.7 + n3 * 0.3));
		if (fino) {
			vec3 p2 = doble(piedra, q, 0.071, 0.0163);
			if (pared > 0.001) {
				p2 = mix(p2, mix(doble(piedra, cara_z, 0.052, 0.0141), doble(piedra, cara_x, 0.052, 0.0141), de_costado), pared);
			}
			float brillo_piedra = clamp(dot(p2, vec3(0.333)) / 0.35, 0.3, 2.0);
			pena *= mix(1.0, brillo_piedra, 0.75 * de_cerca);
		}
		pena *= mix(mix(0.50, 0.72, pared), 1.0, smoothstep(0.34, 0.46, cap));
		pena *= mix(1.0, mix(0.62, 1.0, smoothstep(0.30, 0.44, raja)), pared);
		// Pasto y musgo agarrados a las repisas
		pena = mix(pena, c * 1.1, pared * smoothstep(0.52, 0.62, repisa * 0.6 + n4 * 0.4) * 0.75);
		pena = mix(pena, pena * vec3(1.12, 1.05, 0.72), smoothstep(0.55, 0.68, n4) * 0.6);
	}
	c = mix(suelo, pena, roca);
	// Los charcos de la turba, en lo llano
	float charco = smoothstep(0.988, 0.997, rel.z) * smoothstep(0.330, 0.312, n2 * 0.84 + n3 * 0.16) * smoothstep(3.0, 9.0, punto.y);
	c = mix(c, vec3(0.040, 0.036, 0.028), charco);
	if (a_pie > 0.5 && lejos < 420.0) {
		float ahi = 1.0 - smoothstep(120.0, 420.0, lejos);
		float canto = 1.0 - smoothstep(1.3, 2.7, punto.y + (n4 - 0.5) * 2.4 + (n3 - 0.5) * 2.2);
		vec3 guija = doble(piedra, q, 0.83, 0.29);
		guija = mix(vec3(dot(guija, vec3(0.333))), guija, 0.35) * vec3(0.94, 0.97, 1.0) * (0.55 + 0.7 * texture(ruido, q * 0.47).r);
		vec3 verde = c * mix(vec3(0.50, 0.74, 0.44), vec3(0.66, 0.70, 0.54), n3);
		c = mix(c, mix(verde, guija, canto), ahi);
	}
	// Mojado donde rompe el mar
	float orilla = 1.0 - smoothstep(0.6, 3.5, punto.y + (n3 - 0.5) * 2.0);
	c *= mix(1.0, 0.45, orilla);
	// La sombra de los cerros y la de las nubes, que corre
	float nube = smoothstep(0.40, 0.58, texture(ruido, q * 0.00019 + TIME * 0.0012 + 0.31).r);
	float sol = mix(1.0, hoja.b, con_sombra);
	float da = sol * mix(0.42, 1.0, nube);
	c *= mix(vec3(0.80, 0.72, 0.64), mix(vec3(1.34, 1.30, 1.18), vec3(1.0, 1.02, 1.04), roca), da);
	ALBEDO = c;
	vec3 n = rel;
	float e = 0.004;
	vec2 g = vec2(texture(ruido, q * 0.0071 + vec2(e, 0.0)).r, texture(ruido, q * 0.0071 + vec2(0.0, e)).r) - n2;
	n.xy -= g * 3.0;
	if (roca > 0.001) {
		vec2 g3 = vec2(capas(q + vec2(1.6, 0.0), punto.y), capas(q + vec2(0.0, 1.6), punto.y)) - cap_del_suelo;
		n.xy -= g3 * 1.9 * roca * (1.0 - pared * 0.9) * mix(0.35, 1.0, de_cerca);
	}
	if (fino) {
		vec2 g2 = vec2(texture(ruido, q * 0.031 + vec2(e, 0.0)).r, texture(ruido, q * 0.031 + vec2(0.0, e)).r) - texture(ruido, q * 0.031).r;
		n.xy -= g2 * 3.0 * de_cerca;
		vec2 r1 = texture(pasto_relieve, q * 0.105).rg * 2.0 - 1.0;
		vec2 r2 = r1;
		if (roca > 0.001) {
			r2 = mix(texture(piedra_relieve, q * 0.071).rg, texture(piedra_relieve, mix(cara_z, cara_x, step(0.5, de_costado)) * 0.052).rg, pared) * 2.0 - 1.0;
		}
		n.xy += mix(r1 * 0.55, r2 * 0.95, roca) * de_cerca;
	}
	n = mix(n, vec3(0.0, 0.0, 1.0), charco);
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * normalize(vec3(n.x, max(n.z, 0.05), n.y)), 0.0)).xyz);
	ROUGHNESS = mix(mix(mix(0.95, 0.78, roca), 0.35, orilla), 0.05, charco);
	SPECULAR = mix(mix(0.2, 0.35, roca), 0.6, max(charco, orilla * 0.6)) * da;
	AO = mix(1.0, clamp(0.5 + n4 * 0.9, 0.0, 1.0), de_cerca * 0.8);
	// El pasto deja pasar algo de sol
	BACKLIGHT = suelo * 0.18 * (1.0 - roca) * da * al_lado;
}
