shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
varying vec3 local;
void vertex(){ local = VERTEX; }
float oval(vec2 p,vec2 center,vec2 r){
 return length((p-center)/r);
}
float stroke(vec2 p,vec2 a,vec2 b){
 vec2 d=b-a;
 return distance(p,a+d*clamp(dot(p-a,d)/dot(d,d),0.,1.));
}
vec3 expression(vec2 p,vec3 paint){
 vec3 ink=vec3(.105,.069,.111);
 vec2 q=vec2(abs(p.x),p.y);
 float lid=-.052+.272*(q.x-.05);
 float edge=oval(q,vec2(.127,-.066),vec2(.085,.088));
 if(edge<1.0 && q.y<lid+.009){
  paint=ink;
  if(edge<.927){
   paint=vec3(1.,.966,.93);
   if(oval(q,vec2(.117,-.076),vec2(.055,.073))<1.){
    paint=ink;
    if(oval(q,vec2(.117,-.096),vec2(.044,.047))<1.) paint=vec3(.35,.418,.54);
    if(oval(q,vec2(.117,-.071),vec2(.032,.05))<1.) paint=vec3(.06,.044,.08);
    if(oval(q,vec2(.092,-.064),vec2(.017,.021))<1.) paint=vec3(1.);
    if(oval(q,vec2(.137,-.119),vec2(.012,.009))<1.) paint=vec3(.8,.92,1.);
   }
  }
 }
 if(q.x>.029 && q.x<.22 && abs(q.y-lid)<.015*smoothstep(.024,.088,q.x)) paint=ink;
 if(stroke(q,vec2(.051,.008),vec2(.181,.067))<.014) paint=vec3(.194,.096,.118);
 if(stroke(q,vec2(.167,-.181),vec2(.22,-.166))<.006 || stroke(q,vec2(.156,-.203),vec2(.183,-.17))<.005) paint=vec3(.742,.403,.337);
 if(stroke(p,vec2(-.082,-.213),vec2(-.054,-.206))<.007 || stroke(p,vec2(-.054,-.206),vec2(.021,-.206))<.007) paint=vec3(.361,.144,.12);
 return paint;
}
void fragment() {
 vec3 n = NORMAL;
 float key = dot(n,normalize(vec3(0.42,0.82,0.48)));
 float rim = 1.-abs(dot(n,VIEW));
 vec3 paint = COLOR.rgb;
 bool skin=paint.r>.97 && paint.g>.74 && paint.g<.9 && paint.b<.76;
 if (skin && local.z>.179) paint=expression(local.xy,paint);
 vec3 light = mix(vec3(.56,.60,.77),vec3(.99,.98,1.),smoothstep(-.22,.06,key));
 float gloss = smoothstep(.03,.21,paint.b-paint.r+.07)*smoothstep(.17,.5,paint.b);
 vec3 extra=vec3(.24,.43,.56)*pow(rim,2.6)*max(0.,n.y-.6*n.x+.3);
 float lane=dot(n,normalize(vec3(.26,.95,.32)));
 extra+=vec3(.43,.52,.62)*smoothstep(.86,.92,lane)*gloss;
 float glow=step(.89,paint.r)*step(paint.g,.17);
 if(skin){ light=mix(light,vec3(1.),.63);extra*=.08;}
 ALBEDO=paint;
 EMISSION=paint*light+extra+glow*vec3(.22,.015,.015);
}
void light(){
 DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*ATTENUATION*(.16+.84*max(0.,dot(NORMAL,LIGHT)))*.32;
}
