shader_type spatial;
// The yard and the lots around it: leaf litter, thin dead grass, mud and standing water.
// UV is the place in metres. Vertex colour says what lies where: red mud, green leaves, blue water.

uniform sampler2D leaves_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaves_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lawn_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lawn_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stains : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 colour : source_color = vec3(1.0);
uniform float bumps : hint_range(0.0, 3.0) = 1.2;
uniform vec3 water_shine : source_color = vec3(0.13, 0.16, 0.24);
uniform float damp : hint_range(0.0, 1.0) = 0.5; // how much the bare ground shines

varying vec2 place;
varying vec3 facing;

void vertex() {
	place = UV;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float blot(vec2 where) {
	return (texture(stains, where).r - 0.62) * 3.0;
}

void fragment() {
	// Three sizes of blots, so no patch looks like another one
	float big = blot(place / 13.0);
	float middle = blot(vec2(-place.y, place.x) / 4.7 + 0.37);
	float small = blot(place / 1.3 + 0.11);

	vec2 turned = vec2(0.83 * place.x - 0.56 * place.y, 0.56 * place.x + 0.83 * place.y);
	vec3 leaves = texture(leaves_albedo, turned / 1.9).rgb;
	vec3 lawn = texture(lawn_albedo, place / 2.3).rgb;
	vec3 mud = texture(mud_albedo, place / 2.7 + 0.5).rgb;

	// Light bits stick out of the dark ones, so the edges follow the leaves and blades
	float leafy = smoothstep(0.35, 0.65, COLOR.g + big * 0.35 + middle * 0.3 + (leaves.g - 0.12) * 0.9);
	float muddy = smoothstep(0.35, 0.8, COLOR.r + middle * 0.28 + small * 0.14 - (lawn.g - 0.12) * 0.8);
	float water = smoothstep(0.52, 0.6, COLOR.b + big * 0.1 - middle * 0.22 - small * 0.07);

	vec3 albedo = mix(lawn, leaves, leafy);
	albedo = mix(albedo, mud, muddy);
	vec3 lawn_bump = texture(lawn_normal, place / 2.3).xyz * 2.0 - 1.0;
	vec3 leaves_bump = texture(leaves_normal, turned / 1.9).xyz * 2.0 - 1.0;
	leaves_bump.xy = vec2(0.83 * leaves_bump.x - 0.56 * leaves_bump.y, 0.56 * leaves_bump.x + 0.83 * leaves_bump.y);
	vec3 mud_bump = texture(mud_normal, place / 2.7 + 0.5).xyz * 2.0 - 1.0;
	vec2 bump = mix(mix(lawn_bump.xy, leaves_bump.xy, leafy), mud_bump.xy, muddy) * bumps * (1.0 - water);

	float wet = max(water, smoothstep(0.2, 0.9, COLOR.b + muddy * 0.5 - small * 0.1) * damp);
	albedo *= colour * (1.0 + 0.25 * middle + 0.2 * big) * mix(1.0, 0.55, wet);

	ALBEDO = clamp(albedo, 0.0, 1.0);
	ROUGHNESS = mix(mix(0.92, 0.5, wet), 0.12, water);
	EMISSION = water_shine * water * mix(0.03, 1.0, pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 4.0)); // the same as on the street
	SPECULAR = 0.4;
	vec3 n = normalize(facing);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(bump.x, 0.0, -bump.y) + n), 0.0)).xyz);
}
