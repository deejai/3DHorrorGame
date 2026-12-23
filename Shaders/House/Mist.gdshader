shader_type fog;
// Mist that lies on the ground and drifts along the street

uniform sampler2D stains : filter_linear_mipmap, repeat_enable;
uniform float thickness = 0.09;
uniform vec3 colour : source_color = vec3(0.8, 0.87, 1.0);

void fog() {
	vec2 where = WORLD_POSITION.xz * 0.045 + vec2(TIME * 0.004, TIME * 0.0017);
	float bank = clamp((textureLod(stains, where, 4.0).r - 0.5) * 3.2, 0.0, 1.0);
	float lying = 1.0 - smoothstep(0.0, 0.85, UVW.y);
	vec2 edge = smoothstep(vec2(0.0), vec2(0.12), UVW.xz) * smoothstep(vec2(0.0), vec2(0.12), 1.0 - UVW.xz);
	DENSITY = thickness * bank * lying * edge.x * edge.y;
	ALBEDO = colour;
}
