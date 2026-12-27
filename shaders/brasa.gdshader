shader_type spatial;
// Un carbón encendido: la ceniza lo tapa por partes y el rojo late con el aire.
uniform sampler2D manchas : filter_linear_mipmap, repeat_enable;
uniform float vivas = 1.0;
varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(manchas, lugar.xz * 2.6 + lugar.y * 1.7).r;
	float b = texture(manchas, lugar.zx * 7.0 - vec2(TIME * 0.035, TIME * 0.02)).r;
	float calor = smoothstep(0.40, 0.72, a * 0.45 + b * 0.55) * (0.75 + 0.25 * sin(TIME * 2.3 + a * 20.0));
	ALBEDO = mix(vec3(0.012, 0.010, 0.009), vec3(0.05, 0.045, 0.04), a);
	ROUGHNESS = 1.0;
	EMISSION = mix(vec3(0.75, 0.025, 0.0), vec3(1.0, 0.17, 0.012), calor) * calor * 2.2 * vivas;
}
