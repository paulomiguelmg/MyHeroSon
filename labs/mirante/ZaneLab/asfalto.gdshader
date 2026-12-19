shader_type spatial;
render_mode unshaded;
varying vec3 world;
void vertex() { world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
float hash(vec2 p){return fract(sin(dot(p,vec2(42.13,73.57)))*523.13);}
void fragment(){
	vec2 p=world.xz;
	float n=hash(floor(p*vec2(68.,148.)));
	float ripple=hash(floor(p*vec2(2.6,48.)));
	vec3 asphalt=mix(vec3(.072,.107,.173),vec3(.247,.326,.45),n*.42+ripple*.22);
	float d=min(abs(p.x-6.67),abs(p.x+6.67));
	float reflection=exp(-abs(d+(.5-ripple)*.64)*1.87);
	asphalt+=vec3(.33,.27,.18)*reflection*(.33+n*.45+ripple*.65);
	asphalt+=vec3(.06,.24,.28)*exp(-abs(p.x-.9)*.79)*ripple;
	if(abs(abs(p.y)-1.24)<.036 || (abs(p.y-.85)<.065 && fract(p.x*.39)<.54)){
		asphalt=mix(asphalt,vec3(.69,.83,.94),n*.6+.3);
	}
	ALBEDO=asphalt;
}
