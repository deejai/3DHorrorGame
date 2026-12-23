shader_type spatial;
render_mode unshaded, cull_back;

// The view up through the attic hatch, on a flat face. The ceiling has no real hole, so this follows
// each line of sight past the face: first to the four sides of the opening, then on to the rafters and the roof.

uniform sampler2D planks : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D beams : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 opening = vec2(0.55, 1.1);
uniform float depth = 0.34; // from the ceiling to the attic floor
uniform float ridge = 2.7; // height of the roof above the ceiling, and how steeply it falls away
uniform float steep = 0.8;
uniform vec3 candlelight : source_color = vec3(1.0, 0.56, 0.26);
uniform vec3 candles = vec3(0.4, 0.8, 1.7); // where they stand

varying vec3 place;
varying vec3 eye;

void vertex() {
	place = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

// How far along the ray the underside of the roof is, dropped by some height
float roof(vec3 from, vec3 ray, float drop) {
	float left = (ridge - drop + steep * from.x - from.y) / max(ray.y - steep * ray.x, 0.0001);
	float right = (ridge - drop - steep * from.x - from.y) / max(ray.y + steep * ray.x, 0.0001);
	return min(left, right);
}

void fragment() {
	vec3 ray = normalize(place - eye);
	ray.y = max(ray.y, 0.001);
	vec3 from = vec3(place.x, 0.0, place.z);
	vec3 to_side = (sign(ray) * vec3(opening.x, 0.0, opening.y) * 0.5 - from) / (ray + vec3(0.00001));
	bool long_side = to_side.x < to_side.z;
	vec3 hit = from + ray * min(to_side.x, to_side.z);

	vec3 wood;
	float light;
	if (hit.y < depth) {
		// A board on edge, with the attic floor lying on top of it
		float along = long_side ? hit.z : hit.x + 0.37;
		float up = hit.y / depth;
		wood = texture(beams, vec2(hit.y * 1.4 + 0.02, along * 1.4)).rgb * vec3(1.25, 0.9, 0.62);
		float lip = smoothstep(0.86, 0.87, up);
		wood = mix(wood, texture(planks, vec2(hit.y * 2.0, along)).rgb * 1.6, lip);
		// Light falls in from above, and a little comes up from the hall
		light = mix(0.10, 0.75, up * up) + 0.12 * exp(-hit.y * 16.0);
		light *= 1.0 - 0.75 * smoothstep(0.03, 0.0, abs(up - 0.865)) * (1.0 - lip);
		float corner = long_side ? opening.y * 0.5 - abs(hit.z) : opening.x * 0.5 - abs(hit.x);
		light *= 0.45 + 0.55 * smoothstep(0.0, 0.12, corner);
		light *= long_side ? (hit.x < 0.0 ? 1.0 : 0.6) : (hit.z < 0.0 ? 1.0 : 0.5);
	} else {
		float under = roof(from, ray, 0.2);
		vec3 low = from + ray * under;
		float bay = abs(fract(low.z / 0.6 + 0.2) - 0.5) * 0.6;
		if (bay < 0.05) {
			hit = low;
			wood = texture(beams, vec2(low.z * 0.9, low.x * 0.9)).rgb * vec3(1.1, 0.88, 0.7);
			light = 1.15;
		} else {
			hit = from + ray * roof(from, ray, 0.0);
			wood = texture(planks, vec2(hit.x * 0.9, hit.z * 0.55)).rgb;
			float beside = abs(fract(hit.z / 0.6 + 0.2) - 0.5) * 0.6;
			light = 0.35 + 0.65 * smoothstep(0.05, 0.2, beside);
		}
		float far = distance(hit, candles);
		light *= 3.4 / (1.0 + far * far * 1.4);
	}
	ALBEDO = wood * candlelight * light;
}
