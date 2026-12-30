shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// Podłoże, ściany i wszystko, co stoi w miejscu. Przeniesione 1:1 z silnika gry w przeglądarce.
#include "res://szejdery/wspolne.gdshaderinc"

uniform sampler2DArray u_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray u_gr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_nmap : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_lis : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool loch = false;

varying vec3 vP;
varying vec3 vN;
varying vec3 vC;
varying vec3 vM;
varying flat float vT;
varying vec3 l_dif;
varying vec3 l_f0;
varying float l_a;

void vertex() {
	float a = COLOR.a;
	vec3 c = COLOR.rgb * COLOR.rgb;
	if (loch) {
		if (a < 0.95) {
			float f = c.r;
			if (a < 0.058) { c = g_wl * f * 2.0; }
			else if (a < 0.098) { c = g_st * f * 2.0; }
			else if (a < 0.137) { c = g_cloth * f * 2.0; }
			else { c = g_torch / max(max(g_torch.r, g_torch.g), max(g_torch.b, 0.01)) * f; }
		}
	} else {
		float w = 1.0 - a;
		if (w > 0.003) {
			vec2 o = VERTEX.xz + MODEL_MATRIX[3].xz;
			VERTEX.xz += w * vec2(sin(g_czas * 1.25 + o.x * 0.35 + o.y * 0.2) * 0.22 + sin(g_czas * 2.9 + o.x) * 0.05, cos(g_czas * 1.05 + o.y * 0.3) * 0.16);
		}
	}
	vP = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vN = MODEL_NORMAL_MATRIX * NORMAL;
	vC = c;
	vM = CUSTOM0.xyz;
	vT = floor(CUSTOM0.w * 255.0 + 0.5);
}

