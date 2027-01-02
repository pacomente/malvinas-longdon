shader_type spatial;
// La pintura del Skyhawk después de meses de sal, sol y combustible. Usa las texturas del autor y les suma lo que da el uso:
// chapas de distinto tono, remaches, mugre corrida por el viento, hollín en la cola y metal pelado en los bordes de ataque.
// En el modelo la trompa mira a +X.

uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap_anisotropic;
uniform sampler2D relieve : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
/// Sin textura (tanques y bomba): un solo color.
uniform bool lisa = false;
uniform vec4 tono : source_color = vec4(1.0);
/// Lisa pero de dos colores: oscura arriba y clara abajo.
uniform bool dos_tonos = false;
uniform vec4 tono_abajo : source_color = vec4(1.0);
uniform float gastado = 1.0;
/// Las chapas dibujadas del Super Étendard (ver herramientas/generar_chapas_super_etendard.py): juntas, tono de cada una y letras blancas.
uniform bool con_chapas = false;
uniform sampler2D chapas : filter_linear_mipmap_anisotropic;
/// El brillo de la pintura mojada por la espuma.
uniform float mojado = 0.0;
/// Para que los cuatro no sean iguales.
instance uniform float cual = 0.0;
/// 1 en el avión que se mira desde los ojos del piloto: los marcos, por dentro, van pintados de oscuro.
instance uniform float de_adentro = 0.0;

varying vec3 p;
varying vec3 nm;

float azar(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7)) + cual * 3.7) * 43758.5453);
}

void vertex() {
	p = VERTEX;
	nm = NORMAL;
}

