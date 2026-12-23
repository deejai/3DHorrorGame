shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// The demon: old skin and cloth that take the light of the room, a cold outline, and eyes that light up by themselves.
// Her hem frays away into the air.

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D stains : filter_linear_mipmap, repeat_enable;

uniform vec3 colour : source_color = vec3(1.0);
uniform float bumps : hint_range(0.0, 3.0) = 1.1;
uniform float through : hint_range(0.0, 1.0) = 0.35; // how much light shines through her skirt and hair
group_uniforms glow;
uniform vec3 outline_colour : source_color = vec3(0.45, 0.62, 0.85);
uniform float outline : hint_range(0.0, 2.0) = 0.16;
uniform vec3 eye_colour : source_color = vec3(0.86, 0.95, 1.0);
uniform float eyes : hint_range(0.0, 20.0) = 5.0;
group_uniforms hem;
uniform float hem_height = 0.3; // of the model, where her skirt starts to fray
uniform float drift = 0.12; // how fast it moves

// The middles of the pupils in her texture
const vec2 LEFT_EYE = vec2(0.5291, 0.3245);
const vec2 RIGHT_EYE = vec2(0.5818, 0.3235);
const vec2 PUPIL = vec2(0.0074, 0.0054);

varying vec3 spot;

void vertex() {
    spot = VERTEX;
}

void fragment() {
    vec4 skin = texture(albedo_texture, UV);

    float low = smoothstep(hem_height, 0.0, spot.y);
    float smoke = texture(stains, vec2(spot.x + spot.z, spot.y * 0.6 - TIME * drift) * 1.7).r;
    float worn = skin.a - low * smoothstep(0.75, 0.25, smoke) * 0.7;
    if (worn < 0.5)
        discard;

    ALBEDO = skin.rgb * colour * mix(1.0, 0.6, low);
    NORMAL_MAP = texture(normal_texture, UV).xyz;
    NORMAL_MAP_DEPTH = bumps;
    ROUGHNESS = 0.72;
    SPECULAR = 0.35;
    BACKLIGHT = skin.rgb * through;

    float edge = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.0);
    float pupils = smoothstep(1.0, 0.45, min(length((UV - LEFT_EYE) / PUPIL), length((UV - RIGHT_EYE) / PUPIL)));
    EMISSION = outline_colour * edge * outline + skin.rgb * 0.018 + eye_colour * pupils * eyes;
}
