shader_type spatial;
render_mode shadows_disabled;
// La gente del fondo: saltan todos en la placa de video, sin esqueletos ni código por persona.
// INSTANCE_CUSTOM: x = cuándo empieza, y = cuánto salta, z = rapidez.

uniform float intensidad = 1.0;
varying vec3 tinte;

void vertex() {
	float t = TIME * 2.17 * INSTANCE_CUSTOM.z + INSTANCE_CUSTOM.x;
	float salto = max(0.0, sin(t * TAU * 0.5)) * INSTANCE_CUSTOM.y * intensidad;
	VERTEX.y += salto * 0.22;
	VERTEX.x += sin(t * 1.57) * 0.05 * smoothstep(0.4, 2.0, VERTEX.y);
	tinte = COLOR.rgb;
}

void fragment() {
	ALBEDO = tinte;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
