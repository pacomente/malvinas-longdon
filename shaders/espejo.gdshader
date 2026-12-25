shader_type spatial;
render_mode unshaded;
// Lo que ve la cámara de atrás del espejo, dado vuelta. El azogue gastado se nota en los bordes.

uniform sampler2D reflejo : filter_linear, repeat_disable;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec3 visto = texture(reflejo, vec2(1.0 - UV.x, UV.y)).rgb;
	vec2 b = min(UV, 1.0 - UV);
	float gasto = smoothstep(0.075, 0.0, min(b.x, b.y) + 0.05 * (ruido(UV * 14.0) - 0.3) + 0.03 * ruido(UV * 60.0));
	ALBEDO = mix(visto * vec3(0.90, 0.94, 0.90), vec3(0.045, 0.04, 0.03), gasto * 0.75);
}
