class_name VB
extends RefCounted
## VB6 semantics helpers shared by the faithful simulation port.
##
## The original game (Vendetta III, VB6) relies on a few language rules that
## differ from GDScript and change gameplay numbers if ignored:
## - assigning a Double to a Long/Integer rounds half-to-even (CLng),
## - Int() is floor (also for negatives),
## - Rnd returns [0, 1),
## - the project is compiled with array bounds checks removed: reading index -1
##   of a data array silently returns garbage/zero instead of failing.
## `sim` mirrors the VB module-level globals (Persos, Maisons, Chateaux, Fiefs,
## Ressources, Tresors, Decors, Monde, Jeu...).

static var sim = null  # GameSimulation currently running (set by GameSimulation)


## CLng / CInt: round half to even.
static func clng(v: float) -> int:
	var f: float = floorf(v)
	var diff: float = v - f
	if diff > 0.5:
		return int(f) + 1
	if diff < 0.5:
		return int(f)
	# exactly .5 -> even
	var fi: int = int(f)
	return fi if fi % 2 == 0 else fi + 1


## Int(): floor.
## CSng: store a Double into a Single variable
static func csng(v: float) -> float:
	return PackedFloat32Array([v])[0]


static func vint(v: float) -> int:
	return int(floorf(v))


## CStr / "&" of a Single (7 significant digits) or a Double (15): no
## trailing zeros, the decimal comma of the French Windows the game targets.
static func cstr(v: float, chiffres: int = 7) -> String:
	if is_equal_approx(v, roundf(v)) and absf(v) < 1e15:
		return str(int(roundf(v)))
	var exposant: int = int(floorf(log(absf(v)) / log(10.0)))
	var t: String = String.num(v, clampi(chiffres - 1 - exposant, 0, 20))
	if t.contains("."):
		t = t.rstrip("0").rstrip(".")
	return t.replace(".", ",") if GameDB.lang_idx == 0 else t


## Rnd: uniform in [0, 1).
static func rnd() -> float:
	var r: float = randf()
	if r >= 1.0:
		return 0.0
	return r


## Sgn()
static func sgn(v: float) -> int:
	if v > 0.0:
		return 1
	if v < 0.0:
		return -1
	return 0


## Object data (Parametres.Objet_*). Index -1 (bounds checks off) yields an empty dict.
static func obj(i: int) -> Dictionary:
	if i >= 0 and i < GameDB.objects.size():
		return GameDB.objects[i]
	return {}


static func race(i: int) -> Dictionary:
	if i >= 0 and i < GameDB.races.size():
		return GameDB.races[i]
	return {}


static func bat(i: int) -> Dictionary:
	if i >= 0 and i < GameDB.buildings.size():
		return GameDB.buildings[i]
	return {}


static func res(i: int) -> Dictionary:
	if i >= 0 and i < GameDB.resources.size():
		return GameDB.resources[i]
	return {}


static func srv(i: int) -> Dictionary:
	if i >= 0 and i < GameDB.services.size():
		return GameDB.services[i]
	return {}


static func of(i: int, key: String, def = 0):
	return obj(i).get(key, def)


static func n_res() -> int:
	return GameDB.resources.size()


static func n_obj() -> int:
	return GameDB.objects.size()


static func n_races() -> int:
	return GameDB.races.size()


## Dictionary-of-index lookups (GameDB stores sparse per-index maps as dicts).
static func dget(d, idx: int, def = 0):
	if d is Dictionary:
		return d.get(idx, d.get(str(idx), def))
	if d is Array or d is PackedFloat32Array or d is PackedFloat64Array or d is PackedInt32Array:
		if idx >= 0 and idx < d.size():
			return d[idx]
	return def


## Windows-1252 byte of a character (0x80-0x9F hold Œ, Š, ’ ...): the order
## of Option Compare Binary on the French Windows code page
const _CP1252_HAUT: Dictionary = {
	0x20AC: 0x80, 0x201A: 0x82, 0x0192: 0x83, 0x201E: 0x84, 0x2026: 0x85, 0x2020: 0x86, 0x2021: 0x87,
	0x02C6: 0x88, 0x2030: 0x89, 0x0160: 0x8A, 0x2039: 0x8B, 0x0152: 0x8C, 0x017D: 0x8E, 0x2018: 0x91,
	0x2019: 0x92, 0x201C: 0x93, 0x201D: 0x94, 0x2022: 0x95, 0x2013: 0x96, 0x2014: 0x97, 0x02DC: 0x98,
	0x2122: 0x99, 0x0161: 0x9A, 0x203A: 0x9B, 0x0153: 0x9C, 0x017E: 0x9E, 0x0178: 0x9F,
}


static func ansi(c: int) -> int:
	return int(_CP1252_HAUT.get(c, c))


## a > b with Option Compare Binary (byte by byte, a prefix is smaller)
static func str_gt(a: String, b: String) -> bool:
	for i in range(mini(a.length(), b.length())):
		var x: int = ansi(a.unicode_at(i))
		var y: int = ansi(b.unicode_at(i))
		if x != y:
			return x > y
	return a.length() > b.length()
