shader_type spatial;
// El suelo del monte: turba con pedregullo y musgo, barro mojado donde se pisa y tierra quemada en los cráteres.
uniform sampler2D turba : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turba_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D barro : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D barro_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D musgo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D quemado : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D manchas : filter_linear_mipmap, repeat_enable;
uniform vec3 tinte = vec3(1.0);
// Lo pisado alrededor de los pozos (x, z, radio) y los cráteres.
uniform vec3 pisado[8];
uniform vec3 crateres[16];
uniform float mojado : hint_range(0.0, 1.0) = 0.7;
// La huella del repliegue: medio ancho en metros, 0 si no hay. Pasa por donde dice Repliegue.medio().
uniform float huella = 0.0;
// Los terrenos con trinchera traen un color por vértice: r = pisado, g = piso de la trinchera, b = tierra sacada.
uniform float trinchera : hint_range(0.0, 1.0) = 0.0;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	float gruesa = texture(manchas, p * 0.021).r;
	float fina = texture(manchas, p * 0.19).r;
	float sucio = 0.0;
	// Los pisados y los cráteres que no llegan hasta este punto no se calculan
	for (int i = 0; i < 8; i++) {
		if (pisado[i].z < 0.01 || distance(p, pisado[i].xy) > pisado[i].z + 0.8) {
			continue;
		}
		sucio = max(sucio, (1.0 - smoothstep(pisado[i].z * 0.6, pisado[i].z, distance(p, pisado[i].xy) + (fina - 0.5) * 1.6)) * step(0.01, pisado[i].z));
	}
	vec3 zanja = COLOR.rgb * trinchera;
	sucio = max(sucio, smoothstep(0.15, 0.6, zanja.r + (fina - 0.5) * 0.7 * step(0.01, zanja.r)));
	float rodada = 0.0;
	if (huella > 0.0) {
		float d = clamp(-p.y, -20.0, 170.0);
		float lado = abs(p.x - 5.0 * sin(d / 23.0) - 2.2 * sin(d / 11.0));
		float en = 1.0 - smoothstep(huella * 0.7, huella * 1.3, lado + (fina - 0.5) * 1.1);
		rodada = en * exp(-pow((lado - 0.6) / 0.24, 2.0));
		sucio = max(sucio, en);
	}
	float pozo = 0.0;
	for (int i = 0; i < 16; i++) {
		if (crateres[i].z < 0.01 || distance(p, crateres[i].xy) > crateres[i].z * 2.4) {
			continue;
		}
		pozo = max(pozo, (1.0 - smoothstep(0.9, 1.9, distance(p, crateres[i].xy) / max(crateres[i].z, 0.01) + (fina - 0.5) * 0.9)) * step(0.01, crateres[i].z));
	}
	float b = clamp(sucio + smoothstep(0.60, 0.68, gruesa + (fina - 0.5) * 0.25) * 0.9 + pozo * 0.8, 0.0, 1.0);
	// Dos medidas de la misma textura: así no se nota que se repite
	vec3 c = mix(texture(turba, p * 0.42).rgb, texture(turba, p.yx * 0.13).rgb, 0.35);
	c = mix(c, texture(musgo, p * 0.55).rgb * vec3(0.55, 0.55, 0.34), smoothstep(0.44, 0.60, gruesa * 0.55 + fina * 0.45) * 0.85);
	c = mix(c, mix(texture(barro, p * 0.45).rgb, texture(barro, p.yx * 0.16).rgb, 0.35) * vec3(0.62, 0.52, 0.42), b);
	c = mix(c, texture(quemado, p * 0.6).rgb * 0.35, pozo);
	ALBEDO = c * (0.55 + 0.7 * texture(manchas, p * 0.006).r) * tinte;
	NORMAL_MAP = mix(texture(turba_normal, p * 0.42).rgb, texture(barro_normal, p * 0.45).rgb, b);
	NORMAL_MAP_DEPTH = 1.15;
	// Donde tiraron la tierra asoma la turba negra, y el piso de la trinchera es un barrial
	ALBEDO *= mix(vec3(1.0), vec3(0.62, 0.56, 0.52), smoothstep(0.35, 0.8, zanja.b + (fina - 0.5) * 0.5)) * mix(1.0, 2.6, zanja.g);
	float charco = max(b * smoothstep(0.42, 0.33, fina), rodada * smoothstep(0.52, 0.42, fina)) * mojado;
	ROUGHNESS = mix(0.92, 0.26, max(charco, b * mojado * 0.30));
	SPECULAR = mix(0.12, 0.16, charco);
	ALBEDO *= 1.0 - 0.5 * charco;
	NORMAL_MAP_DEPTH *= 1.0 - 0.88 * charco;
}
