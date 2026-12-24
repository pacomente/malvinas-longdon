shader_type spatial;
render_mode cull_disabled;
// Bandera celeste y blanca, lisa. El lado izquierdo (UV.x = 0) está atado al palo.

uniform float agite = 1.0;

float onda(vec2 uv) {
	return (sin(uv.x * 7.0 - TIME * 6.5 * agite) * 0.09 + sin(uv.x * 13.0 + uv.y * 4.0 - TIME * 9.0) * 0.025) * uv.x;
}

void vertex() {
	float e = 0.02;
	float z = onda(UV);
	VERTEX.z += z;
	VERTEX.y -= UV.x * UV.x * 0.10;
	NORMAL = normalize(vec3(-(onda(UV + vec2(e, 0.0)) - z) / e, (onda(UV + vec2(0.0, e)) - z) / e, 1.0));
}

void fragment() {
	float blanca = step(1.0 / 3.0, UV.y) * step(UV.y, 2.0 / 3.0);
	ALBEDO = mix(vec3(0.16, 0.40, 0.68), vec3(0.78, 0.77, 0.73), blanca);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	BACKLIGHT = ALBEDO * 0.35;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
