shader_type spatial;
render_mode cull_disabled;
// What is left of the office window: shards round the frame and a hole the size of a man.

uniform vec2 middle = vec2(-3.2, 3.8); // of the pane, in the model's own coordinates
uniform vec2 half_size = vec2(0.85, 0.33);
uniform vec3 colour : source_color = vec3(0.1, 0.12, 0.1);

varying vec2 spot;

float random(float n) {
    return fract(sin(n * 91.17) * 4375.5);
}

void vertex() {
    spot = (VERTEX.xy - middle) / half_size;
}

void fragment() {
    // The edge of the hole zigzags between points that reach in from the frame
    float turn = (atan(spot.y, spot.x) / TAU + 0.5) * 17.0;
    float corner = floor(turn);
    float along = fract(turn);
    float edge = mix(0.52 + 0.42 * random(corner), 0.52 + 0.42 * random(mod(corner + 1.0, 17.0)), along);
    edge = mix(edge, 0.98, smoothstep(0.35, 0.0, abs(along - 0.5)) * step(0.4, random(corner + 40.0)));
    float far = max(abs(spot.x), abs(spot.y));
    if (far < edge)
        discard;

    float rim = smoothstep(edge + 0.05, edge, far);
    ALBEDO = mix(colour, vec3(0.65, 0.75, 0.75), rim);
    ROUGHNESS = 0.08;
    SPECULAR = 0.6;
    ALPHA = mix(0.45, 0.9, rim);
}
