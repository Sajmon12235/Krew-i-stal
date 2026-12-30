global uniform float g_czas;
global uniform int g_nl;
global uniform vec3 g_wl;
global uniform vec3 g_st;
global uniform vec3 g_cloth;
global uniform vec3 g_torch;
global uniform vec3 g_top;
global uniform vec3 g_sky;
global uniform vec3 g_gnd;
global uniform vec3 g_fog;
global uniform vec3 g_lava;
global uniform vec3 g_slonce;
global uniform vec3 g_cel;
global uniform vec2 g_fogr;
global uniform float g_ciecie;
global uniform vec4 g_lp0;
global uniform vec4 g_lc0;
global uniform vec4 g_lp1;
global uniform vec4 g_lc1;
global uniform vec4 g_lp2;
global uniform vec4 g_lc2;
global uniform vec4 g_lp3;
global uniform vec4 g_lc3;
global uniform vec4 g_lp4;
global uniform vec4 g_lc4;
global uniform vec4 g_lp5;
global uniform vec4 g_lc5;
global uniform vec4 g_lp6;
global uniform vec4 g_lc6;
global uniform vec4 g_lp7;
global uniform vec4 g_lc7;

vec3 brdf(vec3 N, vec3 V, vec3 L, vec3 alb, vec3 F0, float a) {
	float nl = max(dot(N, L), 0.0);
	if (nl <= 0.0) { return vec3(0.0); }
	vec3 H = normalize(V + L);
	float nh = max(dot(N, H), 0.0), vh = max(dot(V, H), 0.0);
	float a2 = a * a, d = nh * nh * (a2 - 1.0) + 1.0;
	float D = a2 / (d * d);
	vec3 F = F0 + (1.0 - F0) * pow(1.0 - vh, 5.0);
	return nl * (alb + F * D * 0.25 / max(0.1, vh * vh * (a + 0.5) * 2.0));
}

vec3 lampa(vec4 lp, vec4 lc, vec3 P, vec3 N, vec3 V, vec3 dif, vec3 F0, float a, float ao) {
	vec3 L = lp.xyz - P;
	float d = length(L);
	float f = max(0.0, 1.0 - (d / lp.w) * (d / lp.w));
	if (f <= 0.0) { return vec3(0.0); }
	return brdf(N, V, L / d, dif, F0, a) * lc.rgb * (f * f / (1.0 + d * d * 0.16)) * ao;
}

vec3 lampy(vec3 P, vec3 N, vec3 V, vec3 dif, vec3 F0, float a, float ao) {
	vec3 c = vec3(0.0);
	if (g_nl > 0) { c += lampa(g_lp0, g_lc0, P, N, V, dif, F0, a, ao); }
	if (g_nl > 1) { c += lampa(g_lp1, g_lc1, P, N, V, dif, F0, a, ao); }
	if (g_nl > 2) { c += lampa(g_lp2, g_lc2, P, N, V, dif, F0, a, ao); }
	if (g_nl > 3) { c += lampa(g_lp3, g_lc3, P, N, V, dif, F0, a, ao); }
	if (g_nl > 4) { c += lampa(g_lp4, g_lc4, P, N, V, dif, F0, a, ao); }
	if (g_nl > 5) { c += lampa(g_lp5, g_lc5, P, N, V, dif, F0, a, ao); }
	if (g_nl > 6) { c += lampa(g_lp6, g_lc6, P, N, V, dif, F0, a, ao); }
	if (g_nl > 7) { c += lampa(g_lp7, g_lc7, P, N, V, dif, F0, a, ao); }
	return c;
}

vec3 mgla(vec3 c, vec3 P, float stat) {
	float dd = length(P.xz - g_cel.xz);
	c = mix(c, g_fog, smoothstep(g_fogr.x, g_fogr.y, dd));
	return c * mix(1.0, 0.55, stat * smoothstep(3.0, 11.0, dd) * step(g_fogr.x, 9.0));
}

// ---------- faktury ----------
// 1-5 kamień i skóra bohaterów, 10 kość, 11 tkanina, 12 metal, 13 drewno, 14 skóra stworów, 17 drewno w poprzek
bool faktura(float t) { return (t > 0.5 && t < 5.5) || (t > 9.5 && t < 14.5) || t > 16.5; }
float warstwa(float t) { return t > 9.5 ? (t > 16.5 ? 7.0 : t - 6.0) : min(t, 4.0) - 1.0; }
float skala_w(float ly) {
	if (ly < 3.5) { return ly < 0.5 ? 0.16 : (ly < 1.5 ? 0.24 : (ly < 2.5 ? 0.3 : 0.8)); }
	return ly < 4.5 ? 1.3 : (ly < 5.5 ? 1.5 : (ly < 6.5 ? 1.0 : (ly < 7.5 ? 0.7 : 1.15)));
}
float moc_w(float ly) { return ly < 2.5 ? 1.3 : (ly < 3.5 ? 0.6 : (ly < 5.5 ? 0.9 : 1.1)); }
