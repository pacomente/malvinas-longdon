shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Un manto de nubes con volumen: se recorre a lo largo de la mirada. Se puede ver de arriba, atravesar y ver de abajo.
// Va sobre un cubo que encierra a la cámara.

uniform sampler3D volumen : filter_linear_mipmap, repeat_enable;
uniform sampler2D profundidad : hint_depth_texture, repeat_disable, filter_nearest;
/// Altura de la base y del techo del manto, en metros del mundo.
uniform float base = 900.0;
uniform float techo = 1700.0;
/// Lo que ya se avanzó.
uniform vec3 avance = vec3(0.0);
uniform float cubre : hint_range(0.0, 1.0) = 0.62;
uniform float espesor = 0.016;
uniform vec3 hacia_el_sol = vec3(0.3, 0.4, -0.8);
uniform vec3 luz : source_color = vec3(1.0, 0.93, 0.82);
uniform vec3 sombra : source_color = vec3(0.42, 0.48, 0.56);
uniform vec3 lejos : source_color = vec3(0.72, 0.77, 0.82);
uniform float vista = 42000.0;
uniform float fuerza = 1.0;

const int PASOS = 40;

float nube(vec3 p, bool fina) {
	float h = (p.y - base) / (techo - base);
	if (h <= 0.0 || h >= 1.0) {
		return 0.0;
	}
	vec3 q = p + avance;
	float g = textureLod(volumen, q / vec3(3400.0, 2100.0, 3400.0), 0.0).r;
	// Abajo es un piso parejo; arriba, copetes
	float forma = smoothstep(0.0, 0.10, h) * (1.0 - smoothstep(0.25, 1.0, h) * 0.85);
	float falta = 1.0 - cubre * forma;
	// Aunque el detalle fuera el más espeso, acá no hay nube: no hace falta leerlo
	if (g * 0.58 + 0.42 <= falta) {
		return 0.0;
	}
	float d = g * 0.58 + textureLod(volumen, q / 1150.0, 0.0).r * 0.42 - falta;
	if (fina && d > -0.12) {
		d -= (1.0 - textureLod(volumen, q / 260.0, 0.0).g) * 0.17;
		// De cerca, los bordes se deshilachan
		d -= (1.0 - textureLod(volumen, q / 83.0, 0.0).g) * 0.06;
	}
	return clamp(d * 3.6, 0.0, 1.0);
}

void vertex() {
	// El cubo va siempre con la cámara: en un corte llegaba un cuadro tarde y medio cielo se quedaba sin nubes
	VERTEX = mat3(VIEW_MATRIX) * VERTEX;
}

void fragment() {
	vec3 ojo = CAMERA_POSITION_WORLD;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0);
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(v.xyz / v.w, 0.0)).xyz);
	float d = texture(profundidad, SCREEN_UV).r;
	vec4 t = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float tope = d <= 0.0 ? vista : min(vista, length(t.xyz / t.w));
	// Entre qué distancias la mirada está dentro del manto
	float iy = abs(dir.y) < 0.0001 ? 10000.0 : 1.0 / dir.y;
	float a = (base - ojo.y) * iy;
	float b = (techo - ojo.y) * iy;
	float desde = max(0.0, min(a, b));
	float hasta = min(tope, max(a, b));
	if (hasta <= desde) {
		discard;
	}
	// De cerca los pasos son cortos y de lejos largos
	// Cada cuadrito de dos por dos reparte cuatro comienzos distintos y al final se promedia: valen por el cuádruple de pasos
	vec2 par = floor(mod(FRAGCOORD.xy, 2.0));
	vec2 cuadrito = floor(FRAGCOORD.xy * 0.5);
	float azar = fract(fract(52.9829189 * fract(dot(cuadrito, vec2(0.06711056, 0.00583715)))) + (par.x * 2.0 + par.y) * 0.25);
	vec3 sol = normalize(hacia_el_sol);
	float brillo = pow(max(dot(dir, sol), 0.0), 7.0);
	float pasa = 1.0;
	vec3 suma = vec3(0.0);
	float largo = hasta - desde;
	float antes = 0.0;
	float en_promedio = 0.0;
	for (int i = 0; i < PASOS; i++) {
		float u = (float(i) + azar) / float(PASOS);
		float ahora = largo * u * mix(1.0, u, 0.75);
		float paso = max(ahora - antes, 0.0);
		antes = ahora;
		float s = desde + ahora;
		vec3 p = ojo + dir * s;
		float n = nube(p, s < 5000.0);
		if (n > 0.002) {
			float tapa = nube(p + sol * 90.0, false) + nube(p + sol * 260.0, false) * 1.4;
			float h = clamp((p.y - base) / (techo - base), 0.0, 1.0);
			float sale = exp(-tapa * 1.7);
			vec3 c = sombra * (0.42 + 0.58 * h) + luz * sale * (0.72 + 1.6 * brillo) * (0.30 + 0.70 * h);
			c = mix(lejos, c, exp(-s / (6000.0)));
			float queda = exp(-n * espesor * min(paso, 420.0));
			suma += c * pasa * (1.0 - queda);
			en_promedio += s * pasa * (1.0 - queda);
			pasa *= queda;
			if (pasa < 0.02) {
				pasa = 0.0;
				break;
			}
		}
	}
	vec4 todo = vec4(suma, 1.0 - pasa);
	// Contra el borde de algo no se promedia: saldría serruchado
	vec2 falta = (0.5 - par) * step(fwidth(d), 0.00002);
	todo += dFdxFine(todo) * falta.x;
	todo += dFdyFine(todo) * falta.y * (dFdy(FRAGCOORD.y) > 0.0 ? 1.0 : -1.0);
	todo = max(todo, vec4(0.0));
	suma = todo.rgb;
	float alfa = min(todo.a, 1.0);
	ALBEDO = suma / max(alfa, 0.0001) * fuerza;
	// Vistas de abajo, se pierden en el horizonte sin dejar un borde
	if (ojo.y < base) {
		alfa *= 1.0 - smoothstep(9000.0, 38000.0, desde);
	}
	ALPHA = alfa;
}
