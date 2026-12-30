shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap;
uniform float bieg = 0.0;
void vertex() {
	float s = COLOR.r;
	float f = sin(TIME * (2.2 + bieg * 5.0) + VERTEX.y * 3.0 + VERTEX.x * 1.7);
	VERTEX.z -= s * s * (0.10 + bieg * 0.75) + s * f * (0.035 + bieg * 0.06);
	VERTEX.y += s * s * bieg * 0.16;
	VERTEX.x += s * sin(TIME * 1.7 + VERTEX.y * 2.0) * 0.03;
}
void fragment() {
	ALBEDO = texture(tex, UV).rgb;
	NORMAL_MAP = texture(nrm, UV).rgb;
	ROUGHNESS = 0.85;
}
