shader_type canvas_item;
// Terrain colour grading and living water for the RPG Maker MZ terrain.
// Only pixels whose colour says "grass" or "water" are touched, so the
// roads, sand, rocks and decorations keep their own colours.

uniform float saturation_herbe : hint_range(0.0, 1.5) = 0.72;  // 1 = MZ's bright green
uniform float luminosite_herbe : hint_range(0.5, 1.5) = 0.9;
uniform float teinte_herbe : hint_range(-0.1, 0.1) = -0.025;   // < 0 leans to olive
uniform float force_eau : hint_range(0.0, 1.0) = 1.0;           // 0 = still water

varying vec2 monde;  // world position (16 px per cell)

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 col = c.rgb;
	// Grass: green clearly above red and blue
	float herbe = smoothstep(0.02, 0.08, col.g - max(col.r, col.b));
	if (herbe > 0.0) {
		vec3 hsv = rgb2hsv(col);
		hsv.x = fract(hsv.x + teinte_herbe);
		hsv.y *= saturation_herbe;
		hsv.z *= luminosite_herbe;
		col = mix(col, hsv2rgb(hsv), herbe);
	}
	// Water: blue clearly above red
	float eau = smoothstep(0.12, 0.25, col.b - col.r) * step(col.g, col.b + 0.05) * force_eau;
	if (eau > 0.0) {
		vec2 p = monde;
		float t = TIME;
		// Slow swell, then thin crests drifting across, then rare glints
		float houle = sin(p.x * 0.11 + t * 0.9) * sin(p.y * 0.13 - t * 0.7);
		float crete = sin(p.x * 0.33 + t * 1.7 + 2.2 * sin(p.y * 0.21 + t * 0.6))
				* sin(p.y * 0.29 - t * 1.3 + 1.6 * sin(p.x * 0.17 - t * 0.4));
		float reflet = smoothstep(0.4, 0.9, crete);
		float scintille = pow(max(0.0, sin(p.x * 1.3 + t * 3.1) * sin(p.y * 1.7 - t * 2.3)), 24.0);
		col *= 1.0 + 0.12 * houle * eau;
		col = mix(col, vec3(0.85, 0.95, 1.0), (reflet * 0.42 + scintille * 0.8) * eau);
	}
	COLOR = vec4(col, c.a) * COLOR;
}
