class_name BrouillardRendu
extends Node2D
## Draws the fog of war (Brouillard) over the world: black where nobody ever
## went, a grey veil over what is known but not in sight. One small texture, a
## pixel per cell, blurred and faded from one look to the next by the shader.
## The map window draws the same texture over its ground.

const DUREE_FONDU: float = 0.35        # s
const NOIR := Color(0.015, 0.02, 0.035, 1.0)
const GRIS: float = 0.56               # opacity over what is known
const CODE: String = "shader_type canvas_item;
render_mode blend_mix, unshaded;
uniform sampler2D avant : filter_linear, repeat_disable;
uniform float fondu = 1.0;
void fragment() {
	vec2 d = TEXTURE_PIXEL_SIZE * 0.5;
	vec2 e = vec2(d.x, -d.y);
	float a = texture(TEXTURE, UV + d).a + texture(TEXTURE, UV - d).a + texture(TEXTURE, UV + e).a + texture(TEXTURE, UV - e).a;
	float b = texture(avant, UV + d).a + texture(avant, UV - d).a + texture(avant, UV + e).a + texture(avant, UV - e).a;
	COLOR = vec4(texture(TEXTURE, UV).rgb, mix(b, a, fondu) * 0.25);
}"

var sim: GameSimulation
var texture: ImageTexture = null       # null: no fog
var _avant: ImageTexture = null
var _image: Image = null
var _de: Brouillard = null
var _version: int = -1
var _age: float = 0.0
var _gris: Image
var _clair: Image


func _init() -> void:
	var ombre := Shader.new()
	ombre.code = CODE
	var m := ShaderMaterial.new()
	m.shader = ombre
	material = m
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func suivre(S: GameSimulation, delta: float) -> void:
	sim = S
	var b: Brouillard = Brouillard.du_joueur(S)
	visible = b != null
	if b == null:
		texture = null
		_de = null
		return
	_age += delta
	if b != _de or b.version != _version:
		_peindre(b)
	(material as ShaderMaterial).set_shader_parameter("fondu", clampf(_age / DUREE_FONDU, 0.0, 1.0))


func _peindre(b: Brouillard) -> void:
	var tout := Rect2i(0, 0, b.largeur, b.hauteur)
	var neuf: bool = b != _de or texture == null
	if neuf:
		_gris = Image.create(b.largeur, b.hauteur, false, Image.FORMAT_RGBA8)
		_gris.fill(Color(NOIR, GRIS))
		_clair = Image.create(b.largeur, b.hauteur, false, Image.FORMAT_RGBA8)
		_clair.fill(Color(NOIR, 0.0))
	var img := Image.create(b.largeur, b.hauteur, false, Image.FORMAT_RGBA8)
	img.fill(NOIR)
	img.blit_rect_mask(_gris, b.connu, tout, Vector2i.ZERO)
	img.blit_rect_mask(_clair, b.vu, tout, Vector2i.ZERO)
	if neuf:
		texture = ImageTexture.create_from_image(img)
		_avant = ImageTexture.create_from_image(img)
		(material as ShaderMaterial).set_shader_parameter("avant", _avant)
		queue_redraw()
	else:
		_avant.update(_image)
		texture.update(img)
	_image = img
	_de = b
	_version = b.version
	_age = 0.0


func _draw() -> void:
	if texture != null:
		draw_texture_rect(texture, Rect2(Vector2.ZERO, Vector2(texture.get_size()) * Brouillard.COTE), false)
