shader_type spatial;
render_mode cull_disabled;
// Las rocas escaneadas, mojadas por la llovizna. De cerca se les suma el grano de otra piedra: el escaneo solo, a un metro, se ve borroso.
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relieve : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D aspereza : hint_roughness_g, filter_linear_mipmap_anisotropic;
uniform sampler2D grano : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grano_relieve : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinte = vec3(1.0);
uniform float mojada : hint_range(0.0, 1.0) = 0.7;
// Repeticiones del grano por metro, y desde qué distancia deja de verse.
// Las de Longdon son grises: cuánto color se les saca, y qué tan ásperas quedan aun mojadas.
uniform float gris : hint_range(0.0, 1.0) = 0.0;
uniform float minimo : hint_range(0.0, 1.0) = 0.24;
uniform float fino = 1.1;
uniform float lejos = 26.0;
varying vec3 mundo;
varying vec3 cara;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cara = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec2 lado(vec3 p, vec3 n) {
	return n.y > max(n.x, n.z) ? p.xz : n.x > n.z ? p.zy : p.xy;
}

void fragment() {
	vec3 base = texture(color, UV).rgb;
	base = mix(base, vec3(dot(base, vec3(0.35, 0.40, 0.25))), gris);
	vec3 n = texture(relieve, UV).rgb;
	float cerca = 1.0 - smoothstep(lejos * 0.5, lejos, length(VERTEX));
	vec3 peso = pow(abs(cara), vec3(6.0));
	peso /= peso.x + peso.y + peso.z;
	vec3 p = mundo * fino;
	vec3 g = texture(grano, p.zy).rgb * peso.x + texture(grano, p.xz).rgb * peso.y + texture(grano, p.xy).rgb * peso.z;
	vec3 gn = texture(grano_relieve, p.zy).rgb * peso.x + texture(grano_relieve, p.xz).rgb * peso.y + texture(grano_relieve, p.xy).rgb * peso.z;
	float claro = dot(g, vec3(0.33));
	base *= mix(1.0, clamp(claro * 3.2, 0.25, 1.9), 0.75 * cerca);
	// El agua junta arriba y en las hendiduras; los costados quedan más secos
	float agua = mojada * clamp(0.45 + 0.55 * cara.y + (0.42 - claro) * 0.9, 0.0, 1.0);
	ALBEDO = base * tinte * mix(1.0, 0.55, agua);
	NORMAL_MAP = n + vec3(gn.xy - 0.5, 0.0) * 1.15 * cerca;
	NORMAL_MAP_DEPTH = 1.35;
	ROUGHNESS = mix(texture(aspereza, UV).g, minimo + claro * 0.35, agua);
	SPECULAR = mix(0.4, 0.62, agua) * (1.0 - gris * 0.45);
}
