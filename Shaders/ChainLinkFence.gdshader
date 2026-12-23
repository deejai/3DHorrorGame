shader_type spatial;
render_mode cull_disabled;
// Chain-link, drawn as wires instead of a picture: it stays sharp up close and turns into a thin haze far away.
// One UV unit is a panel of 1.2 m.

uniform vec4 albedo : source_color = vec4(1.0);

uniform bool use_draw_range;
uniform float draw_range_start: hint_range(0.0, 1.0, 0.01);
uniform float draw_range_end: hint_range(0.0, 1.0, 0.01);

const float DIAMONDS = 17.0; // in one panel
const float THICKNESS = 0.045; // of a wire, where 1 is the distance between two wires

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	vec4 r = fract(sin(vec4(dot(cell, vec2(12.99, 78.23)), dot(cell + vec2(1.0, 0.0), vec2(12.99, 78.23)), dot(cell + vec2(0.0, 1.0), vec2(12.99, 78.23)), dot(cell + vec2(1.0), vec2(12.99, 78.23)))) * 43758.5);
	return mix(mix(r.x, r.y, f.x), mix(r.z, r.w, f.x), f.y);
}

// How much of this pixel the wire covers. t is 0 in the middle of a wire
float wire(float t, float blur) {
	float d = abs(fract(t + 0.5) - 0.5);
	float near = clamp((THICKNESS - d) / blur + 0.5, 0.0, 1.0);
	return mix(near, THICKNESS * 2.0, smoothstep(0.3, 0.8, blur));
}

void fragment() {
	vec2 p = UV * DIAMONDS;
	// The wires are bent where they hook into each other
	float bend = 0.035 * sin(p.y * TAU);
	float a = p.x + p.y + bend;
	float b = p.x - p.y + bend;
	float one = wire(a, max(length(vec2(dFdx(p.x + p.y), dFdy(p.x + p.y))), 0.0001));
	float two = wire(b, max(length(vec2(dFdx(p.x - p.y), dFdy(p.x - p.y))), 0.0001));

	float rust = smoothstep(0.42, 0.7, noise(vec2(place.x + place.z, place.y * 2.0) * 1.9) * 0.6 + noise(vec2(place.x - place.z, place.y * 0.5) * 0.55) * 0.55);
	ALBEDO = albedo.rgb * mix(vec3(0.3, 0.31, 0.31), vec3(0.13, 0.07, 0.04), rust);
	METALLIC = mix(0.55, 0.1, rust);
	ROUGHNESS = mix(0.45, 0.9, rust);
	ALPHA = max(one, two);

	if (use_draw_range && (UV.y < draw_range_start || UV.y > draw_range_end)) {
		ALPHA = 0.0;
	}
}
