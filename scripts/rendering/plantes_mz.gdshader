shader_type canvas_item;
// The small plants of the plains go under the snow, patch by patch, with the
// ground around them: same noise and same thresholds as terrain_mz.gdshader.

uniform float neige : hint_range(0.0, 1.0) = 0.0;

varying vec2 monde;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float alea(vec2 p) {
	// whole numbers: the usual sin() trick is not exact enough, the patches had straight edges
	uvec2 u = uvec2(ivec2(p) + 40000);
	uint h = u.x * 374761393u + u.y * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(alea(i), alea(i + vec2(1.0, 0.0)), f.x),
			mix(alea(i + vec2(0.0, 1.0)), alea(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	if (neige > 0.0) {
		float n = bruit(monde / 70.0) * 0.65 + bruit(monde / 17.0) * 0.35;
		COLOR.a *= 1.0 - smoothstep(n - 0.12, n + 0.12, neige * 1.24 - 0.12);
	}
}
