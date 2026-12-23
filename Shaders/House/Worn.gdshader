shader_type spatial;
// Floors, ceilings and anything else big and flat: a scan laid over the surface in metres, with stains and dirt on top.

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stains : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 colour : source_color = vec3(1.0);
uniform float saturation : hint_range(0.0, 1.0) = 1.0;
uniform float metres : hint_range(0.1, 5.0) = 2.0; // how wide one repeat is
uniform float turned : hint_range(0.0, 1.0) = 0.0; // 1: turned a quarter, for boards that run the other way
uniform float bumps : hint_range(0.0, 3.0) = 1.0;
uniform float shine : hint_range(0.0, 2.0) = 1.0; // above 1: smoother than the scan
group_uniforms wear;
uniform vec3 stain_colour : source_color = vec3(0.35, 0.26, 0.15);
uniform float stained : hint_range(0.0, 1.0) = 0.5;
uniform float dirt : hint_range(0.0, 1.0) = 0.5;

varying vec3 place;
varying vec3 facing;

void vertex() {
    place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
    vec3 n = normalize(facing);
    bool lying = abs(n.y) > 0.7;
    vec3 along = lying ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x));
    vec3 up = lying ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
    if (turned > 0.5) {
        vec3 swap = along;
        along = up;
        up = -swap;
    }

    vec2 where = vec2(dot(place, along), -dot(place, up));
    vec2 uv = where / metres;
    vec3 albedo = texture(albedo_texture, uv).rgb;
    albedo = mix(vec3(dot(albedo, vec3(0.299, 0.587, 0.114))), albedo, saturation) * colour;
    vec3 orm = texture(orm_texture, uv).rgb;
    vec3 bump = texture(normal_texture, uv).xyz * 2.0 - 1.0;
    bump.z = sqrt(max(0.0, 1.0 - dot(bump.xy, bump.xy)));

    float blot = 1.0 - texture(stains, where / 3.7 + 0.21).r;
    float fine = 1.0 - texture(stains, where / 0.9).r;
    float stain = smoothstep(0.40, 0.62, blot) * stained;
    float grime = smoothstep(0.25, 0.7, fine * 0.6 + blot * 0.6) * dirt;
    albedo *= mix(vec3(1.0), stain_colour * 1.3, stain);
    albedo *= mix(vec3(1.0), vec3(0.28, 0.24, 0.19), grime * 0.8);

    ALBEDO = albedo;
    ROUGHNESS = clamp(orm.g / shine + grime * 0.25 - stain * 0.12, 0.08, 1.0);
    AO = orm.r;
    SPECULAR = 0.45;
    vec3 world_normal = normalize(along * bump.x * bumps + up * bump.y * bumps + n * bump.z);
    NORMAL = normalize((VIEW_MATRIX * vec4(world_normal, 0.0)).xyz);
}
