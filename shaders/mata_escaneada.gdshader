shader_type spatial;
render_mode cull_disabled;
// Pasto y arbustos escaneados: se hamacan con el viento y dejan pasar la luz de atrás.
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tinte = vec3(1.0);
uniform float viento = 0.06;
uniform float seco : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float t = TIME * 2.3 + base.x * 0.6 + base.z * 0.4;
	float alto = VERTEX.y * VERTEX.y * 6.0;
	VERTEX.xz += alto * viento * (vec2(1.0, 0.3) * (0.7 + sin(t) * 0.6 + sin(t * 2.6 + base.x * 3.0) * 0.35));
	COLOR.r = fract(sin(dot(base.xz, vec2(12.98, 78.23))) * 43758.5);
	COLOR.g = clamp(VERTEX.y * 3.0, 0.0, 1.0);
}

void fragment() {
	vec4 c = texture(color, UV);
	vec3 paja = vec3(dot(c.rgb, vec3(0.4))) * vec3(1.35, 1.12, 0.66);
	ALBEDO = mix(c.rgb, paja, seco) * mix(0.65, 1.25, COLOR.r) * mix(0.45, 1.0, COLOR.g) * tinte;
	// Reciben la luz del cielo como si miraran para arriba: si no, las hojas dadas vuelta quedan negras
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.65));
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	BACKLIGHT = ALBEDO * 0.7;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
}
