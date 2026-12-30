shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;
// Cząstki, blaski, krew, kręgi i ogień. Cała animacja liczy się na karcie graficznej.
// kod: rodzaj 0-15, +16*ułożenie, +64 łagodny początek, +128 świeci, +256 pętla, +512 rysowane wprost, +1024 ślad na ziemi
global uniform float g_czas;
uniform sampler2DArray u_tex : filter_linear_mipmap, repeat_enable;
varying vec2 q;
varying flat vec4 vCol;
varying flat vec2 vK;
varying flat float sd;

void vertex() {
	q = VERTEX.xy;
	vec3 v0 = MODEL_MATRIX[0].xyz, g = MODEL_MATRIX[1].xyz, z = MODEL_MATRIX[2].xyz, p = MODEL_MATRIX[3].xyz;
	int kod = int(INSTANCE_CUSTOM.x + 0.5);
	int k = kod & 15, fl = (kod >> 4) & 3;
	float add = (kod & 128) != 0 ? 1.0 : 0.0, rot = INSTANCE_CUSTOM.y, al = COLOR.a, w, h;
	sd = p.x * 3.1 + p.z * 5.7;
	vec3 R = INV_VIEW_MATRIX[0].xyz, U = INV_VIEW_MATRIX[1].xyz;
	bool zywy = true;
	if ((kod & 512) != 0) { w = z.y; h = z.z; add = INSTANCE_CUSTOM.w; }
	else if ((kod & 256) != 0) { // płomień pochodni: g.x wielkość, g.y faza
		float f = fract(g_czas / z.x + g.y), s = g.x;
		float r = (1.0 - f) * (0.3 + 0.7 * min(1.0, f * 5.0));
		w = z.y * r; h = z.z * r;
		p += vec3(sin(g_czas * 6.0 + g.y * 14.0) * 0.05 * s * (1.0 + f), f * 0.55 * s, 0.0);
	} else {
		float t = g_czas - g.z, f = t / max(z.x, 0.001);
		zywy = t >= 0.0 && f < 1.0;
		f = clamp(f, 0.0, 1.0);
		if ((kod & 1024) != 0) {
			w = h = z.y * min(1.0, 0.5 + t * 3.0);
			al *= clamp((z.x - t) / 3.0, 0.0, 1.0);
			p.y = 0.035;
		} else {
			float dr = g.y, e = exp(-dr * t);
			vec3 v = v0 * e;
			p += dr > 0.001 ? v0 * (1.0 - e) / dr : v0 * t;
			p.y -= 0.5 * g.x * t * t;
			v.y -= g.x * t;
			if (g.x > 0.0) { p.y = max(p.y, 0.04); }
			float s = mix(z.y, z.z, f);
			w = h = s;
			al *= ((kod & 64) != 0 ? min(1.0, f * 5.0) : 1.0) * (1.0 - f * f);
			rot += INSTANCE_CUSTOM.z * t;
			if (INSTANCE_CUSTOM.w > 0.0) {
				vec2 sv = vec2(dot(R, v), dot(U, v));
				w = s * 0.5; h = s * INSTANCE_CUSTOM.w * (1.0 + length(sv) * 0.12);
				rot = atan(-sv.x, sv.y);
				k = 1; add = 1.0;
			}
		}
	}
	vec2 r = vec2(q.x * w, q.y * h);
	float sn = sin(rot), cs = cos(rot);
	r = vec2(r.x * cs - r.y * sn, r.x * sn + r.y * cs);
	if (fl == 2) { p += R * r.x + vec3(0, 1, 0) * r.y; }
	else if (fl == 1) { p += vec3(r.x, 0.0, r.y); }
	else { p += R * r.x + U * r.y; }
	if (!zywy) { p = vec3(0.0, -900.0, 0.0); }
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0, 0, 1);
	vCol = vec4(COLOR.rgb, al);
	vK = vec2(float(k), add);
}

