shader_type spatial;
varying vec3 point;
void vertex(){
 point=(MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 v=point.xz;
 vec2 uv=UV;
 float t=abs(v.y);
 float noise=fract(sin(dot(floor(v*vec2(40.,210.)),vec2(15.6,73.154)))*1723.1);
 float scratch=.019*noise;
 float edge=smoothstep(1.19,1.3,t);
 float reflection=pow(max(0.,cos(v.x*.84+VIEW.x*2.6+scratch*6.)),18.)*.35;
 vec3 paint=mix(vec3(.265,.36,.51),vec3(.11,.17,.27),edge);
 float line=abs(fract(v.x/2.4+.5)-.5);
 paint*=.79+.22*(v.y+1.)/2.;
 if (line>.467 || abs(t-.93)<.011) paint*=.57;
 if (line>.474 && line<.482 || abs(t-.95)<.008) paint*=1.84;
 ALBEDO=paint+scratch;
 ROUGHNESS=.6;
 EMISSION=vec3(.38,.79,.99)*(reflection+pow(t/1.6,8.)*.42);
}
