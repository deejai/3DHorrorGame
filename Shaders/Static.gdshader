shader_type spatial;
render_mode unshaded, shadows_disabled;
// A television with no signal

uniform float brightness : hint_range(0.0, 8.0) = 1.6;
uniform vec3 colour : source_color = vec3(0.72, 0.84, 1.0);

float noise(vec2 p) {
    return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
    float frame = floor(TIME * 24.0);
    vec2 cell = floor(UV * vec2(170.0, 128.0));
    float snow = noise(cell + vec2(frame * 1.7, frame * 0.9));
    float roll = smoothstep(0.12, 0.0, abs(fract(UV.y + TIME * 0.13) - 0.5));
    float lines = 0.75 + 0.25 * sin(UV.y * 128.0 * PI);
    vec2 edge = smoothstep(vec2(0.0), vec2(0.09), UV) * smoothstep(vec2(0.0), vec2(0.09), 1.0 - UV);
    ALBEDO = colour * (snow * snow * 0.85 + 0.12 + roll * 0.3) * lines * edge.x * edge.y * brightness;
}
