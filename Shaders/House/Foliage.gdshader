shader_type spatial;
render_mode cull_disabled;
// Leaves, moss and weeds cut out of a picture. They stir a little in the wind.
// Vertex colour: rgb is the tint, alpha is how far that corner moves.

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 colour : source_color = vec3(1.0);
uniform float cut : hint_range(0.0, 1.0) = 0.4;
uniform float sway = 0.05; // metres
uniform float speed = 0.7;
uniform vec3 shine_through : source_color = vec3(0.1);

void vertex() {
	vec3 where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = where.x * 0.7 + where.z * 0.9;
	float gust = 0.6 + 0.4 * sin(TIME * speed * 0.37 + phase * 0.2);
	vec3 push = vec3(sin(TIME * speed + phase), 0.0, cos(TIME * speed * 0.83 + phase * 1.3)) * sway * gust * COLOR.a;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(push, 0.0)).xyz;
}

void fragment() {
	// The normals of a card point up or outwards on purpose, so both sides catch the same light
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}

	vec4 piece = texture(picture, UV);
	ALBEDO = piece.rgb * colour * COLOR.rgb;

	// Thin threads would vanish in the distance, so they get thicker there
	vec2 size = vec2(textureSize(picture, 0));
	float away = max(0.0, 0.5 * log2(max(dot(dFdx(UV) * size, dFdx(UV) * size), dot(dFdy(UV) * size, dFdy(UV) * size))));
	ALPHA = clamp(piece.a * (1.0 + away * 0.1), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = cut;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	BACKLIGHT = shine_through;
}
