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

void fragment() {
	vec3 c = texture(color, UV).rgb;
	// El grano: matas y piedras que la textura grande no llega a tener
	float fino = texture(ruido, punto.xz * 0.0071).r * 0.5 + texture(ruido, punto.zx * 0.031 + punto.y * 0.013).r * 0.5;
	float medio = texture(ruido, punto.xz * 0.0013).r;
	c *= 0.20 + 1.20 * fino + 0.42 * medio;
	// Volando bajo se ve de qué está hecho el suelo
	float lejos = length(VERTEX);
	float de_cerca = 1.0 - smoothstep(120.0, 1100.0, lejos);
	vec3 rel = texture(relieve, UV).rgb * 2.0 - 1.0;
	float parado = smoothstep(0.90, 0.74, rel.z);
	vec3 p1 = texture(pasto, punto.xz * 0.043).rgb * 0.6 + texture(pasto, punto.zx * 0.0113 + 0.3).rgb * 0.4;
	vec3 p2 = texture(piedra, punto.xz * 0.027 + punto.y * 0.011).rgb * 0.6 + texture(piedra, punto.zx * 0.0071).rgb * 0.4;
	vec3 suelo = mix(p1 / vec3(0.43, 0.31, 0.20), p2 / vec3(0.41, 0.35, 0.28), clamp(parado + smoothstep(0.62, 0.72, fino) * 0.8, 0.0, 1.0));
	c *= mix(vec3(1.0), clamp(suelo, vec3(0.25), vec3(2.6)), de_cerca * 0.85);
	// Sombras de nubes que corren por las laderas
	float sombra = smoothstep(0.40, 0.58, texture(ruido, punto.xz * 0.00019 + 0.31).r);
	ALBEDO = c * mix(0.50, 1.40, sombra);
	vec3 n = texture(relieve, UV).rgb * 2.0 - 1.0;
	vec2 g = vec2(texture(ruido, punto.xz * 0.0071 + vec2(0.004, 0.0)).r, texture(ruido, punto.xz * 0.0071 + vec2(0.0, 0.004)).r) - texture(ruido, punto.xz * 0.0071).r;
	n.xy -= g * 2.2;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x, max(n.z, 0.05), n.y)), 0.0)).xyz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