void fragment() {
	float d=length(q),a=0.; int t=int(vK.x+0.5); vec3 m=vCol.rgb;
 if(t==0){ a=max(0.,1.-d); a*=a; }
 else if(t==1){ a=max(0.,1.-abs(q.x))*max(0.,1.-abs(q.y)); a*=a; }
 else if(t==2){ a=smoothstep(.72,.9,d)*smoothstep(1.,.94,d)+.12*smoothstep(0.,1.,d)*step(d,1.); }
 else if(t==3){ float n=texture(u_tex,vec3(q*.17+sd,2.)).z; a=smoothstep(1.,.1,d)*smoothstep(.25,.75,n); }
 else if(t==4){ float n=texture(u_tex,vec3(q*.21+sd,2.)).z; a=smoothstep(.05,.2,n*1.15-d*.75); }
 else if(t==5){ a=pow(max(0.,1.-abs(q.x)),3.)*smoothstep(1.,-.6,q.y)*smoothstep(-1.,-.97,q.y); }
 else if(t==6){ float an=atan(q.y,q.x); float r=smoothstep(.03,.0,abs(d-.93))+smoothstep(.02,.0,abs(d-.74))+smoothstep(.02,0.,abs(d-.36));
  float g=step(.76,d)*step(d,.91)*step(.35,fract(an*3.8197))*step(.3,texture(u_tex,vec3(floor(an*3.8197)*.13,d*2.,3.)).z); vec2 p=q; float st=0.; for(int i=0;i<5;i++){ float b=float(i)*1.2566+1.5708; vec2 n=vec2(cos(b),sin(b)); st+=smoothstep(.02,0.,abs(dot(p,n)-.228))*step(d,.74);} a=min(1.,r+g*.8+st); }
 else if(t==7){ a=step(d,1.)*(.35+.65*smoothstep(.8,1.,d)); a*=step(d,vK.y>1.?1.:1.); }
 else if(t==8){ float an=atan(q.y,q.x); vec2 p=abs(q); float u=max(p.x,p.y),v=min(p.x,p.y),e=v-(.05+.2*u*u*1.6); a=smoothstep(.03,0.,abs(d-.95))+smoothstep(.018,0.,abs(d-.76))+step(u,.64)*(smoothstep(.022,0.,abs(e))+.3*step(e,0.))+step(e,0.)*smoothstep(.022,0.,abs(u-.64)); a+=.55*step(.8,d)*step(d,.91)*step(.62,fract(an*5.0930)); a+=.1*step(d,.95)*d; a=min(a,1.); }
 else if(t==10){ float an=(atan(q.y,q.x)+3.14159)*1.5915,f=abs(fract(an)-.5)*2.,i=floor(an),r=d*(1.+.16*(1.-f*f))+.05*sin(i*4.7+sd); a=smoothstep(.022,.004,(1.-f)*d*.314)+smoothstep(.10,.02,abs(fract(r*5.5)-.5)*1.)*.8*step(.1,d); a=min(a,1.)*step(d,.8+.2*fract(sin(i*12.98)*43.7))+.10*smoothstep(1.,.2,d); }
 else if(t==9){ float v=q.y*.5+.5,T=g_czas*.62,s=sd*.37; // języki ognia: szum płynie w górę, barwa zależy od żaru
  float n=texture(u_tex,vec3(q.x*.16+s,v*.2-T*.5,2.)).z-.5,e=texture(u_tex,vec3(q.x*.34-s,v*.36-T*.95,2.)).z-.5; float x=q.x+n*1.5*v*(1.2-v*.3)+e*.35*v,w=.70*pow(max(0.,1.-v),.62)*(.72+.28*smoothstep(0.,.22,v));
  float h=(1.-abs(x)/max(w,.02))*(1.08-v*.85)+e*1.25*smoothstep(.05,.6,v)+n*.5; h*=smoothstep(0.,.07,v)*smoothstep(1.,.86,v)*smoothstep(1.,.8,abs(q.x)); a=smoothstep(.02,.42,h);
  m=mix(vec3(.20,.006,.001),vec3(.66,.055,.005),smoothstep(.06,.45,h)); m=mix(m,vec3(1.02,.235,.026),smoothstep(.45,1.,h)); m*=vCol.rgb; }
	a *= vCol.a;
	if (a < 0.003) { discard; }
	ALBEDO = m * a;
	ALPHA = a * (1.0 - min(vK.y, 1.0));
}
