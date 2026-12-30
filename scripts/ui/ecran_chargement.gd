class_name EcranChargement
extends Control
## Shown while a game is being prepared on the loading thread: the in-game
## splash (a Chargement/*.png picture and a tip, as VendettaHUD draws it)
## with a progress bar under the picture.

var texture: Texture2D
var astuce: String = ""
## What is being waited for (other players), over the picture
var message: String = "":
	set(v):
		if v != message:
			message = v
			queue_redraw()
var progression: float = 0.0:
	set(v):
		progression = clampf(v, 0.0, 1.0)
		queue_redraw()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_viewport().size_changed.connect(queue_redraw)


func _draw() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var vw: float = vp.x
	var vh: float = vp.y
	draw_rect(Rect2(0, 0, vw, vh), Color.BLACK, true)
	# Same place as VendettaHUD's splash, so the picture doesn't jump when
	# the game's own splash fades out after the loading
	var sx: float = (vw - 640.0) * 0.5
	var sy_img: float = maxf(16.0, (vh - 480.0) * 0.35)
	if texture != null:
		draw_texture_rect(texture, Rect2(sx, sy_img, 640.0, 480.0), false)
	var font: Font = get_theme_default_font()
	if not astuce.is_empty():
		var tip_w: float = minf(784.0, vw - 32.0)
		draw_multiline_string(font, Vector2((vw - tip_w) * 0.5, minf(vh - 48.0, sy_img + 524.0)), astuce, HORIZONTAL_ALIGNMENT_CENTER, tip_w, 14, 3, Color(1, 0.95, 0.8))
	# Progress bar between the picture and the tip
	var barre := Rect2(sx, minf(vh - 60.0, sy_img + 488.0), 640.0, 10.0)
	draw_rect(barre, Color(0.12, 0.1, 0.08), true)
	draw_rect(Rect2(barre.position, Vector2(barre.size.x * progression, barre.size.y)), Color(0.85, 0.68, 0.3), true)
	draw_rect(barre, Color(0.55, 0.45, 0.3), false, 1.0)
	if message != "":
		draw_string(font, Vector2(sx, maxf(14.0, sy_img - 12.0)), message, HORIZONTAL_ALIGNMENT_CENTER, 640.0, 14, Color(1, 0.95, 0.8))
