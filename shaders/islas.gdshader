shader_type spatial;
// Las islas vistas desde los aviones: la altura sale de una textura (dos canales, un punto por vértice) y de cerca se le suma grano.
uniform sampler2D alturas : filter_nearest, repeat_disable;
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relieve : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 avance = vec3(0.0);

const float FONDO = -40.0;
const float ALTO = 680.0;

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
