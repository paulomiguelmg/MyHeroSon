shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform float phase;
uniform float power;

void fragment() {
	// Pequeno núcleo de ignição, dois cones de pressão e filamentos da cauda.
	float x=UV.x-.065;
	float t=max(x,0.);
	float v=UV.y-.5;
	float wave=sin(29.*t-phase)*.021+sin(58.*t-phase*1.86)*.015;
	float y=abs(v+wave*t);
	float width=(.094+.115*exp(-65.*(t-.135)*(t-.135))+.025*cos(25.*t-phase*.35))*(1.-t);
	float core=1.-smoothstep(.25*width,width,y);
	float exhaust=exp(-y*8.)*exp(-2.83*t);
	float base=exp(-length(vec2(6.*x,v))*6.3);
	float tail=exp(-abs(y-.068-.052*sin(9.*t-phase)) * 52.)*smoothstep(.08,.46,t);
	float jets=core*(1.-smoothstep(.14,.91,t+wave));
	float streak=exp(-y*52.)*(1.-smoothstep(.2,.82,t));
	vec3 c=vec3(.055,.48,1.)*(exhaust*1.44+jets)+vec3(.77,1.,1.)*(base*1.6+jets*.85+streak);
	c+=vec3(.55,.10,.38)*tail;
	ALBEDO=c;
	ALPHA=smoothstep(-.053,.005,x)*(1.-smoothstep(.62,.93,t))*sqrt(power);
}
