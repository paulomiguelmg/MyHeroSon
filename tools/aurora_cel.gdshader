shader_type spatial;
render_mode unshaded;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap;

void fragment() {
	vec3 p = texture(pigment, UV).rgb;
	vec3 n = normalize(NORMAL);
	float m = texture(orm, UV).b;
	float face = smoothstep(.025, .134, p.r - p.b);
	float r = max(0., 1. - dot(n, VIEW));
	float lambert = dot(n, normalize(vec3(.48, .85, .40)));

	// Três faixas de luz com transições estreitas preservam o volume da armadura.
	vec3 sky = mix(vec3(.54, .57, .82), vec3(.93, .97, 1.06), smoothstep(-.21, -.155, lambert));
	sky = mix(sky, vec3(1.27, 1.19, 1.10), smoothstep(.55, .60, lambert));
	vec3 albedo = mix(p, vec3(dot(p, vec3(.22, .67, .11))), .11);
	albedo = mix(albedo, floor(11. * albedo + .5) / 11., .67);
	vec3 tint = mix(vec3(.84, .92, 1.08), vec3(1.09, .97, .96), face);
	vec3 shaded = (albedo * sky * tint - vec3(.23)) * 1.18 + vec3(.235);

	// O canal metálico controla o brilho. A borda fria segue a normal em vista.
	shaded += vec3(.38, .53, .72) * smoothstep(.80, .84, lambert) * (.10 + .82 * m) * (1. - face);
	shaded += vec3(.43, .79, 1.) * smoothstep(.47, .51, r) * smoothstep(.22, .43, n.y - n.x) * (.88 - .46 * face);
	shaded = mix(shaded, vec3(.066, .042, .133), smoothstep(.77, .82, r) * .79);
	shaded += p * step(.54, p.r - p.g) * .43;

	// O rosto recupera as cores da textura para suavizar sombras na pele.
	float skin = smoothstep(.42, .65, p.r) * smoothstep(.11, .28, p.g) * face;
	shaded = mix(shaded, p * vec3(1.04, 1.01, 1.03) * mix(vec3(.82, .69, .76), vec3(1.07, 1.035, 1.035), smoothstep(-.23, -.16, lambert)), skin * .88);
	ALBEDO = shaded;
}
