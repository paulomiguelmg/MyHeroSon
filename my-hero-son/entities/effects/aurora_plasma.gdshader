shader_type canvas_item;
render_mode unshaded;
uniform float tick;
uniform float level;
uniform float growth;
uniform vec4 heat : source_color;
uniform vec4 flare : source_color;
uniform vec4 deep : source_color;

// Faixa com borda suavizada em coordenadas do núcleo.
float line(float x, float w) { return 1.0-smoothstep(w-0.28, w+0.28, abs(x)); }

void fragment() {
	vec2 p = (UV-0.5)*vec2(144.0, 84.0);
	float radius = mix(4.45, 8.65, min(level, 1.0))+8.8*max(0.0, level-1.0);
	float r = radius*growth;
	vec2 t = p/r;
	float x = t.x;
	float y = t.y;
	float tail = clamp(-x, 0.0, 4.0);
	float nose = x/(1.19+0.11*level);
	float sw = step(0.01, -x);
	float q = length(vec2(nose*mix(1.0, 0.62, sw), y));
	// Borda ondulada do projétil. A colisão permanece no HitboxComponent.
	float jag = sin(12.0*x+tick*0.8+sign(y))*sin(13.0*y+tick*0.46);
	float rip = (0.032+0.037*tail)*jag*smoothstep(0.1, 1.5, -x);
	float b = 1.0-smoothstep(0.0, 0.048, q+rip-1.0);
	float rim = (1.0-smoothstep(1.04, 1.13, q+rip));
	vec3 color = deep.rgb;
	float a = max(0.93*rim, 0.44*exp(-2.0*max(0.0, q-0.56)));
	float w = 0.32+(0.17+0.10*level)*smoothstep(-4.0, 0.0, x);
	float amp = 0.12*cos(4.0*x-tick*1.15)+0.07*sin(8.0*x-tick*0.67);
	float taper = smoothstep(-3.95, -0.5, x);
	float ud = abs(y)*(0.98+0.02*cos(tick)) /max(0.03, taper);
	float wave = 1.0-smoothstep(w-0.06, w+0.05, ud+0.14*amp);
	float m = wave*smoothstep(-4.0, -1.0, x)*sw;
	color = mix(color, flare.rgb, m);
	a = max(a, m*0.94);
	for (int i = 0;i<3;i++) {
		float k = float(i);
		float phase = 3.0*x-tick*0.66+2.0944*k;
		float curve = sin(phase)*(0.69+0.26*cos(phase*0.59))*(0.75+0.1*tail);
		float strand = line(y-curve, 0.079)*(1.0-smoothstep(-1.0, 0.1, x))*smoothstep(-3.8+0.25*k, -1.0, x);
		color = mix(color, heat.rgb, strand);
		a = max(a, strand*0.84);
	}
	float e = abs(q-0.97+0.043*sin(4.0*atan(y, x+0.0001)-tick*0.58));
	float arch = (1.0-smoothstep(0.01, 0.10, e))*smoothstep(-0.65, 0.2, x);
	vec3 shell = mix(deep.rgb, flare.rgb, 1.0-smoothstep(0.695, 0.75, q+rip+0.05*y));
	shell = mix(shell, heat.rgb, (1.0-smoothstep(0.04, 0.091, abs(q-0.80+rip)))*smoothstep(-0.78, 1.0, x));
	shell = mix(shell, flare.rgb, step(0.88, q-rip)*0.79);
	color = mix(color, shell, b);
	a = max(a, b);
	float cork = length(vec2((x+0.03)*0.69, y*1.23));
	float pulse = 0.045*sin(tick*1.05-0.62*x);
	float hot = 1.0-smoothstep(0.56+pulse, 0.64+pulse, cork);
	color = mix(color, heat.rgb, hot);
	float core = 1.0-smoothstep(0.405+pulse, 0.49+pulse, cork);
	color = mix(color, vec3(1.0), max(core, arch));
	float lip = abs(abs(y)-(0.51+0.12*x+0.043*sin(8.0*x-tick*0.7)));
	float channel = (1.0-smoothstep(0.01, 0.091, lip))*smoothstep(-3.95, -1.4, x)*(1.0-smoothstep(-1.0, 0.08, x));
	color = mix(color, heat.rgb, channel);
	a = max(a, channel*0.94);
	float fin = abs(abs(y)-(0.05-0.19*x+0.17*sin(1.6*x-tick*0.78)));
	float lobe = line(fin, 0.023)*smoothstep(-3.2, -1.4, x)*(1.0-smoothstep(-1.35, -0.55, x));
	float streak = line(y, 0.015)*smoothstep(-3.85, -1.1, x)*(1.0-smoothstep(-0.5, 1.25, x));
	color = mix(color, vec3(1.0), max(lobe*0.91, streak));
	a = max(a, max(lobe, streak));
	// Onda de compressão e rastros do disparo máximo.
	float shock = abs(length(vec2((x+0.1)*0.69, y*0.84))-1.0-0.04*sin(tick*0.6));
	float cres = (1.0-smoothstep(0.014, 0.055, shock))*smoothstep(-0.25, 0.75, x)*smoothstep(0.5, 2.0, level);
	color = mix(color, heat.rgb, cres);
	a = max(a, cres);
	float band = abs(length(vec2((x+0.43+0.07*sin(tick*0.51))*0.95, y*0.61))-0.8);
	float rail = (1.0-smoothstep(0.015, 0.055, band))*smoothstep(-0.4, 0.32, x)*(1.0-smoothstep(0.7, 1.25, abs(y)))*step(1.5, level);
	color = mix(color, vec3(1.0), rail);
	a = max(a, rail);
	for(int j = 0;j<6;j++){
		float id = float(j);
		float dy = sign(id-2.5);
		float pos = fract(0.382*id+tick*0.094);
		float xx = x+pos*2.28+0.42;
		float yy = y-dy*(0.87+0.177*cos(5.0*id)+0.04*sin(3.0*x+tick*0.2))*clamp(1.3+0.23*x, 0.0, 1.0);
		float mark = (1.0-smoothstep(0.022, 0.089, abs(yy)+0.11*abs(xx)))*sin(3.14159*pos);
		color = mix(color, mix(heat.rgb, vec3(1.0, 0.79, 0.36), step(1.5, level)*step(3.5, id)), mark);
		a = max(a, mark);
	}
	COLOR = vec4(color, a);
}
