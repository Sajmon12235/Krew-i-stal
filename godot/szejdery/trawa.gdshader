shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, skip_vertex_transform;
// Niska trawa: jeden wzór kępek na każdy kawałek lasu, mapa mówi, gdzie naprawdę rośnie.
#include "res://szejdery/wspolne.gdshaderinc"

uniform sampler2D u_maska : filter_linear, repeat_disable;
uniform sampler2DArray u_tex : filter_linear_mipmap, repeat_enable;

varying vec3 vP;
varying vec3 vN;
varying vec3 vE;
varying vec3 vD;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float m = textureLod(u_maska, o.xz / 200.0, 0.0).r;
	float los = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 4375.85);
	float r = smoothstep(0.22, 0.72, m + (los - 0.5) * 0.5);
	float t = COLOR.a;
	float n = textureLod(u_tex, vec3(o.xz * 0.07, 2.0), 2.0).z, s = textureLod(u_tex, vec3(o.zx * 0.043 + 0.4, 2.0), 2.0).z;
	vec3 v = VERTEX;
	v.y *= r * mix(0.55, 1.45, smoothstep(0.3, 0.7, n));
	vec3 P = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	if (r < 0.06) { P = o - vec3(0.0, 0.5, 0.0); }
	float w = t * t * 0.07;
	P.xz += w * vec2(sin(g_czas * 1.5 + o.x * 0.6 + o.z * 0.35) + 0.4 * sin(g_czas * 3.7 + o.x * 2.0), 0.8 * cos(g_czas * 1.2 + o.z * 0.5));
	vec2 d = P.xz - g_cel.xz; // trawa rozchyla się pod nogami
	float l = length(d), g = t * smoothstep(0.75, 0.15, l);
	P.xz += d / max(l, 0.05) * g * 0.16;
	P.y *= 1.0 - 0.55 * g;
	vP = P;
	vec3 N = normalize(mat3(MODEL_MATRIX) * NORMAL + vec3(0.0, 0.6, 0.0));
	vN = (VIEW_MATRIX * vec4(N, 0.0)).xyz;
	vec3 c = mix(vec3(0.050, 0.074, 0.016), vec3(0.098, 0.088, 0.030), smoothstep(0.48, 0.72, s) * 0.75) * 2.0 * COLOR.rgb * COLOR.rgb;
	vec3 V = normalize(CAMERA_POSITION_WORLD - P);
	vE = mix(g_gnd, g_sky, 0.9) * c * mix(0.6, 1.0, t) + lampy(P, N, V, c, vec3(0.02), 0.8, 1.0);
	vD = c * (1.0 - smoothstep(g_fogr.x, g_fogr.y, length(P.xz - g_cel.xz)));
	VERTEX = (VIEW_MATRIX * vec4(P, 1.0)).xyz;
	NORMAL = vN;
}

void fragment() {
	NORMAL = normalize(vN);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = mgla(vE, vP, 1.0);
}

void light() {
	DIFFUSE_LIGHT += vD * (0.3 + 0.7 * max(dot(NORMAL, LIGHT), 0.0)) * g_slonce * ATTENUATION;
}
