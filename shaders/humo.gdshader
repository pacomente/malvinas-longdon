shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Nube de humo o de gas: un paño que siempre mira a la cámara, con los bordes deshechos y sin corte contra lo que toca.

uniform vec3 color : source_color = vec3(0.62, 0.62, 0.61);
uniform float densidad : hint_range(0.0, 1.0) = 0.5;
uniform float rapidez = 0.02;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D profundidad : hint_depth_texture, repeat_disable, filter_nearest;

varying float azar;
varying float cerca;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	azar = fract(sin(dot(centro.xz, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 hacia = normalize((CAMERA_POSITION_WORLD - centro) * vec3(1.0, 0.0, 1.0));
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), hacia));
	vec3 punto = centro + lado * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0);
	VERTEX = (VIEW_MATRIX * vec4(punto, 1.0)).xyz;
	// De muy cerca se abre: nunca se ve como un cartón
	cerca = smoothstep(2.0, 9.0, distance(CAMERA_POSITION_WORLD, centro));
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 deriva = vec2(TIME * rapidez, -TIME * rapidez * 0.6);
	float n = texture(ruido, UV * 0.55 + azar * 7.0 + deriva).r * 0.65 + texture(ruido, UV * 1.3 + azar * 3.0 - deriva * 1.7).r * 0.35;
	vec2 d = (UV - 0.5) * 2.0;
	float borde = 1.0 - smoothstep(0.25, 1.0, length(d) + (n - 0.5) * 0.7);
	float fondo = texture(profundidad, SCREEN_UV).r;
	vec4 atras = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, fondo, 1.0);
	float toca = clamp((VERTEX.z - atras.z / atras.w) / 2.5, 0.0, 1.0);
	ALBEDO = color * (0.82 + 0.36 * n);
	ALPHA = borde * smoothstep(0.25, 0.75, n) * densidad * toca * cerca;
}
