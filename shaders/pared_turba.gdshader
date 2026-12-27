shader_type spatial;
render_mode cull_disabled;
// Las paredes de la trinchera y los panes de turba: arriba pasto y raíces, después turba negra y abajo arcilla con piedras, cada vez más mojada.
// COLOR: r = alto (0 el piso, 1 el borde), g = pasto, b = una mancha por zona.
uniform sampler2D tierra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tierra_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pasto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pasto_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D barro : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinte = vec3(1.0);
uniform float mojado : hint_range(0.0, 1.0) = 1.0;
varying vec3 mundo;
varying vec3 cara;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cara = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec3 tres(sampler2D t, vec3 p, vec3 peso) {
	return texture(t, p.zy).rgb * peso.x + texture(t, p.xz).rgb * peso.y + texture(t, p.xy).rgb * peso.z;
}

void fragment() {
	vec3 peso = pow(abs(cara), vec3(5.0));
	peso /= peso.x + peso.y + peso.z;
	vec3 p = vec3(mundo.x, -mundo.y, mundo.z);
	float alto = COLOR.r + (COLOR.b - 0.5) * 0.22;
	vec3 t = tres(tierra, p * 0.62, peso);
	float luz = dot(t, vec3(0.33));
	vec3 arcilla = mix(t, vec3(luz), 0.72) * vec3(0.80, 0.74, 0.66);
	vec3 turba = mix(vec3(luz), t, 0.35) * vec3(0.46, 0.40, 0.33);
	vec3 c = mix(arcilla, turba, smoothstep(0.34, 0.58, alto + (luz - 0.35) * 0.5));
	// Abajo, el barro que salpica
	c = mix(tres(barro, p * 0.5, peso) * vec3(0.52, 0.45, 0.38), c, smoothstep(0.02, 0.30, alto));
	vec3 verde = mix(tres(pasto, p * 0.95, peso), tres(pasto, p.zyx * 0.37, peso.zyx), 0.35);
	verde = mix(verde, vec3(dot(verde, vec3(0.33))), 0.25) * vec3(0.42, 0.44, 0.29) * mix(0.40, 1.35, COLOR.b);
	float champa = smoothstep(0.25, 0.75, COLOR.g * mix(0.05, 1.25, smoothstep(0.34, 0.58, COLOR.b)) + (luz - 0.35) * 0.9);
	c = mix(c, verde, champa);
	// Adentro del pozo llega menos cielo
	float hueco = mix(0.75, 1.0, smoothstep(0.0, 0.8, COLOR.r)) * mix(2.8, 1.0, champa);
	ALBEDO = c * tinte * hueco;
	AO = mix(0.7, 1.0, COLOR.r);
	AO_LIGHT_AFFECT = 0.35;
	NORMAL_MAP = mix(tres(tierra_normal, p * 0.62, peso), tres(pasto_normal, p * 0.75, peso), champa);
	NORMAL_MAP_DEPTH = 1.7;
	float agua = mojado * (1.0 - smoothstep(0.05, 0.75, alto)) * (1.0 - champa);
	ROUGHNESS = mix(0.95, 0.5, agua * smoothstep(0.5, 0.2, luz));
	SPECULAR = mix(0.15, 0.35, agua);
}
