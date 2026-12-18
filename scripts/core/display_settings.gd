class_name DisplaySettings
extends RefCounted
## Screen detection, window sizes and the pixel-perfect scale of the canvas.
##
## A real window runs with content scale mode "disabled" and sets its
## content_scale_factor to a whole number s: every sprite pixel covers exactly
## s x s screen pixels (no uneven nearest-neighbour columns), and the logical
## viewport is window_size / s. A larger screen shows more of the world and
## gives the interface more room, as the original's Interface1280 / 1600
## layouts did, instead of being locked to the 1024 x 768 design size.

## Smallest logical viewport the interface is laid out for: the 1024-wide VB
## layout, and enough height for the character wizard card (640 + menu bar).
## The game setup panel scrolls when it does not fit.
const MIN_LOGICAL := Vector2i(1024, 672)
## Below this the HUD no longer fits at all (Interface640.ini)
const MIN_ABSOLUTE := Vector2i(640, 480)
const MAX_SCALE: int = 8

## Windowed sizes offered on top of the screen's own (only those that fit)
const COMMON_SIZES: Array[Vector2i] = [
	Vector2i(800, 600), Vector2i(1024, 768), Vector2i(1280, 720), Vector2i(1280, 800),
	Vector2i(1280, 1024), Vector2i(1366, 768), Vector2i(1440, 900), Vector2i(1600, 900),
	Vector2i(1600, 1200), Vector2i(1680, 1050), Vector2i(1920, 1080), Vector2i(1920, 1200),
	Vector2i(2560, 1080), Vector2i(2560, 1440), Vector2i(2560, 1600), Vector2i(3440, 1440),
	Vector2i(3840, 1600), Vector2i(3840, 2160), Vector2i(5120, 1440), Vector2i(5120, 2160),
	Vector2i(5120, 2880), Vector2i(7680, 4320),
]


static func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


## Native size of the screen the window is on
static func screen_size() -> Vector2i:
	if _headless():
		return Vector2i(1920, 1080)
	var s: Vector2i = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	return s if s.x > 0 and s.y > 0 else Vector2i(1920, 1080)


static func refresh_rate() -> float:
	if _headless():
		return 60.0
	var r: float = DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen())
	return r if r > 0.0 else 60.0


## Scale picked when the player leaves it on "Auto": the largest whole factor
## that still leaves a MIN_LOGICAL viewport, so the interface is as large as
## it can be without anything being cut off. 1920x1080 -> 1, 2560x1440 and
## 3440x1440 -> 2, 3840x2160 -> 3.
static func auto_scale(window_size: Vector2i) -> int:
	var s: int = mini(window_size.x / MIN_LOGICAL.x, window_size.y / MIN_LOGICAL.y)
	return clampi(s, 1, MAX_SCALE)


## Largest factor still leaving a usable (MIN_ABSOLUTE) viewport
static func max_scale(window_size: Vector2i) -> int:
	var s: int = mini(window_size.x / MIN_ABSOLUTE.x, window_size.y / MIN_ABSOLUTE.y)
	return clampi(s, 1, MAX_SCALE)


## requested: 0 = auto, otherwise the player's factor (capped to what fits)
static func scale_for(window_size: Vector2i, requested: int) -> int:
	if requested <= 0:
		return auto_scale(window_size)
	return clampi(requested, 1, max_scale(window_size))


## How the window shows the game, as Window properties:
##   resolution ZERO ("Automatique"): content scale DISABLED with a whole
##     factor, the game sees window_size / factor (crisp pixels);
##   otherwise the game renders exactly `resolution` pixels, stretched to fill
##     the window (the screen in full screen) with its shape kept: black bars
##     when the shapes differ, as a monitor showing a lower video mode.
## "echelle" is the size of an interface pixel in screen pixels (cursor).
static func mode_affichage(window_size: Vector2i, resolution: Vector2i, ui_scale: int) -> Dictionary:
	if resolution.x <= 0 or resolution.y <= 0:
		var s: int = scale_for(window_size, ui_scale)
		return {"mode": Window.CONTENT_SCALE_MODE_DISABLED, "taille": Vector2i.ZERO,
			"facteur": float(s), "echelle": s}
	var f: float = minf(float(window_size.x) / float(resolution.x), float(window_size.y) / float(resolution.y))
	return {"mode": Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "taille": resolution,
		"facteur": 1.0, "echelle": maxi(1, roundi(f))}


## Window size for a chosen resolution in windowed mode: the resolution, made
## smaller (same shape) if it does not fit in the usable part of the screen
static func taille_fenetre(resolution: Vector2i, utilisable: Vector2i) -> Vector2i:
	if utilisable.x <= 0 or utilisable.y <= 0:
		return resolution
	var f: float = minf(1.0, minf(float(utilisable.x) / float(resolution.x), float(utilisable.y) / float(resolution.y)))
	return Vector2i(floori(resolution.x * f), floori(resolution.y * f)).max(MIN_ABSOLUTE)


## Resolutions for the options list: the common sizes that fit on the
## screen, plus the screen's own, smallest first
static func window_sizes(screen: Vector2i = screen_size()) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for s in COMMON_SIZES:
		if s.x <= screen.x and s.y <= screen.y:
			out.append(s)
	if not out.has(screen):
		out.append(screen)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x * a.y < b.x * b.y or (a.x * a.y == b.x * b.y and a.x < b.x))
	return out
