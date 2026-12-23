shader_type spatial;
render_mode cull_disabled; // the leaf is a single sheet in places
// A door leaf with four sunk panels, drawn on the flat slab of the model. Everything is measured on the
// door itself, so it moves with the door.

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stains : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 colour : source_color = vec3(1.0);
uniform float saturation : hint_range(0.0, 1.0) = 0.8;
uniform float metres : hint_range(0.1, 5.0) = 1.4;
uniform float bumps : hint_range(0.0, 3.0) = 1.0;
uniform float dirt : hint_range(0.0, 1.0) = 0.6;
group_uniforms panels;
uniform bool has_panels = true;
uniform vec2 leaf = vec2(0.86, 2.01); // width and height
uniform vec2 across = vec2(1.0, 0.0); // which way the width runs in the model (x, z), from the hinge

varying vec3 spot;
varying vec3 flat_normal;

// x: sinks towards the middle of the panel, zw: which way the edge leans
vec4 panel(vec2 p, vec2 from, vec2 to) {
    vec2 middle = (from + to) * 0.5;
    vec2 d = abs(p - middle) - (to - from) * 0.5;
    float inside = -max(d.x, d.y);
    vec2 lean = d.x > d.y ? vec2(sign(p.x - middle.x), 0.0) : vec2(0.0, sign(p.y - middle.y));
    float edge = step(0.0, inside) * (1.0 - smoothstep(0.0, 0.028, inside));
    float raised = step(0.055, inside) * (1.0 - smoothstep(0.055, 0.075, inside));
    return vec4(inside, edge, lean * (raised * 0.7 - edge));
}

void vertex() {
    spot = VERTEX;
    flat_normal = NORMAL;
}

void fragment() {
    vec3 n = normalize(flat_normal) * (FRONT_FACING ? 1.0 : -1.0);
    vec3 wide = vec3(across.x, 0.0, across.y);
    vec2 p = vec2(dot(spot, wide), spot.y);
    bool face = abs(dot(n, wide)) < 0.5 && abs(n.y) < 0.5;
    vec3 along = face ? wide : normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(0.0001));
    if (!face)
        p.x = dot(spot, along);

    vec2 uv = p.yx * vec2(-1.0, 1.0) / metres; // the grain runs up the door
    vec3 albedo = texture(albedo_texture, uv).rgb;
    albedo = mix(vec3(dot(albedo, vec3(0.299, 0.587, 0.114))), albedo, saturation) * colour;
    vec3 orm = texture(orm_texture, uv).rgb;
    vec3 grain = texture(normal_texture, uv).xyz * 2.0 - 1.0;
    vec2 tilt = vec2(grain.y, -grain.x) * bumps;

    if (has_panels && face) {
        float side = 0.115;
        float middle = leaf.x * 0.5;
        vec4 low = p.x < middle ? panel(p, vec2(side, 0.22), vec2(middle - 0.05, 0.88)) : panel(p, vec2(middle + 0.05, 0.22), vec2(leaf.x - side, 0.88));
        vec4 high = p.x < middle ? panel(p, vec2(side, 1.10), vec2(middle - 0.05, leaf.y - 0.14)) : panel(p, vec2(middle + 0.05, 1.10), vec2(leaf.x - side, leaf.y - 0.14));
        vec4 sunk = p.y < 1.0 ? low : high;
        tilt += sunk.zw * 1.1;
        // Dust and shadow gather in the groove
        albedo *= 1.0 - 0.55 * smoothstep(0.02, 0.0, abs(sunk.x - 0.012));
        orm.r *= 1.0 - 0.6 * smoothstep(0.03, 0.0, abs(sunk.x - 0.01));
    }

    // Worn around the handle, scuffed at the bottom
    float fine = 1.0 - texture(stains, p / 0.8).r;
    float low_down = smoothstep(0.5, 0.0, p.y);
    float grime = smoothstep(0.2, 0.65, fine) * (0.35 + low_down * 0.65) * dirt;
    albedo *= mix(vec3(1.0), vec3(0.3, 0.25, 0.2), grime);

    ALBEDO = albedo;
    ROUGHNESS = clamp(orm.g * 0.8 + grime * 0.2, 0.15, 1.0);
    AO = orm.r;
    SPECULAR = 0.45;
    vec3 model_normal = normalize(along * tilt.x + vec3(0.0, 1.0, 0.0) * tilt.y + n);
    if (abs(n.y) > 0.5)
        model_normal = n;
    NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(model_normal, 0.0)).xyz);
}
