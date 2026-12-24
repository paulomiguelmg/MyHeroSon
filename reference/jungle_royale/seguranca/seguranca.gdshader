shader_type spatial;
uniform sampler2D tex:source_color,filter_linear_mipmap;
uniform vec4 stance; // quadril, peito, cabeça, altura
uniform vec4 arms; // ombro, cotovelo, escudo, inclinação
uniform vec4 feet; // passo, elevação de cada pé, avanço do tronco
vec2 rot(vec2 p,float a) {return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p;}
void vertex(){
	vec3 v=VERTEX;
	vec3 n=NORMAL;
	float side=sign(v.z);
	float shield=smoothstep(.395,.416,v.x-v.z)*smoothstep(.152,.19,-v.z)*smoothstep(-.215,-.19,v.y);
	float arm=max(shield,smoothstep(.183,.254,abs(v.z))*smoothstep(-.155,-.044,v.y));
	float hand=smoothstep(-.028,.108,v.x+.14*(v.y-.06));
	// Recorte inclinado sob a mandíbula. A transição fica no pescoço.
	float head=smoothstep(-.12,-.092,v.x)*(1.-smoothstep(.086,.098,abs(v.z)))*
		smoothstep(.264,.288,v.y+v.x*.50)*
		smoothstep(.227,.245,v.y-.63*max(0.,abs(v.z)-.044));
	float chest=max(arm,smoothstep(-.11,.115,v.y));
	float leg=(1.-smoothstep(-.19,-.09,v.y))*smoothstep(.027,.114,abs(v.z))*(1.-arm);
	float boot=1.-smoothstep(-.34,-.203,v.y);
	float lift=v.z>0.?feet.y:feet.z;
	float yaw=mix(stance.x,stance.y,chest);
	// Cabeça no referencial da gola, antes da inclinação e rotação do tronco.
	// O limite de 47 graus mantém o queixo dentro do vão da armadura.
	float turn=clamp(stance.z-stance.y,-.82,.82)*head;
	vec2 pivot=vec2(-.021,0.);
	v.xz=rot(v.xz-pivot,-turn)+pivot;
	n.xz=rot(n.xz,-turn);
	float pitch=arms.w*chest;

	float bend=v.z>0.?arms.y*arm*hand:0.;
	float swing=(v.z>0.?arms.x:arms.z)*arm;
	vec2 e=vec2(-.022,.06);
	vec2 s=vec2(-.105,.258);
	v.xy=rot(v.xy-e,bend)+e;
	v.xy=rot(v.xy-s,swing)+s;
	v.xy=rot(v.xy+vec2(.10,.09),pitch)-vec2(.10,.09);
	n.xy=rot(n.xy,pitch+swing+bend);
	vec2 ankle=vec2(-.09,.24*side);
	float toe=boot*(-.23-stance.x)*.78*(1.-smoothstep(.72,.87,abs(stance.x)));
	v.xz=rot(v.xz-ankle,-toe)+ankle;
	n.xz=rot(n.xz,-toe);
	v.xz=rot(v.xz+vec2(.086,0),-yaw)-vec2(.086,0);
	n.xz=rot(n.xz,-yaw);
	v.x+=feet.w*(1.-boot);
	v.y+=stance.w*(1.-boot);
	v.x+=side*feet.x*leg+lift*.54*leg*(1.-boot);
	v.y+=lift*leg;
	VERTEX=v;
	NORMAL=n;
}
void fragment(){
	ALBEDO=texture(tex,UV).rgb;
	ROUGHNESS=.72;
	METALLIC=.25;
}
