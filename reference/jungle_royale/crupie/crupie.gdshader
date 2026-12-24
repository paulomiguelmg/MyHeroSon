shader_type spatial;
uniform sampler2D tex:source_color,filter_linear_mipmap;
uniform float reach;
uniform float angle;
vec2 rot(vec2 p,float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p;}
uniform float other;
varying vec3 rest;
void vertex(){
	rest=VERTEX;
	vec3 v=VERTEX;
	float arm=max(smoothstep(.137,.185,v.z),smoothstep(.055,.085,v.x)*smoothstep(.065,.095,v.z))*smoothstep(.04,.093,v.y);
	float fore=arm*smoothstep(-.02,.045,v.x);
	float bend=angle*fore;
	float swing=arm*reach;
	vec2 e=vec2(.014,.139);
	vec2 s=vec2(-.083,.294);
	v.xy=rot(v.xy-e,bend)+e;
	vec2 wrist=rot(vec2(.126,.28)-e,bend)+e;
	float roll=angle*.48*fore*smoothstep(.20,.263,VERTEX.y);
	v.yz=rot(v.yz-vec2(wrist.y,.222),roll)+vec2(wrist.y,.222);
	v.xy=rot(v.xy-s,swing)+s;
	NORMAL.xy=rot(NORMAL.xy,bend+swing);
	NORMAL.yz=rot(NORMAL.yz,roll);
	float far_arm=smoothstep(.144,.183,-v.z)*smoothstep(-.10,-.049,v.y);
	float near_hand=far_arm*(1.-smoothstep(.079,.15,v.y));
	vec2 pivot=vec2(-.08,.124);
	v.xy=rot(v.xy-pivot,other*near_hand)+pivot;
	v.xy=rot(v.xy-s,other*.15*far_arm)+s;
	NORMAL.xy=rot(NORMAL.xy,other*(near_hand+far_arm*.15));
	VERTEX=v;
}
void fragment(){
	if (rest.y>.309 && rest.x>.069 && rest.z>.073) discard;
	ALBEDO=texture(tex,UV).rgb;
	ROUGHNESS=.62;
	METALLIC=.27;
}
