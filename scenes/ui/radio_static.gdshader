shader_type canvas_item;
// Echo's portrait: a dead channel. Grey noise that changes every frame, faint scanlines
// and a bright band rolling down, tinted by the node's modulate.

uniform float grain_size = 3.0;
uniform float fps = 18.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 px = floor(FRAGCOORD.xy / grain_size);
	float t = floor(TIME * fps);
	float n = hash(px + vec2(t * 13.0, t * 7.0));
	float scan = 0.85 + 0.15 * sin(FRAGCOORD.y * 1.6);
	float band = smoothstep(0.08, 0.0, abs(fract(UV.y - TIME * 0.35) - 0.5));
	float v = clamp(n * 0.75 * scan + band * 0.35, 0.0, 1.0);
	COLOR = vec4(vec3(v), 1.0) * COLOR;
}
