shader_type canvas_item;
// Grano fino y bordes un poco más oscuros.
uniform sampler2D pantalla : hint_screen_texture, filter_nearest;
uniform float grano = 0.035;
uniform float borde = 0.42;
/// Realza los detalles chicos. 0 = nada.
uniform float nitidez = 0.0;
/// Agua en el vidrio, al volar a ras de las olas. 0 = nada.
uniform float gotas = 0.0;

/// Rayos del sol: dónde está en la pantalla, cuánto se ven y de qué color. Con 0 no se calculan.
uniform vec2 sol = vec2(0.5);
uniform float rayos = 0.0;
uniform vec3 sol_color : source_color = vec3(1.0, 0.86, 0.66);
/// Lo que explota: lugar en la pantalla y fuerza (z).
uniform vec3 golpes[4];
/// Luces tibias y sombras frías. 0 = nada.
uniform float calido = 0.0;

const int RAYOS = 20;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

/// Gotas que el viento corre hacia afuera: devuelve cuánto dobla cada una la imagen.
vec2 gota(vec2 uv, float medida, float t) {
	vec2 q = uv * medida;
	vec2 celda = floor(q);
	vec2 r = vec2(azar(celda), azar(celda + 17.3));
	float vive = fract(t * (0.10 + 0.22 * r.y) + r.x);
	vec2 d = fract(q) - 0.5 - (r - 0.5) * 0.55 - normalize(uv + 0.001) * (vive - 0.3) * 0.25;
	float radio = 0.03 + 0.15 * r.x * r.x * r.y;
	d *= vec2(1.0, 0.8 + 0.5 * r.y);
	float hay = step(1.0 - gotas * 0.26, azar(celda + floor(t * (0.10 + 0.22 * r.y) + r.x) * 3.1));
	return -d * smoothstep(radio, radio * 0.55, length(d)) * hay * (1.0 - smoothstep(0.6, 1.0, vive)) / medida;
}

void fragment() {
	vec2 dobla = vec2(0.0);
	if (gotas > 0.01) {
		vec2 uv = (SCREEN_UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
		dobla = (gota(uv, 9.0, TIME) + gota(uv + 3.7, 17.0, TIME * 1.3)) * 2.2;
	}
	vec3 c = texture(pantalla, SCREEN_UV + dobla).rgb;
	c *= 1.0 + clamp(dobla.y * 7.0, -0.12, 0.16);
	if (nitidez > 0.0) {
		vec2 px = SCREEN_PIXEL_SIZE;
		vec3 lado = texture(pantalla, SCREEN_UV + vec2(px.x, 0.0)).rgb + texture(pantalla, SCREEN_UV - vec2(px.x, 0.0)).rgb + texture(pantalla, SCREEN_UV + vec2(0.0, px.y)).rgb + texture(pantalla, SCREEN_UV - vec2(0.0, px.y)).rgb;
		c = max(c + clamp((c - lado * 0.25) * nitidez, vec3(-0.10), vec3(0.10)), vec3(0.0));
	}
	float ancho = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	if (calido > 0.0) {
		float luz = dot(c, vec3(0.30, 0.59, 0.11));
		c *= mix(vec3(1.0), mix(vec3(0.92, 0.99, 1.09), vec3(1.04, 1.01, 0.96), smoothstep(0.08, 0.70, luz)), calido);
	}
	if (rayos > 0.01) {
		// Se camina de cada punto hacia el sol juntando lo que brilla: lo que se cruza en el medio hace sombra
		vec2 paso = (sol - SCREEN_UV) / float(RAYOS) * 0.92;
		vec2 p = SCREEN_UV + paso * azar(FRAGCOORD.xy);
		float suma = 0.0;
		float pesa = 1.0;
		for (int i = 0; i < RAYOS; i++) {
			vec2 q = clamp(p, vec2(0.002), vec2(0.998));
			suma += smoothstep(0.62, 1.0, dot(textureLod(pantalla, q, 0.0).rgb, vec3(0.34, 0.50, 0.16))) * pesa;
			pesa *= 0.955;
			p += paso;
		}
		vec2 va = (SCREEN_UV - sol) * vec2(ancho, 1.0);
		float cerca = exp(-dot(va, va) * 1.7);
		c += (1.0 - c * 0.6) * sol_color * suma / float(RAYOS) * cerca * rayos * 0.85;
		// El velo del sol en el lente
		c += (1.0 - c) * sol_color * rayos * 0.16 * exp(-dot(va, va) * 3.5);
	}
	for (int i = 0; i < 4; i++) {
		if (golpes[i].z > 0.004) {
			vec2 va = (SCREEN_UV - golpes[i].xy) * vec2(ancho, 1.0);
			float d2 = dot(va, va);
			float z = golpes[i].z;
			// Un halo ancho, un corazón chico y la raya finita que deja el lente
			float halo = 0.34 * exp(-d2 * 9.0) + 0.55 * exp(-d2 * 160.0) + 0.30 * exp(-va.y * va.y * 9000.0 - abs(va.x) * 5.0);
			c += (1.0 - c * 0.7) * vec3(1.0, 0.66, 0.34) * halo * z;
			c *= 1.0 + 0.10 * z;
		}
	}
	float n = azar(floor(FRAGCOORD.xy) + fract(TIME) * 91.7) - 0.5;
	c += n * grano * (0.35 + sqrt(max(dot(c, vec3(0.33)), 0.0)));
	vec2 d = SCREEN_UV - 0.5;
	c *= 1.0 - borde * smoothstep(0.18, 0.75, dot(d, d) * 1.7);
	COLOR = vec4(c, 1.0);
}