void fragment() {
	vec3 n = normalize(nm);
	vec3 a = abs(n);
	// Se proyecta sobre la cara que más mira: arriba o costado
	bool plana = a.y > a.z;
	vec2 q = plana ? p.xz : p.xy + vec2(0.0, 9.0);
	vec3 c = lisa ? tono.rgb : texture(pintura, UV).rgb;
	if (dos_tonos) {
		float corte = -0.60 + 0.03 * sin(p.x * 0.9) + 0.03 * (texture(ruido, vec2(p.x * 0.07, 0.3)).r - 0.5);
		float baja = abs(p.z) > 0.985 ? smoothstep(0.05, -0.05, n.y) : max(smoothstep(corte + 0.02, corte - 0.02, p.y), smoothstep(-0.72, -0.80, n.y));
		c = mix(tono.rgb, tono_abajo.rgb, p.y > 0.86 && abs(p.z) < 1.9 && p.x < -4.0 && n.y < -0.5 ? 1.0 : baja);
	}
	vec3 o = lisa ? vec3(1.0, 0.45, 0.0) : texture(orm, UV).rgb;
	if (!lisa) {
		// Tierra más ocre y verde más oliva; insignias y panza quedan como están
		float pardo = smoothstep(0.02, 0.08, c.r - c.b) * (1.0 - smoothstep(0.30, 0.45, c.r));
		float verde = smoothstep(0.004, 0.016, c.g - c.r) * (1.0 - smoothstep(0.08, 0.16, c.b));
		c *= mix(vec3(1.0), vec3(1.10, 1.12, 1.02), pardo * (1.0 - verde));
		c *= mix(vec3(1.0), vec3(1.24, 1.16, 1.00), verde);
	}
	vec3 dibujo = vec3(0.0, 0.5, 0.0);
	float realce = 0.0;
	if (con_chapas) {
		vec2 w = vec2(p.x + 7.15, a.y > max(a.z, 0.62) ? 8.4 + abs(p.z) : 3.0 - p.y + (p.z > 0.0 ? 0.0 : 4.2)) / 14.4;
		dibujo = texture(chapas, w).rgb;
		dibujo.b = a.y < 0.90 ? texture(chapas, vec2(p.x + 7.15, 3.0 - p.y + (p.z > 0.0 ? 0.0 : 4.2)) / 14.4).b : 0.0;
		// El canto de cada junta agarra luz del lado de abajo
		realce = texture(chapas, w - vec2(0.0005, 0.0009)).r;
	}
	// Cada chapa envejeció distinto
	vec2 chapa = vec2(floor(q.x / 0.92 + floor(q.y / 0.55) * 0.37), floor(q.y / 0.55));
	float t = azar(chapa);
	if (con_chapas) {
		t = dibujo.g;
	}
	c *= 1.0 + (t - 0.5) * (con_chapas ? 0.85 : 0.22 * gastado);
	// Las juntas entre chapas
	vec2 borde = vec2(fract(q.x / 0.92 + floor(q.y / 0.55) * 0.37) * 0.92, fract(q.y / 0.55) * 0.55);
	float raya = min(min(borde.x, 0.92 - borde.x), min(borde.y, 0.55 - borde.y));
	float ve = fwidth(q.x) + fwidth(q.y);
	float junta = smoothstep(0.004 + ve * 0.7, 0.002, raya) * (1.0 - smoothstep(0.012, 0.05, ve));
	c *= con_chapas ? (1.0 + realce * 0.38) * (1.0 - dibujo.r * 0.72) : 1.0 - junta * 0.45;
	c = mix(c, vec3(0.70, 0.72, 0.71), dibujo.b * 0.92);
	// El sol come lo que mira para arriba
	float manchas = texture(ruido, q * 0.21 + cual * 0.13).r;
	float cielo = smoothstep(0.3, 1.0, n.y);
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.45, 1.38, 1.22), cielo * smoothstep(0.42, 0.75, manchas) * 0.30 * gastado);
	// Mugre corrida hacia atrás
	float corre = texture(ruido, vec2(p.x * 0.055, q.y * 0.95) + cual * 0.31).r;
	float corre_fina = texture(ruido, vec2(p.x * 0.11, q.y * 3.1) + 0.4).r;
	float mugre = smoothstep(0.50, 0.78, corre * 0.6 + corre_fina * 0.4) * (0.45 + 0.55 * smoothstep(0.2, -0.8, n.y));
	c = mix(c, c * vec3(0.42, 0.38, 0.34), mugre * 0.75 * gastado);
	// Hollín de la tobera y de los cañones
	float hollin = con_chapas ? smoothstep(-4.6, -5.9, p.x) * smoothstep(0.80, 0.4, p.y) * 0.75 : lisa ? 0.0 : smoothstep(-3.6, -5.6, p.x) * smoothstep(1.5, 0.2, p.y) * smoothstep(1.3, 0.2, abs(p.z));
	float canon = con_chapas ? smoothstep(2.7, 2.2, p.x) * smoothstep(-0.9, 1.6, p.x) * smoothstep(0.30, 0.0, abs(p.y + 0.56)) * step(0.55, abs(p.z)) : lisa ? 0.0 : smoothstep(2.4, 1.7, p.x) * smoothstep(-1.6, 0.8, p.x) * smoothstep(0.38, 0.0, abs(p.y + 0.32)) * smoothstep(1.1, 0.6, abs(p.z));
	float humo = clamp((hollin * 0.9 + canon * 0.55) * (0.45 + 0.9 * corre_fina), 0.0, 0.88) * gastado;
	c = mix(c, vec3(0.018, 0.016, 0.014), humo);
	// Metal pelado donde pega el aire
	float pela = texture(ruido, q * 1.9 + 0.2).r;
	float filo = smoothstep(0.55, 0.90, n.x) * smoothstep(0.47, 0.56, pela) * gastado;
	float salta = smoothstep(0.70, 0.74, texture(ruido, q * vec2(0.55, 1.6) + cual * 0.7).r) * smoothstep(0.58, 0.70, texture(ruido, q * 0.13 + 0.6).r) * (con_chapas ? 0.22 : 0.45) * gastado;
	float metal = clamp(filo * 0.85 + salta * 0.8, 0.0, 1.0) * (1.0 - humo);
	c = mix(c, vec3(0.36, 0.36, 0.34), metal);
	// Remaches, solo de cerca
	vec2 paso = vec2(0.045, 0.275);
	vec2 r = (fract(q / paso) - 0.5) * paso;
	float grueso = max(fwidth(q.x), fwidth(q.y));
	float remache = smoothstep(0.0075, 0.0045, length(r)) * (1.0 - smoothstep(0.003, 0.010, grueso));
	c *= 1.0 - (con_chapas ? 0.0 : remache * 0.38);
	// Lo que queda debajo de otra cosa recibe menos cielo: la raíz del ala, el costado de la toma y la panza
	float tapa = con_chapas ? 1.0 - 0.42 * smoothstep(0.32, 0.0, abs(p.y + 0.20)) * smoothstep(0.62, 1.0, a.z) * step(p.x, 1.9) * step(-2.9, p.x) * step(p.y, 0.1) : 1.0;
	c *= tapa;
	// Por dentro, los marcos: pintura mate verde oscura, gastada en los cantos
	float marco = de_adentro * (1.0 - smoothstep(1.25, 1.75, length(VERTEX)));
	vec3 oscuro = mix(vec3(0.030, 0.036, 0.028), vec3(0.052, 0.060, 0.046), manchas) * (0.8 + 0.4 * pela);
	oscuro = mix(oscuro, vec3(0.13, 0.13, 0.115), smoothstep(0.66, 0.70, pela) * smoothstep(0.60, 0.68, corre_fina) * 0.4);
	c = mix(c, oscuro * (1.0 - remache * 0.5), marco);
	metal *= 1.0 - marco;
	humo = mix(humo, 1.0, marco);
	ALBEDO = c;
	AO = o.r;
	ROUGHNESS = clamp(mix(o.g * 0.92 + (t - 0.5) * 0.14 + mugre * 0.18 - 0.06, 0.34, metal) + humo * 0.3, 0.46, 0.95);
	ROUGHNESS = mix(ROUGHNESS, con_chapas ? 0.36 + (t - 0.5) * 0.5 + mugre * 0.2 + humo * 0.3 : ROUGHNESS, mojado);
	METALLIC = max(o.b, metal * 0.6);
	SPECULAR = con_chapas ? 0.45 : 0.28;
	if (!lisa) {
		NORMAL_MAP = texture(relieve, UV).rgb;
		NORMAL_MAP_DEPTH = 1.5 * (1.0 - marco);
	}
}
