shader_type spatial;
// Las islas vistas desde los aviones: la altura sale de una textura (dos canales, un punto por vértice) y de cerca se le suma grano.
uniform sampler2D alturas : filter_nearest, repeat_disable;
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relieve : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 avance = vec3(0.0);

const float FONDO = -40.0;
const float ALTO = 680.0;

uniform sampler2D pasto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 punto;

void vertex() {
	ivec2 mide = textureSize(alturas, 0);
	vec2 q = texelFetch(alturas, ivec2(round(UV * vec2(mide - 1))), 0).rg * 255.0;
	VERTEX.y = FONDO + (q.r * 256.0 + q.g) / 65535.0 * ALTO;
	punto = VERTEX;
}

uniform sampler2D pasto_relieve : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedra_relieve : filter_linear_mipmap_anisotropic, repeat_enable;

/// La misma textura a dos tamaños: así no se nota que se repite.
vec3 doble(sampler2D t, vec2 q, float chico, float grande) {
	return texture(t, q * chico).rgb * 0.62 + texture(t, q.yx * grande + 0.37).rgb * 0.38;
}

void fragment() {
	vec2 q = punto.xz;
	float n1 = texture(ruido, q * 0.0013).r;
	float n2 = texture(ruido, q * 0.0071).r;
	float n3 = texture(ruido, q.yx * 0.031 + punto.y * 0.013).r;
	float n4 = texture(ruido, q * 0.13).r;
	float fino = n2 * 0.5 + n3 * 0.5;
	float lejos = length(VERTEX);
	float de_cerca = 1.0 - smoothstep(250.0, 1900.0, lejos);
	// La textura grande tiene un punto cada diez metros: se la corre con el ruido para que los bordes salgan rotos y no borrosos
	vec2 corre = (vec2(n3, n2) - 0.5) * 46.0 + (vec2(n4, n3) - 0.5) * 12.0 * de_cerca;
	vec2 uv = UV + corre / vec2(8000.0, 20000.0);
	vec3 rel = texture(relieve, uv).rgb * 2.0 - 1.0;
	vec3 c = texture(color, uv).rgb;
	float gris = dot(c, vec3(0.333));
	c = mix(vec3(gris), c, 1.06);
	float grano = 0.20 + 1.20 * fino + 0.42 * n1;
	c *= mix(grano, grano * (0.70 + 0.60 * n4), de_cerca);
	// De qué está hecho: pasto, turba con agua y piedra, con bordes cortados
	float parado = smoothstep(0.90, 0.74, rel.z + (n3 - 0.5) * 0.20);
	float afloran = smoothstep(0.71, 0.76, n3 * 0.40 + n2 * 0.60 + (0.93 - rel.z) * 0.40);
	float roca = clamp(max(parado, afloran), 0.0, 1.0);
	vec3 p1 = doble(pasto, q, 0.085, 0.0171);
	vec3 p2 = doble(piedra, q + punto.y * vec2(0.6, 0.4), 0.052, 0.0113);
	vec3 t1 = clamp(p1 / vec3(0.43, 0.31, 0.20), vec3(0.2), vec3(2.6));
	vec3 t2 = clamp(p2 / vec3(0.41, 0.35, 0.28), vec3(0.2), vec3(2.6));
	t1 = mix(vec3(1.0), t1, 0.95 * de_cerca);
	t2 = mix(vec3(1.0), t2 * t2, 0.95 * de_cerca);
	vec3 suelo = c * t1;
	// Matas más verdes y manchones rojizos de murtilla
	suelo *= mix(vec3(1.0), vec3(0.80, 0.86, 0.62), smoothstep(0.52, 0.60, n3 * 0.6 + n4 * 0.4) * 0.65);
	suelo *= mix(vec3(1.0), vec3(1.05, 0.66, 0.46), smoothstep(0.60, 0.66, n2 * 0.65 + n4 * 0.35) * 0.60);
	vec3 pena = mix(c, vec3(0.205, 0.200, 0.185) * grano, 0.88) * t2;
	// Líquenes claros y las grietas oscuras
	pena *= mix(0.45, 1.18, smoothstep(0.30, 0.52, n4 * 0.6 + n3 * 0.4));
	c = mix(suelo, pena, roca);
	// Los charcos de la turba, en lo llano
	float charco = smoothstep(0.985, 0.996, rel.z) * smoothstep(0.27, 0.24, n3 * 0.5 + n2 * 0.5) * smoothstep(3.0, 9.0, punto.y);
	c = mix(c, vec3(0.030, 0.034, 0.036), charco);
	// Sombras de nubes que corren por las laderas
	float sombra = smoothstep(0.42, 0.56, texture(ruido, q * 0.00019 + TIME * 0.0012 + 0.31).r);
	ALBEDO = c * mix(vec3(0.50, 0.56, 0.66), vec3(1.32, 1.25, 1.12), sombra);
	vec3 n = rel;
	float e = 0.004;
	vec2 g = vec2(texture(ruido, q * 0.0071 + vec2(e, 0.0)).r, texture(ruido, q * 0.0071 + vec2(0.0, e)).r) - n2;
	vec2 g2 = vec2(texture(ruido, q * 0.031 + vec2(e, 0.0)).r, texture(ruido, q * 0.031 + vec2(0.0, e)).r) - texture(ruido, q * 0.031).r;
	n.xy -= g * 3.0 + g2 * 3.4 * de_cerca;
	vec3 r1 = texture(pasto_relieve, q * 0.085).rgb * 2.0 - 1.0;
	vec3 r2 = texture(piedra_relieve, (q + punto.y * vec2(0.6, 0.4)) * 0.052).rgb * 2.0 - 1.0;
	n.xy += mix(r1.xy * 0.45, r2.xy * 1.0, roca) * de_cerca;
	n = mix(n, vec3(0.0, 0.0, 1.0), charco);
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * normalize(vec3(n.x, max(n.z, 0.05), n.y)), 0.0)).xyz);
	ROUGHNESS = mix(mix(0.95, 0.80, roca), 0.06, charco);
	SPECULAR = mix(0.2, 0.6, charco);
	AO = mix(1.0, clamp(0.55 + n4, 0.0, 1.0), de_cerca);
}
