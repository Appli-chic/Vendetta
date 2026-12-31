class_name Croissants
extends RefCounted
## (not in VB) What a blow leaves in the air: Decors/Croissants (croissants13.py),
## 1 px = 1 px of the world. The drawings are never turned by any angle: four bases
## (0, 22.5 both ways round, 45 degrees), quarter turns and mirrors give the sixteen
## directions, in both senses.

enum { PETIT, LAME, GRAND, ESTOC, GRIFFES, TOUR, ECLAT }
const CASE: float = 80.0
const IMAGES: int = 5
const TEMPS: Array[float] = [0.035, 0.085, 0.135, 0.185, 0.24]   # when each frame ends
const DUREE: float = 0.24
const BASES: Array = [[0, 1], [1, 1], [1, -1], [2, 1]]           # sixteenths of a turn, sense
## The effects of the old sheets that the crescents stand for: a blade, a point, an
## axe, a pure blade; claws, great claws
const EFFETS: Dictionary = {1: LAME, 8: ESTOC, 15: GRAND, 40: LAME, 6: GRIFFES, 19: GRIFFES}

static var _tex: Texture2D = null
static var _poses: Dictionary = {}     # [direction, sense] -> [base, x axis, y axis]
static var _materiau: ShaderMaterial = null


static func charger(composer: AppearanceComposer) -> void:
	_tex = composer.get_tex("Decors/Croissants")
	if _poses.is_empty():
		_preparer()


static func _preparer() -> void:
	for b in range(BASES.size()):
		for miroir: int in [1, -1]:
			for quart in range(4):   # mirrored top to bottom, then turned
				var d: int = posmod(int(BASES[b][0]) * miroir + quart * 4, 16)
				var cle := Vector2i(d, int(BASES[b][1]) * miroir)
				if not _poses.has(cle):
					var x := Vector2i(1, 0)
					for q in range(quart):
						x = Vector2i(-x.y, x.x)
					_poses[cle] = [b, Vector2(x), Vector2(-x.y, x.x) * miroir]


## `sens`: 1 clockwise, -1 the other way
static func pose(angle: float, sens: int) -> Array:
	return _poses[Vector2i(posmod(roundi(angle / TAU * 16.0), 16), 1 if sens >= 0 else -1)]


static func image(age: float) -> int:
	for i in range(IMAGES):
		if age < TEMPS[i]:
			return i
	return -1


static func dessiner(ci: CanvasItem, genre: int, etape: int, ici: Vector2, angle: float, sens: int = 1, taille: float = 1.0, c: Color = Color.WHITE) -> void:
	if _tex == null or etape < 0 or etape >= IMAGES:
		return
	var p: Array = pose(angle, sens)
	_poser(ci, genre, int(p[0]) * IMAGES + etape, Transform2D(p[1] * taille, p[2] * taille, ici.round()), c)


## A whirl lying on the ground: `tours`, how many turns it has made since `angle`;
## `fin`: 0 as it runs, 1 or 2 as it breaks up
static func tourner(ci: CanvasItem, ici: Vector2, angle: float, tours: float, fin: int, taille: float) -> void:
	if _tex == null:
		return
	var n: int = posmod(floori((angle / TAU + tours) * 12.0), 12)
	_poser(ci, TOUR, int(n / 3.0) * IMAGES + (n % 3 if fin == 0 else 2 + fin), Transform2D(Vector2(taille, 0.0), Vector2(0.0, taille), ici.round()), Color.WHITE)


static func _poser(ci: CanvasItem, genre: int, colonne: int, t: Transform2D, c: Color) -> void:
	ci.draw_set_transform_matrix(t)
	ci.draw_texture_rect_region(_tex, Rect2(-CASE * 0.5, -CASE * 0.5, CASE, CASE), Rect2(colonne * CASE, genre * CASE, CASE, CASE), Color(c.r, c.g, c.b, 8.0 + c.a))
	ci.draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------------------ silhouettes
## Those struck turn red all over, those who die crumble: colours out of range tell
## the shader of the world which, so that everybody stays in one batch.
## red > 5: a silhouette, green - 1 how much, blue - 1 how far it has crumbled;
## alpha > 4: a drawing kept sharp at any size
static func silhouette(force: float, miettes: float = 0.0) -> Color:
	return Color(10.0, 1.0 + clampf(force, 0.0, 1.0), 1.0 + clampf(miettes, 0.0, 1.0))


static func materiau() -> ShaderMaterial:
	if _materiau == null:
		var s := Shader.new()
		s.code = """shader_type canvas_item;
varying vec4 m;
void vertex() { m = COLOR; }
void fragment() {
	if (m.a > 4.0) {
		vec2 t = (floor(UV / TEXTURE_PIXEL_SIZE) + 0.5) * TEXTURE_PIXEL_SIZE;
		COLOR = textureLod(TEXTURE, t, 0.0) * vec4(m.rgb, m.a - 8.0);
	} else if (m.r > 5.0) {
		vec4 c = COLOR / m;
		float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
		vec3 rouge = mix(vec3(0.46, 0.07, 0.13), vec3(0.80, 0.20, 0.25), smoothstep(0.10, 0.34, l));
		rouge = mix(rouge, vec3(0.93, 0.36, 0.38), smoothstep(0.62, 0.86, l));
		float corps = step(0.7, c.a);              // not the shade on the ground
		c.rgb = mix(c.rgb, rouge, clamp(m.g - 1.0, 0.0, 1.0) * corps);
		vec2 k = floor(UV / TEXTURE_PIXEL_SIZE / 6.0);
		float h = fract(sin(dot(k, vec2(12.9898, 78.233))) * 43758.5453);
		c.a *= m.a * step(m.b - 1.0, h * 0.98 + 0.01);
		COLOR = c;
	}
}
"""
		_materiau = ShaderMaterial.new()
		_materiau.shader = s
	return _materiau
