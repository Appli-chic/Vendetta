shader_type canvas_item;
// Terrain colour grading for the RPG Maker MZ terrain. Only pixels whose
// colour says "grass" are touched, so roads, sand and rocks keep theirs.

uniform float saturation_herbe : hint_range(0.0, 1.5) = 0.72;  // 1 = MZ's bright green
uniform float luminosite_herbe : hint_range(0.5, 1.5) = 0.9;
uniform float teinte_herbe : hint_range(-0.1, 0.1) = -0.025;   // < 0 leans to olive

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
	COLOR = vec4(col, c.a) * COLOR;
}
