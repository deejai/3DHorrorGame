shader_type spatial;
render_mode unshaded, shadows_disabled;
// A cable that never gets thinner than about a pixel, so it doesn't break up into dots far away

uniform vec3 colour : source_color = vec3(0.02, 0.022, 0.028);
uniform float least = 0.0011; // of the distance

void vertex() {
	float away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * max(0.0, away * least - 0.011);
}

void fragment() {
	ALBEDO = colour;
}
