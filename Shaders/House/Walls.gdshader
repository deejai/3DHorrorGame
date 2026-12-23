shader_type spatial;
// Every inside wall of the house. The wall works out which room it faces from where it stands,
// so one material gives each room its own paper, paint or tiles, with skirting, panelling, damp and dirt.

// Layers of the three wall textures, top to bottom (tools/house_textures/build.py)
const int WALLPAPER = 0;
const int PEELING = 1;
const int PLASTER = 2;
const int MOULD = 3;
const int TILES = 4;
const int PANELS = 5;

uniform sampler2DArray walls_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray walls_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray walls_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stains : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patterns : filter_linear_mipmap_anisotropic, repeat_enable; // red: damask, green: nursery

group_uniforms colours;
uniform vec3 hall_colour : source_color = vec3(0.50, 0.47, 0.33);
uniform vec3 master_colour : source_color = vec3(0.46, 0.21, 0.20);
uniform vec3 kids_colour : source_color = vec3(0.47, 0.55, 0.56);
uniform vec3 office_colour : source_color = vec3(0.33, 0.40, 0.34);
uniform vec3 kitchen_colour : source_color = vec3(0.60, 0.56, 0.42);
uniform vec3 laundry_colour : source_color = vec3(0.55, 0.53, 0.47);
uniform vec3 bathroom_colour : source_color = vec3(0.50, 0.58, 0.52);
uniform vec3 tile_colour : source_color = vec3(0.68, 0.72, 0.66);
uniform vec3 panel_colour : source_color = vec3(0.30, 0.19, 0.13);
uniform vec3 skirting_colour : source_color = vec3(0.24, 0.17, 0.12);
uniform vec3 damp_colour : source_color = vec3(0.42, 0.34, 0.20);
group_uniforms wear;
uniform float damp : hint_range(0.0, 1.0) = 0.75;
uniform float dirt : hint_range(0.0, 1.0) = 0.8;
uniform float bumps : hint_range(0.0, 3.0) = 1.2;
group_uniforms;
uniform vec3 house_origin = vec3(1.86232, -1.08413, 0.184434); // where Game.tscn puts the house

const float UPSTAIRS = 2.5;
const float SKIRTING = 0.13;

varying vec3 place;
varying vec3 facing;

struct Look {
    int upper;
    int lower; // -1: nothing below, the upper covering goes all the way down
    float rail; // height of the edge between them
    vec3 colour;
    vec3 lower_colour;
    vec2 pattern; // damask, nursery
    float damp;
};

Look room_at(vec3 p) {
    // No panelling and no pattern unless a room asks for it
    Look look = Look(PLASTER, -1, 0.0, hall_colour, panel_colour, vec2(0.0), 1.0);

    bool master = (p.z > 3.45 && p.x > -1.73) || (p.x > -0.12 && p.z > max(-1.9, -1.15 - (p.x + 0.12)));
    bool kids = p.x < -1.73 && p.z > max(-1.85, -1.85 + (p.x + 2.42) * 1.04);

    if (p.y > UPSTAIRS - 0.05) {
        if (p.x < -2.42 && p.z < -1.85) {
            look.upper = PEELING; look.lower = TILES; look.rail = 1.3; look.colour = bathroom_colour; look.lower_colour = tile_colour; look.damp = 1.3;
        } else if (p.x > 0.62 && p.z < -1.9) {
            look.lower = PANELS; look.rail = 0.9; look.colour = office_colour;
        } else if (kids) {
            look.upper = WALLPAPER; look.colour = kids_colour; look.pattern = vec2(0.0, 1.0);
        } else if (master) {
            look.upper = WALLPAPER; look.colour = master_colour; look.pattern = vec2(1.0, 0.0);
        } else {
            look.upper = WALLPAPER; look.lower = PANELS; look.rail = 0.9; look.pattern = vec2(1.0, 0.0);
        }
        return look;
    }

    if (p.z < -2.2) {
        look.upper = PEELING; look.lower = TILES; look.rail = 1.3; look.colour = kitchen_colour; look.lower_colour = tile_colour;
    } else if (p.x < -1.73 && p.z < -0.16) {
        look.upper = MOULD; look.colour = laundry_colour; look.damp = 1.4;
    } else if (p.x < -1.73 && p.z < 3.2) {
        look.upper = MOULD; look.lower = TILES; look.rail = 1.3; look.colour = bathroom_colour; look.lower_colour = tile_colour; look.damp = 1.3;
    } else if (p.x < -0.2 && p.z < -1.1) {
        look.upper = MOULD; look.colour = laundry_colour;
    } else {
        look.upper = WALLPAPER; look.lower = PANELS; look.rail = 0.9; look.pattern = vec2(1.0, 0.0);
    }
    return look;
}

// How wide one repeat of a layer is, in metres
float width_of(int layer) {
    if (layer == WALLPAPER) return 2.5;
    if (layer == TILES) return 1.2;
    if (layer == PANELS) return 1.5;
    return 1.9;
}

// The average colour of a layer, so that a room's colour is the colour you get
vec3 average_of(int layer) {
    if (layer == WALLPAPER) return vec3(0.184, 0.147, 0.112);
    if (layer == PEELING) return vec3(0.40, 0.38, 0.37);
    if (layer == PLASTER) return vec3(0.407, 0.366, 0.352);
    if (layer == MOULD) return vec3(0.231, 0.212, 0.171);
    if (layer == TILES) return vec3(0.638, 0.723, 0.745);
    return vec3(0.030, 0.014, 0.012);
}