void fragment() {
	if (IN_SHADOW_PASS && vT > 7.5 && vT < 9.5) { discard; } // ziemia nie rzuca cienia sama na siebie
	vec3 eye = CAMERA_POSITION_WORLD;
	if (!IN_SHADOW_PASS && g_ciecie > 0.5 && vP.y > 0.7) { // okno w ścianie między kamerą a bohaterem
		vec3 r = g_cel - eye;
		float t = dot(vP - eye, r) / dot(r, r);
		if (t > 0.0 && t < 0.97) {
			float d = length(vP - eye - r * t);
			float th = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
			if (smoothstep(2.2, 1.1, d) > th) { discard; }
		}
	}
	vec3 N = normalize(vN), V = normalize(eye - vP);
	vec3 N0 = N;
	vec3 alb = vC;
	float ro = vM.x, me = vM.y, ao = 1.0, lava = 0.0;
	if (faktura(vT)) {
		float ly = warstwa(vT);
		float sc = skala_w(ly);
		vec3 an = abs(N), T, B;
		vec2 uv;
		if (an.y > an.x && an.y > an.z) { uv = vP.xz; T = vec3(1, 0, 0); B = vec3(0, 0, 1); }
		else if (an.x > an.z) { uv = vP.zy; T = vec3(0, 0, 1); B = vec3(0, 1, 0); }
		else { uv = vP.xy; T = vec3(1, 0, 0); B = vec3(0, 1, 0); }
		if (vT > 16.5) { uv = uv.yx; vec3 z = T; T = B; B = z; }
		vec4 t = texture(u_tex, vec3(uv * sc, ly));
		float big = texture(u_tex, vec3(uv * 0.031, 2.0)).z;
		vec2 g = t.xy * 2.0 - 1.0;
		N = normalize(N + (T * g.x + B * g.y) * moc_w(ly));
		ao = mix(1.0, t.w, 0.85);
		alb *= mix(0.4, 1.5, t.z);
		if (ly < 2.5) {
			alb *= mix(0.3, 1.25, smoothstep(0.25, 0.75, big)) * mix(0.72, 1.2, texture(u_tex, vec3(uv * 0.55, 2.0)).z);
			ro = clamp(ro - smoothstep(0.5, 0.75, big) * 0.38, 0.12, 1.0);
		} else {
			alb *= mix(0.62, 1.15, smoothstep(0.25, 0.75, big));
		}
		if (ly < 0.5) { lava = smoothstep(0.42, 0.12, t.w) * smoothstep(0.5, 0.62, big); }
	} else if (vT > 14.5) { // igły, liście i paprocie z atlasu
		vec4 q = texture(u_lis, UV);
		if (q.a < 0.4) { discard; }
		alb = pow(q.rgb, vec3(2.2)) * vC * 1.15;
		alb *= mix(0.6, 1.3, smoothstep(0.25, 0.75, texture(u_tex, vec3(vP.xz * 0.05, 2.0)).z));
	} else if (vT > 7.5) { // ziemia: trawa, droga, ściółka, bruk
		vec2 u = vP.xz * 0.27;
		float h, moc = 1.0;
		vec3 nw = vec3(u, 4.0);
		vec4 t;
		if (vT > 8.5) {
			t = texture(u_gr, vec3(u, 4.0));
			h = t.a;
			alb = pow(t.rgb, vec3(2.2)) * vC * 1.25;
		} else {
			// trawa z dwóch obróconych próbek, żeby wzór się nie powtarzał rzędami
			vec2 ub = mat2(vec2(0.766, 0.643), vec2(-0.643, 0.766)) * u * 0.79 + 0.37;
			float mz = smoothstep(0.36, 0.64, texture(u_tex, vec3(vP.zx * 0.061 + 0.2, 2.0)).z);
			vec4 a = mix(texture(u_gr, vec3(u, 0.0)), texture(u_gr, vec3(ub, 0.0)), mz);
			vec4 b = texture(u_gr, vec3(u * 0.9 + 0.31, 1.0)), c = texture(u_gr, vec3(u * 1.05 + 0.17, 2.0)), d = texture(u_gr, vec3(u * 0.82, 3.0));
			vec4 w = vec4(max(0.0, 1.0 - vC.r - vC.g - vC.b), vC);
			vec4 k = w + vec4(a.a, b.a, c.a, d.a) * 0.55 * smoothstep(vec4(0.0), vec4(0.12), w);
			float m = max(max(k.x, k.y), max(k.z, k.w)) - 0.16;
			k = max(k - m, vec4(0.0));
			k /= k.x + k.y + k.z + k.w;
			t = a * k.x + b * k.y + c * k.z + d * k.w;
			h = t.a;
			alb = pow(t.rgb, vec3(2.2));
			ro -= k.w * 0.22;
			nw = k.x > 0.5 ? vec3(u, 0.0) : (k.y > 0.5 ? vec3(u * 0.9 + 0.31, 1.0) : (k.z > 0.5 ? vec3(u * 1.05 + 0.17, 2.0) : vec3(u * 0.82, 3.0)));
			moc = k.x > 0.5 ? 0.45 : 1.0;
		}
		alb *= mix(0.72, 1.2, smoothstep(0.25, 0.75, texture(u_tex, vec3(vP.xz * 0.037, 2.0)).z));
		ao = mix(0.55, 1.0, h);
		// nachylenie z wysokości w samej fakturze (bez pochodnych ekranowych, które na telefonie robiły pasy)
		float h0 = texture(u_gr, nw).a, h1 = texture(u_gr, nw + vec3(0.004, 0.0, 0.0)).a, h2 = texture(u_gr, nw + vec3(0.0, 0.004, 0.0)).a;
		N = normalize(vec3((h0 - h1) * 3.4 * moc, 1.0, (h0 - h2) * 3.4 * moc));
		vec4 e = texture(u_tex, vec3(vP.xz * 0.9, 2.0)); // drobny rysunek z bliska
		N = normalize(N + vec3(e.x * 2.0 - 1.0, 0.0, e.y * 2.0 - 1.0) * 0.7);
		alb *= mix(0.72, 1.28, e.z);
	} else if (vT > 6.5) { // liście i kora
		vec2 u = vP.xz + vP.y * vec2(0.37, 0.61);
		vec4 t = texture(u_tex, vec3(u * 1.35, 2.0));
		float f = texture(u_tex, vec3(u.yx * 3.1, 2.0)).z, b = smoothstep(0.25, 0.75, texture(u_tex, vec3(u * 0.11, 2.0)).z), m = texture(u_tex, vec3(u.yx * 0.37, 2.0)).z;
		alb *= mix(0.6, 1.35, t.z) * mix(0.62, 1.35, f) * mix(0.55, 1.35, b) * mix(0.7, 1.3, m);
		vec2 g = t.xy * 2.0 - 1.0;
		N = normalize(N + vec3(g.x, 0.0, g.y) * 0.38);
	} else if (vT > 5.5) { // model ruin z własną teksturą
		vec4 q = texture(u_map, UV);
		if (q.a < 0.45) { discard; }
		alb = pow(q.rgb, vec3(2.2));
		alb = max(vec3(0.0), mix(vec3(dot(alb, vec3(0.3, 0.59, 0.11))), alb, 1.08)) * vec3(1.6, 1.95, 1.65) * vC;
		alb *= mix(0.62, 1.28, texture(u_tex, vec3(vP.xz * 0.31 + vP.y * vec2(0.23, 0.41), 2.0)).z) * mix(0.8, 1.15, texture(u_tex, vec3(vP.zx * 0.07 + vP.y * 0.05, 2.0)).z);
		vec3 dx = dFdx(vP), dy = dFdy(vP);
		vec2 du = dFdx(UV), dv = dFdy(UV);
		vec3 px = cross(dy, N), py = cross(N, dx), T = px * du.x + py * dv.x, B = px * du.y + py * dv.y;
		float k = max(dot(T, T), dot(B, B));
		if (k > 1e-14) {
			k = 1.0 / sqrt(k);
			vec3 m = texture(u_nmap, UV).xyz * 2.0 - 1.0;
			N = normalize(T * k * m.x + B * k * m.y + N * max(m.z, 0.3));
		}
	}
	float a = max(ro * ro, 0.03);
	vec3 F0 = mix(vec3(0.04), alb, me), dif = alb * (1.0 - me);
	vec3 c = mix(g_gnd, g_sky, N.y * 0.5 + 0.5) * (dif + F0 * 0.6) * ao;
	c *= mix(0.35, 1.0, smoothstep(-0.2, 1.3, vP.y + step(0.9, N.y) * 2.0));
	c += lampy(vP, N, V, dif, F0, a, ao);
	c += vC * vM.z * vM.z * 9.0;
	c += g_lava * lava * (1.1 + 0.5 * sin(g_czas * 1.3 + vP.x * 0.7 + vP.z * 0.5));
	float mg = 1.0 - smoothstep(g_fogr.x, g_fogr.y, length(vP.xz - g_cel.xz));
	l_dif = dif * mg;
	l_f0 = F0 * mg;
	l_a = a;
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = mgla(c, vP, 1.0);
}

void light() {
	DIFFUSE_LIGHT += brdf(NORMAL, VIEW, LIGHT, l_dif, l_f0, l_a) * g_slonce * ATTENUATION;
}
