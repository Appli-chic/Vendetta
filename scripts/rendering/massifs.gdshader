shader_type canvas_item;
// The mountains (MassifsRendu): terraces, cliffs, streams and falls, painted
// from the relief of the map. The relief is smooth, so its outlines curve; a
// noise roughens them, and all is laid on the pixels of our drawings (1 px of
// the world each) when the camera is near enough to see them.

uniform sampler2D champ_a : filter_linear, repeat_disable;       // cliff and top of the terraces 1 and 2
uniform sampler2D champ_b : filter_linear, repeat_disable;       // those of the third, water, climate
uniform sampler2DArray sols : filter_linear_mipmap, repeat_enable;
uniform vec2 monde = vec2(1.0);                                  // px
uniform float neige : hint_range(0.0, 1.0) = 0.0;                // winter

const float PLEIN = 255.0 / 108.0;   // what a whole cell is worth
const float SEUIL_MUR = 0.70;
const float SEUIL_HAUT = 0.77;
const float PAROI = 0.0;
const float ROC = 1.0;
const float HERBE = 2.0;
const float NEIGE = 3.0;
const float SABLE = 4.0;
const float CHUTE = 5.0;
const float EAU = 6.0;
const float BRUITS = 7.0;

varying vec2 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// What a top is made of (MassifsRendu.ETAGE_SOL): climat 0 desert, 1 meadows, 2 snow
float sol_de(int etage, float climat) {
	if (etage == 0) {
		return ROC;
	}
	if (climat > 1.5) {
		return NEIGE;
	}
	if (climat < 0.5) {
		return etage == 1 ? SABLE : ROC;
	}
	return etage == 1 ? HERBE : NEIGE;
}

