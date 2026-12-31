shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// Bohaterowie, wrogowie, broń i przedmioty.
#include "res://szejdery/wspolne.gdshaderinc"

uniform sampler2DArray u_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_nmap : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool kosci = true;
instance uniform vec3 i_blysk = vec3(0.0);
instance uniform vec3 i_zar = vec3(0.0);
instance uniform float i_znik = 0.0;
instance uniform float i_obrys = 1.0;
instance uniform float i_studio = 0.0; // podgląd w ekwipunku: stałe światło zamiast świateł gry

varying vec3 vP;
varying vec3 vN;
varying vec3 vL;
varying vec3 vC;
varying vec3 vM;
varying flat float vT;
varying vec3 l_dif;
varying vec3 l_f0;
varying float l_a;

void vertex() {
	vL = kosci ? CUSTOM1.xyz : VERTEX;
	float w = 1.0 - COLOR.a;
	if (kosci && w > 0.003) {
		VERTEX += w * vec3(sin(g_czas * 2.7 + vL.y * 2.2) * 0.13, sin(g_czas * 3.4 + vL.z * 2.6 + vL.x) * 0.16, sin(g_czas * 2.1 + vL.x * 2.0) * 0.1);
	}
	vP = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vN = mat3(MODEL_MATRIX) * NORMAL;
	vC = COLOR.rgb * COLOR.rgb;
	vM = CUSTOM0.xyz;
	vT = floor(CUSTOM0.w * 255.0 + 0.5);
}

void fragment() {
	vec3 V = normalize(CAMERA_POSITION_WORLD - vP), N = normalize(vN);
	if (dot(N, V) < -0.25) { N = -N; }
	float edge = 0.0;
	if (i_znik > 0.0) {
		float k = texture(u_tex, vec3(vL.xy * 0.55 + vL.z * 0.37, 2.0)).z * 1.5 - 0.25 - i_znik * 1.2 + 0.2;
		if (k < 0.0) { discard; }
		edge = smoothstep(0.12, 0.0, k);
	}
	vec3 alb = vC, dod = vec3(0.0);
	float ro = vM.x, me = vM.y, ao = 1.0;
	if (faktura(vT)) {
		float ly = warstwa(vT);
		float sc = skala_w(ly);
		vec3 an = abs(cross(dFdx(vL), dFdy(vL))), T, B;
		vec2 uv;
		if (an.y > an.x && an.y > an.z) { uv = vL.xz; T = vec3(1, 0, 0); B = vec3(0, 0, 1); }
		else if (an.x > an.z) { uv = vL.zy; T = vec3(0, 0, 1); B = vec3(0, 1, 0); }
		else { uv = vL.xy; T = vec3(1, 0, 0); B = vec3(0, 1, 0); }
		if (vT > 16.5) { uv = uv.yx; vec3 z = T; T = B; B = z; }
		vec4 t = texture(u_tex, vec3(uv * sc, ly));
		vec2 g = t.xy * 2.0 - 1.0;
		N = normalize(N + (T * g.x + B * g.y) * moc_w(ly));
		ao = mix(1.0, t.w, 0.85);
		alb *= mix(0.4, 1.5, t.z);
	} else if (vT > 6.5 && vT < 7.5) {
		vec2 u = vP.xz + vP.y * vec2(0.37, 0.61);
		alb *= mix(0.6, 1.35, texture(u_tex, vec3(u * 1.35, 2.0)).z) * mix(0.62, 1.35, texture(u_tex, vec3(u.yx * 3.1, 2.0)).z);
	} else if (vT > 5.5 && vT < 6.5) {
		vec4 tx = texture(u_map, UV);
		if (tx.a < 0.45) { discard; }
		alb = pow(tx.rgb, vec3(2.2));
		alb = max(vec3(0.0), mix(vec3(dot(alb, vec3(0.3, 0.59, 0.11))), alb, 1.08)) * vec3(1.6, 1.95, 1.65) * vC;
		vec3 dx = dFdx(vP), dy = dFdy(vP);
		vec2 du = dFdx(UV), dv = dFdy(UV);
		vec3 px = cross(dy, N), py = cross(N, dx), T = px * du.x + py * dv.x, B = px * du.y + py * dv.y;
		float k = max(dot(T, T), dot(B, B));
		if (k > 1e-14) {
			k = 1.0 / sqrt(k);
			vec3 m = texture(u_nmap, UV).xyz * 2.0 - 1.0;
			N = normalize(T * k * m.x + B * k * m.y + N * max(m.z, 0.3));
		}
		vec3 q = tx.rgb;
		dod = q * q * smoothstep(0.22, 0.5, min(q.g, q.b) - q.r) * 2.4;
		if (vM.z > 0.012 && vM.z < 0.03) {
			dod += pow(q, vec3(2.0)) * vec3(1.0, 0.8, 0.7) * smoothstep(0.34, 0.62, q.r - max(q.g, q.b)) * (2.1 + 0.6 * sin(g_czas * 1.7 + vP.y * 2.0));
		}
	}
	float a = max(ro * ro, 0.03);
	vec3 F0 = mix(vec3(0.04), alb, me), dif = alb * (1.0 - me);
	vec3 c = mix(g_gnd, g_sky, N.y * 0.5 + 0.5) * (dif + F0 * 0.6) * ao;
	c += lampy(vP, N, V, dif, F0, a, ao);
	float fr = pow(1.0 - max(dot(N, V), 0.0), 3.0);
	c += fr * i_obrys * g_sky * 1.6 * (dif + 0.15);
	c += vC * vM.z * vM.z * 9.0;
	if (vT > 4.5 && vT < 5.5) { c += i_zar * (0.35 + fr * 1.5); }
	c += dod + i_blysk * (0.35 + fr) + edge * vec3(5.0, 1.3, 0.25);
	float mg = 1.0 - smoothstep(g_fogr.x, g_fogr.y, length(vP.xz - g_cel.xz));
	l_dif = dif * mg;
	l_f0 = F0 * mg;
	l_a = a;
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (i_studio > 0.5) {
		vec3 s = mix(vec3(0.10, 0.08, 0.075), vec3(0.24, 0.25, 0.29), N.y * 0.5 + 0.5) * (dif + F0 * 0.6) * ao;
		s += brdf(N, V, normalize(vec3(0.55, 0.75, 0.85)), dif, F0, a) * vec3(1.65, 1.42, 1.18) * ao;
		s += brdf(N, V, normalize(vec3(-0.9, 0.35, 0.35)), dif, F0, a) * vec3(0.36, 0.43, 0.62) * ao;
		s += brdf(N, V, normalize(vec3(-0.4, 0.6, -0.9)), dif, F0, a) * vec3(1.7, 0.8, 0.36);
		s += fr * vec3(0.16, 0.17, 0.2) * (dif + 0.15) + vC * vM.z * vM.z * 9.0 + dod;
		if (vT > 4.5 && vT < 5.5) { s += i_zar * (0.35 + fr * 1.5); }
		l_dif = vec3(0.0);
		l_f0 = vec3(0.0);
		EMISSION = s;
	} else {
		EMISSION = mgla(c, vP, 0.0);
	}
}

void light() {
	DIFFUSE_LIGHT += brdf(NORMAL, VIEW, LIGHT, l_dif, l_f0, l_a) * g_slonce * ATTENUATION;
}
