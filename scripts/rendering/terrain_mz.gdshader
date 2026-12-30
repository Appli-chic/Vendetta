shader_type canvas_item;
// Terrain colour grading and living water for the RPG Maker MZ terrain.
// Only pixels whose colour says "grass" or "water" are touched, so the
// roads, sand, rocks and decorations keep their own colours.

uniform float saturation_herbe : hint_range(0.0, 1.5) = 0.72;  // 1 = MZ's bright green
uniform float luminosite_herbe : hint_range(0.5, 1.5) = 0.9;
uniform float teinte_herbe : hint_range(-0.1, 0.1) = -0.025;   // < 0 leans to olive
uniform float force_eau : hint_range(0.0, 1.0) = 1.0;           // 0 = still water
uniform float neige : hint_range(0.0, 1.0) = 0.0;               // winter: part of the ground under the snow

// Distance to the land, one texel per cell of the world: 0 on the land, then
// 12/255 per cell (TerrainMZ._profondeurs). Without it the water is all alike.
uniform sampler2D profondeur : filter_linear, repeat_disable;
uniform bool avec_profondeur = false;
uniform float pluie : hint_range(0.0, 1.0) = 0.0;               // rings of the drops on the water
uniform float nuit : hint_range(0.0, 1.0) = 0.0;                // the glints of the sun become the moon's
uniform float cote = 16.0;                                      // px of a cell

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

// Exact distance (in cells) from p to the nearest land cell, 2 if none touches its own
float rive(vec2 p) {
	ivec2 taille = textureSize(profondeur, 0);
	ivec2 ici = ivec2(floor(p));
	float d = 2.0;
	for (int dy = -1; dy <= 1; dy++) {
		for (int dx = -1; dx <= 1; dx++) {
			ivec2 v = ici + ivec2(dx, dy);
			if (v.x < 0 || v.y < 0 || v.x >= taille.x || v.y >= taille.y) {
				continue;
			}
			if (texelFetch(profondeur, v, 0).r < 0.02) {
				vec2 q = max(max(vec2(v) - p, p - vec2(v) - 1.0), 0.0);
				d = min(d, length(q));
			}
		}
	}
	return d;
}

// The colours of the depth and the foam on the shore. Kept close to MZ's own
// water: its texture and its blue stay, and all that is added is laid on the
// pixels of its tiles, in a few flat tones, without any smooth line.
vec3 mer(vec3 col, vec2 px) {
	px = (floor(px * 48.0 / cote) + 0.5) * cote / 48.0;   // the tile's pixels
	vec2 p = px / cote;
	float t = TIME;
	float d = texture(profondeur, p / vec2(textureSize(profondeur, 0))).r * 255.0 / 12.0;
	float large = d + (bruit(px / 30.0) - 0.5) * 3.0 * smoothstep(1.0, 4.0, d);
	float haut_fond = 1.0 - smoothstep(0.8, 5.0, large);
	float abysse = smoothstep(4.5, 14.0, large);
	col = mix(col, col * vec3(1.0, 1.20, 1.04) + vec3(0.03, 0.04, 0.0), haut_fond * 0.8);
	col *= mix(vec3(1.0), vec3(0.68, 0.76, 0.84), abysse);
	// slow swell, in patches
	col *= 1.0 + 0.08 * force_eau * (bruit(px / vec2(46.0, 24.0) + vec2(t * 0.10, t * 0.06)) - 0.5);
	if (pluie > 0.0) {
		// one drop at a time in each square, a flat ring on the tile's pixels
		vec2 g = px / 11.0;
		vec2 id = floor(g);
		float temps = t * 1.1 + alea(id) * 9.0;
		float tour = floor(temps);
		if (alea(id + vec2(tour * 5.0, tour * 3.0)) < 0.55 * pluie) {
			vec2 q = (fract(g) - vec2(0.3 + 0.4 * alea(id + tour), 0.35 + 0.3 * alea(id - tour))) * 11.0;
			float k = fract(temps);
			float anneau = 1.0 - step(0.45, abs(length(q * vec2(1.0, 1.7)) - 0.6 - k * 3.4));
			col = mix(col, vec3(0.62, 0.86, 0.96), anneau * (1.0 - k) * 0.5);
		}
	}
	if (d < 2.5) {
		float r = rive(p) + (bruit(px / 2.0) - 0.5) * 0.10;
		float grain = alea(floor(px * 1.5) + floor(t * 3.0) * 7.0);
		// one wave at a time rolls in, each stretch of shore in its own time
		float phase = fract(t * 0.10 + bruit(px / 55.0) * 1.7);
		float ecume = (1.0 - step(0.065, abs(r - mix(1.0, 0.36, phase)))) * sin(phase * PI)
				* step(0.42, bruit(px / 8.0 + 31.0)) * step(0.22, grain);
		// and the fringe on the bank, about 0.3 cell wide, comes and goes
		ecume = max(ecume, (1.0 - step(0.37 + 0.05 * sin(t * 1.1 + bruit(px / 40.0) * 9.0), r)) * 0.7 * step(0.35, grain));
		col = mix(col, vec3(0.45, 0.86, 0.96), floor(ecume * 3.0 + 0.5) / 3.0 * 0.55);
		// winter: a thin rim of ice along the bank, over the foam
		float glace = 0.35 + (0.42 + 0.5 * (bruit(px / 14.0) - 0.5)) * neige;
		if (neige > 0.05 && r < glace) {
			float clair = step(0.62, bruit(px / vec2(9.0, 4.0) + 50.0));
			vec3 g = mix(vec3(0.66, 0.83, 0.92), vec3(0.80, 0.91, 0.96), clair);
			col = mix(col, r > glace - 0.09 ? vec3(0.90, 0.97, 1.0) : g, 0.85 * smoothstep(0.05, 0.4, neige));
		}
	}
	return col;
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
		if (!avec_profondeur) {
			col *= 1.0 + 0.04 * force_eau * sin(p.x * 0.08 + p.y * 0.06 + t * 0.8);
		}
		// Small sun glints, sparse, each fading in and out
		float g = sin(p.x * 0.9 + t * 1.1 + sin(p.y * 0.3)) * sin(p.y * 1.1 - t * 0.9 + sin(p.x * 0.35));
		float zone = smoothstep(0.3, 0.8, sin(p.x * 0.05 + t * 0.3) * sin(p.y * 0.07 - t * 0.25));  // drifting patches
		col = mix(col, mix(vec3(0.9, 0.97, 1.0), vec3(1.0, 1.0, 0.86), nuit), pow(max(g, 0.0), mix(26.0, 16.0, nuit)) * zone * 0.9 * force_eau);
	}
	COLOR = vec4(col, c.a) * COLOR;
	if (avec_profondeur && est_eau(c.rgb)) {
		COLOR.rgb = mer(COLOR.rgb, monde);
	}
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
