class_name VisualEffect
extends RefCounted
## Faithful port of ClsJeuEffet.cls (Vendetta III).
## One animated effect sprite: Activer_Effet centres it on the target box,
## Etape_Suivante advances it by 1/DureeEtape each game tick.

var indice: int = 0            # Indice (effect type)
var x: int = 0                 # PositionX
var y: int = 0                 # PositionY
var duree: float = 1.0         # Duree (= Effet_DureeEtape)
var nombre_etapes: int = 1     # NombreEtapes
var temps: float = 0.0         # Temps
var active: bool = false       # Actif

## Compatibility names used by the renderer.
var effect_idx: int:
	get: return indice
var step: int:
	get: return etape_effet()


## Activer_Effet
func activer_effet(type_effet: int, px: int, py: int, largeur_cible: int, hauteur_cible: int, forcer_effet: bool = false) -> void:
	if not active or forcer_effet:
		indice = type_effet
		var ed: Dictionary = VB.dget(GameDB.effects, type_effet, {})
		x = VB.clng(px + (largeur_cible - int(ed.get("width", 0))) / 2.0)
		y = VB.clng(py + (hauteur_cible - int(ed.get("height", 0))) / 2.0)
		var sol: int = int(ed.get("ground", 0))
		if sol > 0:   # (not in VB) a column of light stands at their feet
			y = VB.clng(py + hauteur_cible - sol)
		duree = float(ed.get("step_duration", 0.0))
		nombre_etapes = int(ed.get("steps", 0))
		temps = 0.0
		active = true


## Etape_Effet (Integer conversion of Temps -> banker's rounding)
func etape_effet() -> int:
	return VB.clng(temps)


## Etape_Suivante
func etape_suivante() -> void:
	if active:
		temps += 1.0 / duree if duree != 0.0 else INF
		active = temps < nombre_etapes


func tick() -> void:
	etape_suivante()


## Legacy helper (old API): px/py are the target's top-left corner.
func init_effect(p_idx: int, px: float, py: float, target_w: int = 0, target_h: int = 0) -> void:
	activer_effet(p_idx, int(px), int(py), target_w, target_h, true)