void fragment() {
	vec2 dx = dFdx(pos);
	vec2 dy = dFdy(pos);
	bool pres = max(abs(dx.x), abs(dy.y)) < 0.85;
	vec2 p = pres ? floor(pos) + 0.5 : pos;
	vec2 gx = dx / 256.0;
	vec2 gy = dy / 256.0;
	vec4 a = texture(champ_a, p / monde) * PLEIN;
	vec4 b = texture(champ_b, p / monde) * PLEIN;
	vec2 q = p + vec2(4.0, 7.0);                                  // down and right, away from the light
	vec4 a2 = texture(champ_a, q / monde) * PLEIN;
	vec4 b2 = texture(champ_b, q / monde) * PLEIN;
	vec2 o = p - vec2(9.0, 1.0);                                  // what may shade this place
	vec4 a3 = texture(champ_a, o / monde) * PLEIN;
	vec4 b3 = texture(champ_b, o / monde) * PLEIN;
	vec3 n = textureGrad(sols, vec3(p / 256.0, BRUITS), gx, gy).rgb;
	float murs[3] = float[](a.r, a.b, b.r);
	float hauts[3] = float[](a.g, a.a, b.g);
	float hauts2[3] = float[](a2.g, a2.a, b2.g);
	float murs2[3] = float[](a2.r, a2.b, b2.r);
	float murs3[3] = float[](a3.r, a3.b, b3.r);
	float climat = b.a + (n.b - 0.5) * 0.5;
	float rude = (n.r - 0.5) * 0.15;

	int etage = -1;
	bool mur = false;
	float du_bord = 1.0;       // how far within the top, or within the cliff
	float du_haut = 0.0;       // on a cliff: 1 just under the top
	float pente = 0.0;         // > 0: a side in the light
	for (int e = 0; e < 3; e++) {
		if (murs[e] + rude <= SEUIL_MUR) {
			break;
		}
		float sol = sol_de(e, climat);
		float sud = clamp((hauts[e] - hauts2[e]) * 3.0, 0.0, 1.0);
		float frange = sol == HERBE ? n.g * 0.26 : sol == NEIGE ? n.r * 0.16 : 0.0;   // it hangs over the cliff
		float t = hauts[e] + rude + sud * frange - SEUIL_HAUT;
		etage = e;
		mur = t <= 0.0;
		if (mur) {
			du_haut = clamp(1.0 + t / 0.42, 0.0, 1.0);
			du_bord = murs[e] + rude - SEUIL_MUR;
			pente = murs[e] - murs2[e];
		} else {
			du_bord = t;
			pente = hauts[e] - hauts2[e];
		}
	}

	if (etage < 0) {
		// the shade of the mountain on the ground beside it
		float om = step(SEUIL_MUR, a3.r + rude);
		COLOR = vec4(0.03, 0.04, 0.10, 0.34 * om);
	} else {
		vec3 col;
		float eau = b.b + rude * 0.35;
		bool mouille = eau > 0.5;
		float blanc = 0.0;                                        // how much the winter covers it
		if (mur) {
			vec2 r = p + vec2(float(etage) * 67.0, float(etage) * 23.0);
			col = textureGrad(sols, vec3(r / 256.0, PAROI), gx, gy).rgb;
			float clair = dot(col, vec3(0.3, 0.59, 0.11));
			float sol = sol_de(etage, climat);
			if (sol == NEIGE || climat > 1.5) {
				col = mix(col, vec3(clair) * vec3(0.98, 1.04, 1.16), 0.55);   // colder stone
				blanc = step(0.56, clair) * step(0.45, n.b) * 0.8;
			} else if (sol == SABLE) {
				col *= vec3(1.13, 1.0, 0.82);
			} else if (sol == HERBE && n.b > 0.50 + 0.35 * (1.0 - du_haut) && clair > 0.2) {
				col = mix(col, vec3(0.30, 0.47, 0.16) * (0.45 + clair * 1.3), 0.62);   // moss
			}
			col *= du_haut > 0.62 ? 0.60 : du_haut > 0.32 ? 0.80 : 1.0;      // in the shade of the edge
			float pied = du_bord;
			col *= pied < 0.13 ? 0.70 : pied < 0.24 ? 0.87 : 1.0;
			if (pente < -0.05) {
				col *= 1.08;
			}
			if (du_bord < 0.035) {
				col = vec3(0.13, 0.10, 0.13);
			}
			blanc = max(blanc, neige * step(0.50, clair) * 0.75);
		} else {
			float sol = sol_de(etage, climat);
			col = textureGrad(sols, vec3(p / 256.0, sol), gx, gy).rgb;
			// its edge: a dark thread, then the light on it
			vec3 trait = sol == HERBE ? vec3(0.13, 0.25, 0.09) : sol == NEIGE ? vec3(0.50, 0.60, 0.75) : sol == SABLE ? vec3(0.52, 0.38, 0.18) : vec3(0.27, 0.21, 0.22);
			vec3 levre = sol == HERBE ? vec3(0.46, 0.68, 0.23) : sol == NEIGE ? vec3(1.0) : sol == SABLE ? vec3(0.98, 0.90, 0.66) : vec3(0.84, 0.77, 0.65);
			if (du_bord < 0.045) {
				col = trait;
			} else if (du_bord < (pente > 0.02 ? 0.12 : 0.085)) {
				col = mix(col, levre, 0.85);
			} else if (du_bord < 0.19 && sol == ROC) {
				col *= 0.92;
			}
			if (etage < 2) {   // the next cliff: its shade, and the dark at its foot
				float suivant = murs[etage + 1] + rude;
				if (murs3[etage + 1] + rude > SEUIL_MUR) {
					col *= sol == NEIGE ? vec3(0.72, 0.78, 0.90) : vec3(0.66, 0.68, 0.76);
				} else if (suivant > SEUIL_MUR - 0.16) {
					col *= 0.84;
				}
			}
			blanc = sol == NEIGE ? 0.0 : neige;
		}
		if (mouille) {
			blanc = 0.0;
			float rive = eau - 0.5;
			if (mur) {
				float t = floor(TIME * 60.0);
				col = textureGrad(sols, vec3((p - vec2(0.0, t)) / 256.0, CHUTE), gx, gy).rgb;
				if (du_haut > 0.80) {
					col = mix(col, vec3(0.75, 0.93, 0.98), 0.75);   // where it bends
				}
				if (du_bord < 0.10 + n.g * 0.12) {
					col = mix(col, vec3(0.90, 0.98, 1.0), 0.8);
				}
				if (rive < 0.07) {
					col *= 0.70;
				}
			} else {
				vec2 onde = vec2(sin(p.y * 0.21 + TIME * 1.1), cos(p.x * 0.17 - TIME * 0.9)) * 1.6;
				vec2 r = p + onde;
				r = pres ? floor(r) + 0.5 : r;
				col = textureGrad(sols, vec3((r + vec2(0.0, -TIME * 3.0)) / 256.0, EAU), gx, gy).rgb;
				if (rive < 0.05) {
					col = vec3(0.10, 0.20, 0.30);
				} else if (rive < 0.12 + 0.03 * sin(TIME * 1.3 + n.b * 9.0)) {
					col = mix(col, vec3(0.50, 0.82, 0.93), 0.65);
				} else if (rive < 0.24) {
					col = mix(col, vec3(0.13, 0.52, 0.74), 0.45);
				}
			}
		} else if (eau > 0.40 && !mur) {
			col *= 0.80;                                            // the bank
		}
		if (blanc > 0.0) {
			float couvert = mur ? blanc : smoothstep(n.b - 0.12, n.b + 0.12, blanc * 1.24 - 0.12) * 0.9;
			float lum = dot(col, vec3(0.3, 0.59, 0.11));
			col = mix(col, vec3(0.88, 0.93, 1.0) * (0.74 + 0.55 * lum), couvert);
		}
		COLOR = vec4(col, 1.0);
	}
}
