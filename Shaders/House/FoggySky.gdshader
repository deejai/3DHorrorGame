shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The dome round the street. It is so far away that the fog colours it completely.

void fragment() {
	ALBEDO = vec3(0.0);
}
