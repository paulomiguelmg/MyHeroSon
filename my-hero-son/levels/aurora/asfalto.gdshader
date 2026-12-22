shader_type canvas_item;
uniform vec2 road_size;
uniform vec2 elevated;
uniform vec2 crater;
uniform sampler2D scene : hint_screen_texture, filter_nearest, repeat_disable;

float noise(vec2 p) {
	return fract(sin(dot(p,vec2(17.31,63.26))) * 413.18);
}

void fragment(){
	vec2 p = floor(UV*road_size);
	if (p.x >= elevated.x && p.x < elevated.y) { discard; }
	if (p.x >= crater.x && p.x < crater.y) { discard; }
	// Deslocamento do reflexo em unidades do cenário, mesmo em tela cheia.
	vec2 px = SCREEN_PIXEL_SIZE / fwidth(UV * road_size);
	float ripple = noise(vec2(floor(p.x/23.),p.y + floor(TIME*5.)));
	float wet = noise(floor(p/vec2(19.,1.)));
	vec2 shift = vec2(floor((ripple-.5)*(1.+p.y*.19)), -p.y*2.-5.);
	vec3 city = texture(scene, SCREEN_UV + px*shift).rgb;
	vec3 street = texture(scene, SCREEN_UV).rgb;
	float gloss = .48 + .26*wet - .18*step(.8,ripple);
	vec3 light = city*vec3(.85,1.,1.19)*gloss;
	float fade = 1.-smoothstep(6.,94.,p.y);
	COLOR = vec4(street*.79 + fade*light,1.);
}
