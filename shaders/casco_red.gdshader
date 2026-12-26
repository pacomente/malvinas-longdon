shader_type spatial;
// El casco con su red de camuflaje: hilos cruzados que sobresalen un poco, mojados por la llovizna.
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic;
// Rombos a lo largo y a lo alto.
uniform vec2 rombos = vec2(11.0, 11.0);

float hilo(vec2 uv) {
	// Los hilos no son rectos: la tela cede
	uv += vec2(sin(uv.y * 1.9), sin(uv.x * 2.3)) * 0.10;
	vec2 cruz = vec2(uv.x + uv.y, uv.x - uv.y);
	vec2 d = abs(fract(cruz) - 0.5);
	float ancho = 0.13;
	return max(1.0 - smoothstep(ancho * 0.5, ancho * 1.5, d.x), 1.0 - smoothstep(ancho * 0.5, ancho * 1.5, d.y));
}

void fragment() {
	vec2 p = UV * rombos;
	float aqui = hilo(p);
	float paso = 0.05;
	vec2 cae = vec2(hilo(p + vec2(paso, 0.0)) - aqui, hilo(p + vec2(0.0, paso)) - aqui);
	vec3 base = texture(color, UV).rgb;
	ALBEDO = mix(base * 0.55, vec3(0.16, 0.14, 0.09), aqui);
	NORMAL_MAP = vec3(0.5 - cae * 0.9, 1.0);
	ROUGHNESS = mix(0.42, 0.75, aqui);
	SPECULAR = 0.45;
}
