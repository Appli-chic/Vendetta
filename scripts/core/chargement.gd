class_name Chargement
extends RefCounted
## Progress of the game being loaded (0..1), written by the loading thread
## (world generation, castles, terrain layers) and read by the loading
## screen. Outside a loading the calls do nothing, so the tests and the
## synchronous paths are unchanged.

static var actif: bool = false
static var progression: float = 0.0


static func commencer() -> void:
	progression = 0.0
	actif = true


static func finir() -> void:
	progression = 1.0
	actif = false


## Progress reached: p in 0..1 (never goes back)
static func etape(p: float) -> void:
	if actif:
		progression = maxf(progression, clampf(p, 0.0, 1.0))


## Progress f (0..1) inside the stage [debut, fin]
static func dans(debut: float, fin: float, f: float) -> void:
	etape(debut + (fin - debut) * clampf(f, 0.0, 1.0))
