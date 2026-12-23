shader_type spatial;
// The street: cracked asphalt with repairs, a worn dashed line, dirt and water along the kerbs.
// UV is the place in metres: x along the street, y across it from one kerb to the other.

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stains : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float width = 6.4;
uniform vec3 paint : source_color = vec3(0.62, 0.6, 0.52);
uniform float wetness : hint_range(0.0, 1.0) = 0.6;
uniform float bumps : hint_range(0.0, 3.0) = 1.0;
uniform vec3 water_shine : source_color = vec3(0.13, 0.16, 0.24);

varying vec2 place;

void vertex() {
	place = UV;
}

float blot(vec2 where) {
	return (texture(stains, where).r - 0.62) * 3.0;
}

// 1 inside the box, 0 outside
float box(vec2 where, vec2 middle, vec2 size) {
	vec2 d = abs(where - middle) - size * 0.5;
	return 1.0 - smoothstep(-0.02, 0.02, max(d.x, d.y));
}

void fragment() {
	float big = blot(place / 9.0);
	float middle = blot(place.yx / 3.3 + 0.2);
	float small = blot(place / 0.9);

	// The cracks in the scan run along the street
	vec2 uv = place.yx / 2.6;
	vec3 albedo = texture(albedo_texture, uv).rgb;
	vec2 bump = texture(normal_texture, uv).xy * 2.0 - 1.0;
	bump = vec2(-bump.y, -bump.x) * bumps;

	// Where the pipes were dug up and closed again: smoother, darker, with a seam of tar
	vec2 wave = place + vec2(middle, small) * 0.03;
	float repair = max(max(box(wave, vec2(7.4, 2.4), vec2(1.1, 5.4)), box(wave, vec2(-3.2, 4.9), vec2(3.6, 1.5))), box(wave, vec2(-19.0, 3.0), vec2(1.3, 7.0)));
	float seam = max(max(box(wave, vec2(7.4, 2.4), vec2(1.24, 5.54)), box(wave, vec2(-3.2, 4.9), vec2(3.74, 1.64))), box(wave, vec2(-19.0, 3.0), vec2(1.44, 7.0))) - repair;
	albedo = mix(albedo, vec3(0.022, 0.023, 0.025) + albedo * 0.35, repair);
	albedo = mix(albedo, vec3(0.008), clamp(seam, 0.0, 1.0) * 0.8);
	bump *= 1.0 - repair * 0.5;
	albedo *= 0.8 + big * 0.25 + middle * 0.2;

	float dash = step(fract(place.x / 9.0 + 0.23), 0.34) * (1.0 - smoothstep(0.055, 0.075, abs(place.y - width * 0.5 + small * 0.006)));
	float left_over = smoothstep(-0.35, 0.5, middle * 0.8 + small * 0.9 + (albedo.g - 0.03) * 3.0) * (1.0 - repair);
	albedo = mix(albedo, paint * (0.55 + albedo * 3.0), dash * left_over * 0.75);

	// Leaves and silt collect against the kerb
	float side = min(place.y, width - place.y);
	float silt = 1.0 - smoothstep(0.05, 0.62, side + middle * 0.16 + small * 0.07);
	vec3 dirt = texture(dirt_texture, place / 1.7).rgb;
	albedo = mix(albedo, dirt * 0.75, silt);

	float water = smoothstep(0.38, 0.5, (1.0 - smoothstep(0.15, 1.5, side)) * 0.42 - big * 0.24 - middle * 0.14);
	float wet = max(water, wetness * (0.6 - 0.3 * middle));
	albedo *= mix(1.0, 0.5, clamp(wet, 0.0, 1.0));

	ALBEDO = clamp(albedo, 0.0, 1.0);
	ROUGHNESS = mix(clamp(texture(orm_texture, uv).g * mix(1.0, 0.55, wet), 0.2, 1.0), 0.12, water);
	// There is no sky to mirror, so the water gets some of its colour, most of it far away
	EMISSION = water_shine * water * mix(0.03, 1.0, pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 4.0));
	SPECULAR = 0.5;
	bump *= 1.0 - water;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(bump.x, 1.0, bump.y)), 0.0)).xyz);
}
