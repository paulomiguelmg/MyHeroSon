shader_type spatial;
render_mode ambient_light_disabled,specular_disabled;
uniform sampler2D pigment : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap;
void fragment(){
	vec3 paint=texture(pigment,UV).rgb;
	float metal=texture(orm,UV).b;
	vec3 n=NORMAL;
	float rim=1.-max(dot(VIEW,n),0.);
	float l=dot(n,normalize(vec3(.42,.78,.6)));
	vec3 sky=mix(vec3(.63,.68,.83),vec3(1.18,1.10,1.05),smoothstep(-.23,.24,l));
	float spec=pow(max(0.,dot(n,normalize(vec3(.45,.72,.54)))),12.);
	float edge=pow(rim,2.4)*smoothstep(-.42,.88,n.y-n.x);
	vec3 hit=vec3(.35,.65,1.)*edge*.78+vec3(.58,.78,1.)*metal*spec;
	ALBEDO=paint*.58;
	EMISSION=paint*sky+hit+paint*step(.61,paint.r-paint.g)*.33;
}
void light(){
	DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*ATTENUATION*(.12+.52*max(0.,dot(NORMAL,LIGHT)))*.32;
}
