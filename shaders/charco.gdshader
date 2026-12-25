shader_type spatial;
// Agua de lluvia juntada en el pozo: turbia, con anillos donde caen las gotas.

const float CELDA = 0.16;

varying vec2 lugar;

vec2 azar(vec2 c) {
	return fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453);
}

// Pendiente de los anillos que dejan las gotas alrededor de p
vec2 anillos(vec2 p, float corrida) {
	vec2 suma = vec2(0.0);
	vec2 celda = floor(p / CELDA);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 c = celda + vec2(float(x), float(y));
			float reloj = TIME * 1.3 + azar(c + corrida).x * 7.0;
			float edad = fract(reloj);
			vec2 gota = (c + 0.2 + 0.6 * azar(c + floor(reloj) + corrida)) * CELDA;
			vec2 d = p - gota;
			float r = length(d);
			float borde = (r - edad * CELDA) / 0.012;
			suma += d / max(r, 0.001) * sin(borde * 2.5) * exp(-borde * borde) * (1.0 - edad);
		}
	}
	return suma;
}

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 pendiente = anillos(lugar, 0.0) + anillos(lugar + 0.07, 31.0);
	pendiente += 0.12 * vec2(sin(lugar.x * 9.0 + TIME), cos(lugar.y * 11.0 - TIME * 1.2));
	vec3 normal = normalize(vec3(-pendiente.x * 0.9, 1.0, -pendiente.y * 0.9));
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ALBEDO = vec3(0.055, 0.042, 0.026);
	ROUGHNESS = 0.12;
	SPECULAR = 0.22;
	ALPHA = 0.86;
}
