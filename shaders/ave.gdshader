shader_type spatial;
render_mode cull_disabled;
// Una gaviota lejana: cuerpo claro, alas grises de punta negra que aletean y a ratos planean.
void vertex() {
	float fase = INSTANCE_CUSTOM.x * TAU;
	float planea = smoothstep(-0.2, 0.5, sin(TIME * 0.7 + fase * 3.0));
	float a = abs(VERTEX.x);
	VERTEX.y += a * (0.16 + sin(TIME * 13.0 + fase) * 0.75 * planea);
	COLOR.rgb = mix(vec3(0.86), a > 0.75 ? vec3(0.05) : vec3(0.52, 0.55, 0.58), smoothstep(0.08, 0.16, a));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
	BACKLIGHT = COLOR.rgb * 0.3;
}
