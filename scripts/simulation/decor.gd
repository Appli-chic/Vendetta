class_name Decor
extends RefCounted
## Faithful port of ClsJeuDecors.cls (map props: bridges, flags, tombstones...).

var name: String = ""          # Nom (tombstone label, "" for plain decors)
var decor_type: int = 0        # Categorie
var x: int = 0                 # X
var y: int = 0                 # Y
var width: int = 0             # Largeur
var height: int = 0            # Hauteur
var temporary: bool = false    # Temporaire
var duration: int = 0          # Duree (ticks)
var anim_frame: int = 0        # EtapeAnimation
var anim_count: int = 0        # NombreEtapeAnimation
var active: bool = true        # kept for the renderer (removed decors leave the array)


## Decor_Creer (field part); vitesse = Jeu.Definir_Vitesse
func init_decor(p_type: int, px: int, py: int, p_name: String = "", vitesse: int = 10) -> void:
	var d: Dictionary = GameDB.decors[p_type] if p_type >= 0 and p_type < GameDB.decors.size() else {}
	name = p_name
	decor_type = p_type
	x = px
	y = py
	width = int(d.get("width", 0))
	height = int(d.get("height", 0))
	anim_count = int(d.get("anim_frames", 0))
	var dur: int = int(d.get("duration", 0))
	temporary = dur > 0
	duration = dur * vitesse
	anim_frame = 0
	active = true


## ChangerEtapeAnimation
func changer_etape_animation() -> void:
	anim_frame += 1
	if anim_frame >= anim_count:
		anim_frame = 0


func to_dict() -> Dictionary:
	return {"name": name, "decor_type": decor_type, "x": x, "y": y, "duration": duration, "temporary": temporary, "anim_frame": anim_frame}


func from_dict(d: Dictionary) -> void:
	init_decor(int(d.get("decor_type", 0)), int(d.get("x", 0)), int(d.get("y", 0)), str(d.get("name", "")))
	duration = int(d.get("duration", duration))
	temporary = bool(d.get("temporary", temporary))
	anim_frame = int(d.get("anim_frame", 0))
