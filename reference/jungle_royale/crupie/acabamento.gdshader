shader_type canvas_item;
uniform float width=0.008;
void fragment(){
	vec4 s=texture(TEXTURE,UV);
	float al=0.;
	float la=0.;
	float dk=0.;
	vec3 avg=vec3(0.);
	float wt=0.;
	for(int i=0;i<12;i++){
		vec2 a=vec2(cos(float(i)*.523599),sin(float(i)*.523599));
		vec4 b=texture(TEXTURE,UV+a*width);
		al=max(al,b.a);
		float side=dot(a,vec2(-.55,-.83));
		la=max(la,(1.-b.a)*max(side,0.));
		dk=max(dk,(1.-b.a)*max(-side,0.));
		avg+=b.rgb*b.a;
		wt+=b.a;
	}
	vec3 c=s.rgb;
	if(wt>.1)c+=.29*(c-avg/wt);
	float lum=dot(c,vec3(.25,.65,.1));
	c=mix(vec3(lum),c,1.16);
	c=c*vec3(1.,.986,1.01)+vec3(.008,.008,.028);
	c=mix(c,c*vec3(.86,.9,.99),smoothstep(.0,.74,UV.y)*.88);
	c-=.13*max(vec3(0.),c-.65);
	c+=.19*la*vec3(1.,.86,.71);
	c*=1.-dk*.22;
	vec3 outline=vec3(.04,.045,.107);
	COLOR=vec4(mix(outline,clamp(c,0.,1.),s.a),max(al,s.a));
}