void vertex() {
    place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - house_origin;
    facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
    vec3 n = normalize(facing);
    bool flat_top = abs(n.y) > 0.7;
    vec3 along = flat_top ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x));
    vec3 up = flat_top ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);

    float height = place.y - (place.y > UPSTAIRS - 0.05 ? UPSTAIRS : 0.0);
    Look look = room_at(place + n * 0.08);
    bool below = look.lower >= 0 && height < look.rail;
    int layer = below ? look.lower : look.upper;

    // Panels are lined up with the skirting, tiles with the rail
    float start = below && layer == PANELS ? SKIRTING + 0.02 : look.rail;
    vec2 metres = vec2(dot(place, along), start - dot(place - vec3(0.0, place.y - height, 0.0), up));
    vec3 uv = vec3(metres / width_of(layer), float(layer));

    vec3 albedo = texture(walls_albedo, uv).rgb;
    vec3 bump = texture(walls_normal, uv).xyz * 2.0 - 1.0;
    vec3 orm = texture(walls_orm, uv).rgb;
    vec3 colour = below ? look.lower_colour : look.colour;
    albedo = mix(vec3(1.0), albedo / average_of(layer), layer == PANELS ? 0.7 : 0.9) * colour;
    float rough = orm.g;

    // Printed paper: the motif is darker and has a slight sheen, and is lost where the paper has worn through
    if (!below && look.pattern.x + look.pattern.y > 0.0) {
        float motif = dot(vec2(texture(patterns, metres / vec2(0.56, 0.75)).r, texture(patterns, metres / 0.72).g), look.pattern);
        motif *= smoothstep(1.9, 0.9, dot(albedo / colour, vec3(0.333)));
        albedo *= mix(vec3(1.0), look.pattern.y > 0.0 ? vec3(0.42, 0.36, 0.34) : vec3(0.50, 0.47, 0.45), motif);
        rough = mix(rough, 0.55, motif * 0.7);
    }

    // Damp comes down from the ceiling in streaks and up from the floor
    float blot = 1.0 - texture(stains, metres / 3.1 + 0.37).r;
    float fine = 1.0 - texture(stains, metres / 0.83).r;
    float streak = 1.0 - texture(stains, vec2(metres.x / 1.1, metres.y / 6.0)).r;
    float top = smoothstep(1.0, 2.4, height + blot * 0.9);
    float wet = smoothstep(0.42, 0.72, blot * 0.6 + streak * 0.55 * top + top * 0.12) * damp * look.damp * (below ? 0.35 : 1.0);
    albedo *= mix(vec3(1.0), damp_colour * 1.35, clamp(wet, 0.0, 0.9));
    rough = mix(rough, 0.45, wet * 0.35);

    // Hands, shoes and dust: darker low down, in the corners of the tiles and just under the ceiling
    float low = smoothstep(0.7, 0.0, height) * 0.55 + smoothstep(2.15, 2.4, height) * 0.4;
    float grime = clamp((low + 0.28) * smoothstep(0.15, 0.6, fine + blot * 0.35) * 1.3, 0.0, 1.0) * dirt;
    if (layer == TILES)
        grime = clamp(grime + (1.0 - orm.r) * 0.6, 0.0, 1.0);
    albedo *= mix(vec3(1.0), vec3(0.22, 0.18, 0.13), grime);
    rough = mix(rough, 0.95, grime * 0.7);

    // Skirting board at the floor, and a rail on top of the panels and the tiles
    float board = step(height, SKIRTING);
    float rail = look.lower >= 0 ? step(abs(height - look.rail), 0.032) : 0.0;
    float wood = flat_top ? 0.0 : max(board, rail);
    if (wood > 0.0) {
        vec3 grain = texture(walls_albedo, vec3(metres.yx * vec2(0.7, 0.12) + 0.03, float(PANELS))).rgb;
        bool tiled = rail > 0.0 && look.lower == TILES;
        float edge = rail > 0.0 ? (height - look.rail) / 0.032 : smoothstep(SKIRTING - 0.035, SKIRTING, height);
        albedo = (tiled ? tile_colour * 0.45 : skirting_colour) * (0.75 + grain.r * 5.0) * mix(1.0, 0.45, grime);
        bump = vec3((grain.r - 0.03) * 1.5, edge * 0.75, 1.0);
        rough = tiled ? 0.3 : 0.5;
        orm.r = 1.0;
    } else {
        // The dark line where a board or a rail meets the wall
        float gap = min(abs(height - SKIRTING), look.lower >= 0 ? min(abs(height - look.rail - 0.032), abs(height - look.rail + 0.032)) : 1.0);
        albedo *= mix(0.35, 1.0, smoothstep(0.0, 0.02, gap));
    }

    ALBEDO = albedo;
    ROUGHNESS = clamp(rough, 0.12, 1.0);
    AO = orm.r;
    SPECULAR = 0.4;
    vec3 world_normal = normalize(along * bump.x * bumps + up * bump.y * bumps + n * max(bump.z, 0.2));
    NORMAL = normalize((VIEW_MATRIX * vec4(world_normal, 0.0)).xyz);
}
