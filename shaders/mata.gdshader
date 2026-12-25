shader_type spatial;
render_mode cull_disabled;
// Hojas de pasto sueltas: se mueven con el viento más arriba que abajo.
uniform vec3 tinte = vec3(1.0);

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float t = TIME * 1.7 + base.x * 0.7 + base.z * 0.5;
	VERTEX.xz += UV.y * UV.y * vec2(0.035, 0.012) * (sin(t) + 0.5 * sin(t * 2.7 + base.x * 3.0));
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = mix(vec3(0.030, 0.048, 0.014), vec3(0.150, 0.175, 0.060), UV.y) * COLOR.rgb * tinte;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
