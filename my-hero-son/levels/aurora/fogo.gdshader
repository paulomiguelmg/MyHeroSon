shader_type canvas_item;
render_mode unshaded;

uniform float phase;
uniform float burst = 0.0;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx + 33.33);
	return fract((q.x+q.y)*q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}

void fragment() {
	vec2 px = floor(UV * vec2(112.,144.));
	vec2 p = vec2(px.x-56.,124.-px.y);
	float t = floor(TIME*20.)*.05+phase;
	vec2 flow = vec2(p.x + p.y*.18, p.y-48.*t);
	float wisps = noise(flow*.104)+.46*noise(flow*.215+vec2(0.,-3.*t));
	float smoke = noise(vec2(flow.x,p.y-t*22.)*.054)+.25*wisps;
	float plume = smoke-.025*abs(flow.x+4.*sin(p.y*.12+t));
	float ash = smoothstep(.13,.54,plume)*smoothstep(10.,32.,p.y)*(1.-smoothstep(60.,119.,p.y));
	vec4 col = vec4(mix(vec3(.065,.052,.12),vec3(.33,.25,.32),floor(smoke*4.)*.25),ash*.83);
	float h = max(0.,p.y);
	float flame = .88-abs(p.x+sin(h*.13-t*5.)*h*.12)/19.-h*.021 + (wisps-.62)*.91;
	flame = min(flame,(p.y+3.+wisps*4.)*.22);
	float b = burst;
	vec2 blast = p-vec2(0.,18.+(1.-b)*24.);
	float radius = length(blast);
	float flash = b*(1.-smoothstep(0.,45.,radius));
	if (b>0.) {
		flame = max(flame,1.38*b-radius/32.+(smoke-.6)*.69);
	}
	if (flame>0.) {
		vec3 fire = vec3(.93,.13,.045);
		if (flame>.12) fire = vec3(1.,.32,.045);
		if (flame>.32) fire = vec3(1.,.64,.065);
		if (flame>.54) fire = vec3(1.,.88,.29);
		if (flame>.79) fire = vec3(1.,1.,.79);
		col = vec4(fire+flash*.6,1.);
	}
	COLOR = col * COLOR;
}
