shader_type canvas_item;
// Terrain colour grading and living water for the RPG Maker MZ terrain.
// Only pixels whose colour says "grass" or "water" are touched, so the
// roads, sand, rocks and decorations keep their own colours.

uniform float saturation_herbe : hint_range(0.0, 1.5) = 0.72;  // 1 = MZ's bright green
uniform float luminosite_herbe : hint_range(0.5, 1.5) = 0.9;
uniform float teinte_herbe : hint_range(-0.1, 0.1) = -0.025;   // < 0 leans to olive
uniform float force_eau : hint_range(0.0, 1.0) = 1.0;           // 0 = still water
uniform float neige : hint_range(0.0, 1.0) = 0.0;               // winter: part of the ground under the snow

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

bool est_eau(vec3 c) {
	return c.b - c.r > 0.18 && c.g <= c.b + 0.05;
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
	// Water: MZ's own wave texture, gently rippled. The sample moves by a
	// texel or two along slow waves; a sample that would fall on the bank
	// is kept as is, so the shore never wobbles.
	if (est_eau(col) && force_eau > 0.0) {
		vec2 p = monde;
		float t = TIME;
		vec2 decal = vec2(sin(p.y * 0.45 + t * 1.6 + sin(p.x * 0.2 + t * 0.5)),
				cos(p.x * 0.4 - t * 1.3 + sin(p.y * 0.25 - t * 0.4))) * 1.5 * force_eau;
		vec4 c2 = texture(TEXTURE, UV + decal * TEXTURE_PIXEL_SIZE);
		if (est_eau(c2.rgb)) {
			col = c2.rgb;
		}
		col *= 1.0 + 0.04 * force_eau * sin(p.x * 0.08 + p.y * 0.06 + t * 0.8);
		// Small sun glints, sparse, each fading in and out
		float g = sin(p.x * 0.9 + t * 1.1 + sin(p.y * 0.3)) * sin(p.y * 1.1 - t * 0.9 + sin(p.x * 0.35));
		float zone = smoothstep(0.3, 0.8, sin(p.x * 0.05 + t * 0.3) * sin(p.y * 0.07 - t * 0.25));  // drifting patches
		col = mix(col, vec3(0.9, 0.97, 1.0), pow(max(g, 0.0), 40.0) * zone * 0.8 * force_eau);
	}
	COLOR = vec4(col, c.a) * COLOR;
	// Snow: comes and melts in patches; full on the grass, thin elsewhere, so
	// that the roads and the biomes can still be told apart. None on the water.
	// Laid last: COLOR already held the texture, the line above darkens all.
	if (neige > 0.0 && !est_eau(c.rgb)) {
		float n = bruit(monde / 70.0) * 0.65 + bruit(monde / 17.0) * 0.35;
		float couvert = smoothstep(n - 0.12, n + 0.12, neige * 1.24 - 0.12);
		float lum = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
		vec3 blanc = vec3(0.88, 0.93, 1.0) * (0.74 + 0.55 * lum);
		COLOR.rgb = mix(COLOR.rgb, blanc, couvert * mix(0.25, 0.84, herbe));
	}
}
