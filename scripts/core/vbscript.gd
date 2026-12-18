class_name VBScriptEngine
extends RefCounted
## Small VBScript interpreter standing in for MSScriptControl (ModScenario.bas
## Evenements_Lancer, ModIA.bas). It runs the original .scr files unchanged:
## Sub/Function, Dim, If/ElseIf/Else (block and one-line), Select Case,
## For/Next, Do/Loop, While/Wend, Exit, Call, Set, On Error Resume Next,
## member chains on host objects and the usual built-in functions.
## VBScript rules kept: no short-circuit And/Or, And/Or/Not are bitwise on
## numbers (True = -1), a literal converts the other side of a comparison to
## its type, Variant string vs number compares number < string, implicit
## variables are local to the procedure, arguments are ByRef by default.
## A run-time error stops the run, as MSScriptControl.Run does.
##
## The host object answers:
##   vb_global(name) -> value or VBScriptEngine.ABSENT
##   vb_get(obj, name, args) -> value     (property get / method with a value)
##   vb_set(obj, name, args, value)       (property let)
##   vb_call(obj, name, args) -> value    (method call statement)
## and reports errors through erreur(msg) on this engine.

const ABSENT := &"__vb_absent__"

enum { T_EOL, T_NUM, T_STR, T_ID, T_OP, T_END }

var subs: Dictionary = {}       # lower name -> {name, params, body, is_func}
var top: Array = []             # module-level statements (run by AddCode)
var parse_error: String = ""
var erreur_execution: String = ""

var _toks: Array = []
var _p: int = 0
var _host: Object = null
var _globals: Dictionary = {}
var _frames: Array = []          # {vars, resume, exit, name, is_func}
var _rng_last: float = 0.0


static func compiler(source: String) -> VBScriptEngine:
	var e := VBScriptEngine.new()
	e._tokenize(source)
	e._parse_program()
	return e


## SriptRunner.Reset + AddCode + Run: globals start empty each time.
func executer(procedure: String, host: Object) -> bool:
	erreur_execution = ""
	if parse_error != "":
		erreur_execution = parse_error
		return false
	_host = host
	_globals = {}
	_frames = [{"vars": _globals, "resume": false, "exit": "", "name": "", "is_func": false}]
	_exec_block(top)
	if erreur_execution != "":
		return false
	var s = subs.get(procedure.to_lower())
	if s == null:
		erreur(procedure + " : procédure introuvable")
		return false
	_appeler_proc(s, [], [])
	_frames.clear()
	_host = null
	return erreur_execution == ""


func a_procedure(nom: String) -> bool:
	return subs.has(nom.to_lower())


func erreur(msg: String) -> void:
	if erreur_execution == "":
		erreur_execution = msg


# ======================================================================
# Tokenizer
# ======================================================================
func _tokenize(src: String) -> void:
	_toks.clear()
	var s: String = src.replace("\r\n", "\n").replace("\r", "\n")
	var n: int = s.length()
	var i: int = 0
	var line: int = 1
	while i < n:
		var c: String = s[i]
		if c == " " or c == "\t":
			i += 1
		elif c == "'":
			while i < n and s[i] != "\n":
				i += 1
		elif c == "\n":
			_tok(T_EOL, "\n", line)
			line += 1
			i += 1
		elif c == ":":
			_tok(T_EOL, ":", line)
			i += 1
		elif c == "_" and _seulement_blancs_jusqua_fin(s, i + 1):
			# line continuation
			while i < n and s[i] != "\n":
				i += 1
			i += 1
			line += 1
		elif c == "\"":
			var buf: String = ""
			i += 1
			while i < n:
				if s[i] == "\"":
					if i + 1 < n and s[i + 1] == "\"":
						buf += "\""
						i += 2
						continue
					i += 1
					break
				if s[i] == "\n":
					break
				buf += s[i]
				i += 1
			_tok(T_STR, buf, line)
		elif c.is_valid_int() or (c == "." and i + 1 < n and s[i + 1].is_valid_int()):
			var j: int = i
			var flottant: bool = false
			while j < n and (s[j].is_valid_int() or s[j] == "."):
				if s[j] == ".":
					flottant = true
				j += 1
			if j < n and (s[j] == "e" or s[j] == "E") and j + 1 < n and (s[j + 1].is_valid_int() or s[j + 1] == "-" or s[j + 1] == "+"):
				flottant = true
				j += 2
				while j < n and s[j].is_valid_int():
					j += 1
			var txt: String = s.substr(i, j - i)
			_tok(T_NUM, float(txt) if flottant else int(txt), line)
			i = j
		elif c == "&" and i + 1 < n and (s[i + 1] == "H" or s[i + 1] == "h") and i + 2 < n and s[i + 2].is_valid_hex_number():
			var j2: int = i + 2
			while j2 < n and s[j2].is_valid_hex_number():
				j2 += 1
			_tok(T_NUM, s.substr(i + 2, j2 - i - 2).hex_to_int(), line)
			i = j2
		elif _est_lettre(c):
			var j3: int = i
			while j3 < n and (_est_lettre(s[j3]) or s[j3].is_valid_int()):
				j3 += 1
			var ident: String = s.substr(i, j3 - i)
			i = j3
			if ident.to_lower() == "rem":
				while i < n and s[i] != "\n":
					i += 1
			else:
				_tok(T_ID, ident, line)
		elif c == "[":
			var j4: int = s.find("]", i)
			if j4 < 0:
				j4 = n
			_tok(T_ID, s.substr(i + 1, j4 - i - 1), line)
			i = j4 + 1
		else:
			var two: String = s.substr(i, 2)
			if two == "<>" or two == "<=" or two == ">=":
				_tok(T_OP, two, line)
				i += 2
			else:
				_tok(T_OP, c, line)
				i += 1
	_tok(T_EOL, "\n", line)
	_tok(T_END, "", line)


func _seulement_blancs_jusqua_fin(s: String, i: int) -> bool:
	while i < s.length() and s[i] != "\n":
		if s[i] != " " and s[i] != "\t":
			return false
		i += 1
	return true


static func _est_lettre(c: String) -> bool:
	var u: int = c.unicode_at(0)
	return (u >= 65 and u <= 90) or (u >= 97 and u <= 122) or c == "_" or u >= 192


func _tok(t: int, v, line: int) -> void:
	_toks.append([t, v, line])


# ======================================================================
# Parser
# ======================================================================
func _peek(o: int = 0) -> Array:
	return _toks[mini(_p + o, _toks.size() - 1)]


func _avancer() -> Array:
	var t: Array = _toks[_p]
	if _p < _toks.size() - 1:
		_p += 1
	return t


func _est_kw(mot: String, o: int = 0) -> bool:
	var t: Array = _peek(o)
	return t[0] == T_ID and str(t[1]).to_lower() == mot


func _est_op(op: String, o: int = 0) -> bool:
	var t: Array = _peek(o)
	return t[0] == T_OP and t[1] == op


func _est_eol() -> bool:
	var t: Array = _peek()
	return t[0] == T_EOL or t[0] == T_END


func _sauter_eol() -> void:
	while _peek()[0] == T_EOL:
		_avancer()


func _attendre_kw(mot: String) -> void:
	if _est_kw(mot):
		_avancer()
	else:
		_erreur_syntaxe("'" + mot + "' attendu")


func _attendre_op(op: String) -> void:
	if _est_op(op):
		_avancer()
	else:
		_erreur_syntaxe("'" + op + "' attendu")


func _erreur_syntaxe(msg: String) -> void:
	if parse_error == "":
		parse_error = "Erreur de syntaxe ligne %d : %s" % [int(_peek()[2]), msg]


func _parse_program() -> void:
	while _peek()[0] != T_END and parse_error == "":
		_sauter_eol()
		if _peek()[0] == T_END:
			break
		if (_est_kw("public") or _est_kw("private")) and (_est_kw("sub", 1) or _est_kw("function", 1)):
			_avancer()
		if _est_kw("sub") or _est_kw("function"):
			_parse_proc()
		elif _est_kw("option"):
			while not _est_eol():
				_avancer()
		else:
			var st = _parse_statement()
			if st != null:
				top.append(st)


func _parse_proc() -> void:
	var is_func: bool = str(_avancer()[1]).to_lower() == "function"
	var nom: String = str(_avancer()[1])
	var params: Array = []
	if _est_op("("):
		_avancer()
		while not _est_op(")") and parse_error == "" and _peek()[0] != T_END:
			var byref: bool = true
			if _est_kw("byval"):
				byref = false
				_avancer()
			elif _est_kw("byref"):
				_avancer()
			if _est_kw("optional"):
				_avancer()
			params.append({"name": str(_avancer()[1]).to_lower(), "byref": byref})
			if _est_op("("):
				_avancer()
				_attendre_op(")")
			if _est_op(","):
				_avancer()
		_attendre_op(")")
	var fin: String = "function" if is_func else "sub"
	var body: Array = _parse_block([fin])
	_attendre_kw("end")
	_attendre_kw(fin)
	subs[nom.to_lower()] = {"name": nom, "params": params, "body": body, "is_func": is_func}


## Statements until "End <one of fins>" (or another terminator keyword).
func _parse_block(fins: Array, autres: Array = []) -> Array:
	var body: Array = []
	while parse_error == "":
		_sauter_eol()
		if _peek()[0] == T_END:
			_erreur_syntaxe("fin de bloc attendue")
			break
		if _est_kw("end"):
			var suivant: String = str(_peek(1)[1]).to_lower()
			if suivant in fins:
				break
		var fini: bool = false
		for a in autres:
			if _est_kw(a):
				fini = true
		if fini:
			break
		var st = _parse_statement()
		if st != null:
			body.append(st)
	return body


func _parse_statement():
	var t: Array = _peek()
	var ligne: int = int(t[2])
	if t[0] != T_ID:
		_erreur_syntaxe("instruction attendue")
		_avancer()
		return null
	var kw: String = str(t[1]).to_lower()
	match kw:
		"dim", "redim", "public", "private", "const":
			_avancer()
			if kw == "redim" and _est_kw("preserve"):
				_avancer()
			var noms: Array = []
			var valeurs: Array = []
			while not _est_eol():
				noms.append(str(_avancer()[1]).to_lower())
				if _est_op("("):
					while not _est_op(")") and not _est_eol():
						_avancer()
					_attendre_op(")")
				if kw == "const" and _est_op("="):
					_avancer()
					valeurs.append(_parse_expr())
				else:
					valeurs.append(null)
				if _est_op(","):
					_avancer()
				else:
					break
			return {"k": "dim", "names": noms, "values": valeurs, "l": ligne}
		"if":
			return _parse_if()
		"select":
			return _parse_select()
		"for":
			return _parse_for()
		"do":
			return _parse_do()
		"while":
			_avancer()
			var cond = _parse_expr()
			var body: Array = _parse_block([], ["wend"])
			_attendre_kw("wend")
			return {"k": "loop", "cond": cond, "until": false, "post": false, "body": body, "l": ligne}
		"exit":
			_avancer()
			var quoi: String = str(_avancer()[1]).to_lower()
			return {"k": "exit", "what": quoi, "l": ligne}
		"on":
			_avancer()
			_attendre_kw("error")
			if _est_kw("resume"):
				_avancer()
				_attendre_kw("next")
				return {"k": "onerror", "resume": true, "l": ligne}
			_attendre_kw("goto")
			_avancer()
			return {"k": "onerror", "resume": false, "l": ligne}
		"call":
			_avancer()
			var cible = _parse_chaine()
			return {"k": "call", "target": cible, "args": [], "l": ligne}
		"set":
			_avancer()
			var lhs = _parse_chaine()
			_attendre_op("=")
			return {"k": "assign", "target": lhs, "expr": _parse_expr(), "l": ligne}
		"randomize":
			_avancer()
			while not _est_eol():
				_avancer()
			return null
	var chaine = _parse_chaine()
	if _est_op("="):
		_avancer()
		return {"k": "assign", "target": chaine, "expr": _parse_expr(), "l": ligne}
	var args: Array = []
	if not _est_eol() and not _est_kw("else"):
		args = _parse_liste_args_sans_parentheses()
	return {"k": "call", "target": chaine, "args": args, "l": ligne}


func _parse_liste_args_sans_parentheses() -> Array:
	var args: Array = []
	while parse_error == "":
		if _est_op(","):
			args.append(null)  # missing optional argument
		else:
			args.append(_parse_expr())
		if _est_op(","):
			_avancer()
		else:
			break
	return args


func _parse_if() -> Dictionary:
	var ligne: int = int(_avancer()[2])
	var cond = _parse_expr()
	_attendre_kw("then")
	var branches: Array = []
	var sinon: Array = []
	if not _est_eol():
		# one-line If
		var corps: Array = _parse_ligne_simple()
		branches.append([cond, corps])
		if _est_kw("else"):
			_avancer()
			sinon = _parse_ligne_simple()
		return {"k": "if", "branches": branches, "else": sinon, "l": ligne}
	var corps2: Array = _parse_block(["if"], ["elseif", "else"])
	branches.append([cond, corps2])
	while _est_kw("elseif") and parse_error == "":
		_avancer()
		var c2 = _parse_expr()
		_attendre_kw("then")
		branches.append([c2, _parse_block(["if"], ["elseif", "else"])])
	if _est_kw("else"):
		_avancer()
		sinon = _parse_block(["if"])
	_attendre_kw("end")
	_attendre_kw("if")
	return {"k": "if", "branches": branches, "else": sinon, "l": ligne}


func _parse_ligne_simple() -> Array:
	var corps: Array = []
	while parse_error == "":
		if _peek()[0] == T_EOL and _peek()[1] == ":":
			_avancer()
			continue
		if _est_eol() or _est_kw("else"):
			break
		var st = _parse_statement()
		if st != null:
			corps.append(st)
	return corps


func _parse_select() -> Dictionary:
	var ligne: int = int(_avancer()[2])
	_attendre_kw("case")
	var expr = _parse_expr()
	var cas: Array = []
	_sauter_eol()
	while _est_kw("case") and parse_error == "":
		_avancer()
		var valeurs = null
		if _est_kw("else"):
			_avancer()
		else:
			valeurs = []
			while parse_error == "":
				if _est_kw("is"):
					_avancer()
					var op: String = str(_avancer()[1])
					valeurs.append({"is": op, "v": _parse_expr()})
				else:
					var a = _parse_expr()
					if _est_kw("to"):
						_avancer()
						valeurs.append({"de": a, "a": _parse_expr()})
					else:
						valeurs.append({"eq": a})
				if _est_op(","):
					_avancer()
				else:
					break
		cas.append([valeurs, _parse_block(["select"], ["case"])])
	_attendre_kw("end")
	_attendre_kw("select")
	return {"k": "select", "expr": expr, "cases": cas, "l": ligne}


func _parse_for() -> Dictionary:
	var ligne: int = int(_avancer()[2])
	if _est_kw("each"):
		_erreur_syntaxe("For Each non pris en charge")
		return {}
	var var_nom: String = str(_avancer()[1]).to_lower()
	_attendre_op("=")
	var de = _parse_expr()
	_attendre_kw("to")
	var a = _parse_expr()
	var pas = null
	if _est_kw("step"):
		_avancer()
		pas = _parse_expr()
	var body: Array = _parse_block([], ["next"])
	_attendre_kw("next")
	if _peek()[0] == T_ID:
		_avancer()
	return {"k": "for", "var": var_nom, "from": de, "to": a, "step": pas, "body": body, "l": ligne}


func _parse_do() -> Dictionary:
	var ligne: int = int(_avancer()[2])
	var cond = null
	var until: bool = false
	var post: bool = false
	if _est_kw("while") or _est_kw("until"):
		until = str(_avancer()[1]).to_lower() == "until"
		cond = _parse_expr()
	var body: Array = _parse_block([], ["loop"])
	_attendre_kw("loop")
	if cond == null and (_est_kw("while") or _est_kw("until")):
		until = str(_avancer()[1]).to_lower() == "until"
		cond = _parse_expr()
		post = true
	return {"k": "loop", "cond": cond, "until": until, "post": post, "body": body, "l": ligne}


## identifier ( "." name | "(" args ")" )*
func _parse_chaine():
	var t: Array = _peek()
	var noeud
	if t[0] == T_ID:
		_avancer()
		noeud = {"k": "id", "name": str(t[1]).to_lower()}
	elif _est_op("."):
		_erreur_syntaxe("With non pris en charge")
		return {"k": "lit", "v": null}
	else:
		_erreur_syntaxe("identificateur attendu")
		_avancer()
		return {"k": "lit", "v": null}
	while parse_error == "":
		if _est_op("."):
			_avancer()
			noeud = {"k": "mem", "obj": noeud, "name": str(_avancer()[1]).to_lower()}
		elif _est_op("("):
			_avancer()
			var args: Array = []
			while not _est_op(")") and parse_error == "" and _peek()[0] != T_END:
				if _est_op(","):
					args.append(null)
				else:
					args.append(_parse_expr())
				if _est_op(","):
					_avancer()
					if _est_op(")"):
						args.append(null)
				else:
					break
			_attendre_op(")")
			noeud = {"k": "idx", "target": noeud, "args": args}
		else:
			break
	return noeud


# Expression precedence (lowest first): Imp, Eqv, Xor, Or, And, Not,
# comparisons, &, + -, Mod, \, * /, unary -, ^
func _parse_expr():
	return _parse_binaire(0)


const _NIVEAUX: Array = [
	["imp"], ["eqv"], ["xor"], ["or"], ["and"],
]


func _parse_binaire(niveau: int):
	if niveau >= _NIVEAUX.size():
		return _parse_not()
	var gauche = _parse_binaire(niveau + 1)
	while _peek()[0] == T_ID and str(_peek()[1]).to_lower() in _NIVEAUX[niveau]:
		var op: String = str(_avancer()[1]).to_lower()
		gauche = {"k": "bin", "op": op, "a": gauche, "b": _parse_binaire(niveau + 1)}
	return gauche


func _parse_not():
	if _est_kw("not"):
		_avancer()
		return {"k": "not", "a": _parse_not()}
	return _parse_comparaison()


func _parse_comparaison():
	var gauche = _parse_concat()
	while true:
		var t: Array = _peek()
		if t[0] == T_OP and t[1] in ["=", "<>", "<", ">", "<=", ">="]:
			_avancer()
			gauche = {"k": "cmp", "op": t[1], "a": gauche, "b": _parse_concat()}
		elif t[0] == T_ID and str(t[1]).to_lower() == "is":
			_avancer()
			gauche = {"k": "cmp", "op": "is", "a": gauche, "b": _parse_concat()}
		else:
			break
	return gauche


func _parse_concat():
	var gauche = _parse_additif()
	while _est_op("&"):
		_avancer()
		gauche = {"k": "bin", "op": "&", "a": gauche, "b": _parse_additif()}
	return gauche


func _parse_additif():
	var gauche = _parse_mod()
	while _est_op("+") or _est_op("-"):
		var op: String = str(_avancer()[1])
		gauche = {"k": "bin", "op": op, "a": gauche, "b": _parse_mod()}
	return gauche


func _parse_mod():
	var gauche = _parse_div_entiere()
	while _est_kw("mod"):
		_avancer()
		gauche = {"k": "bin", "op": "mod", "a": gauche, "b": _parse_div_entiere()}
	return gauche


func _parse_div_entiere():
	var gauche = _parse_mult()
	while _est_op("\\"):
		_avancer()
		gauche = {"k": "bin", "op": "\\", "a": gauche, "b": _parse_mult()}
	return gauche


func _parse_mult():
	var gauche = _parse_unaire()
	while _est_op("*") or _est_op("/"):
		var op: String = str(_avancer()[1])
		gauche = {"k": "bin", "op": op, "a": gauche, "b": _parse_unaire()}
	return gauche


func _parse_unaire():
	if _est_op("-"):
		_avancer()
		return {"k": "neg", "a": _parse_unaire()}
	if _est_op("+"):
		_avancer()
		return _parse_unaire()
	return _parse_puissance()


func _parse_puissance():
	var gauche = _parse_primaire()
	while _est_op("^"):
		_avancer()
		gauche = {"k": "bin", "op": "^", "a": gauche, "b": _parse_primaire()}
	return gauche


func _parse_primaire():
	var t: Array = _peek()
	match int(t[0]):
		T_NUM:
			_avancer()
			return {"k": "lit", "v": t[1]}
		T_STR:
			_avancer()
			return {"k": "lit", "v": t[1]}
		T_OP:
			if t[1] == "(":
				_avancer()
				var e = _parse_expr()
				_attendre_op(")")
				return {"k": "par", "a": e}
		T_ID:
			var mot: String = str(t[1]).to_lower()
			match mot:
				"true":
					_avancer()
					return {"k": "lit", "v": true}
				"false":
					_avancer()
					return {"k": "lit", "v": false}
				"empty", "null", "nothing":
					_avancer()
					return {"k": "lit", "v": null}
				"new":
					_erreur_syntaxe("New non pris en charge")
					return {"k": "lit", "v": null}
			return _parse_chaine()
	_erreur_syntaxe("expression attendue")
	_avancer()
	return {"k": "lit", "v": null}


# ======================================================================
# Execution
# ======================================================================
func _cadre() -> Dictionary:
	return _frames[_frames.size() - 1]


func _exec_block(body: Array) -> void:
	for st in body:
		_exec(st)
		if erreur_execution != "":
			if bool(_cadre()["resume"]):
				erreur_execution = ""
				continue
			return
		if str(_cadre()["exit"]) != "":
			return


func _exec(st: Dictionary) -> void:
	match str(st["k"]):
		"dim":
			var noms: Array = st["names"]
			for i in range(noms.size()):
				var v = null
				if st["values"][i] != null:
					v = _eval(st["values"][i])
				_cadre()["vars"][noms[i]] = v
		"assign":
			_affecter(st["target"], _eval(st["expr"]))
		"call":
			_executer_appel(st["target"], st["args"])
		"if":
			for br in st["branches"]:
				var c = _eval(br[0])
				if erreur_execution != "":
					return
				if _vrai(c):
					_exec_block(br[1])
					return
			_exec_block(st["else"])
		"select":
			var v = _eval(st["expr"])
			for cas in st["cases"]:
				if cas[0] == null:
					_exec_block(cas[1])
					return
				for cv in cas[0]:
					var ok: bool = false
					if cv.has("eq"):
						ok = _vrai(_comparer("=", v, _eval(cv["eq"]), false, _est_litteral(cv["eq"])))
					elif cv.has("de"):
						ok = _vrai(_comparer(">=", v, _eval(cv["de"]), false, true)) and _vrai(_comparer("<=", v, _eval(cv["a"]), false, true))
					else:
						ok = _vrai(_comparer(str(cv["is"]), v, _eval(cv["v"]), false, _est_litteral(cv["v"])))
					if ok:
						_exec_block(cas[1])
						return
		"for":
			var de = _num(_eval(st["from"]))
			var a = _num(_eval(st["to"]))
			var pas = 1 if st["step"] == null else _num(_eval(st["step"]))
			if erreur_execution != "":
				return
			var nom: String = st["var"]
			_ecrire_var(nom, de)
			var garde: int = 0
			while erreur_execution == "":
				var cur = _num(_lire_var(nom))
				if (pas >= 0 and cur > a) or (pas < 0 and cur < a):
					break
				_exec_block(st["body"])
				if _sortie("for"):
					break
				_ecrire_var(nom, _num(_lire_var(nom)) + pas)
				garde += 1
				if garde > 10000000:
					erreur("boucle infinie")
		"loop":
			var garde2: int = 0
			while erreur_execution == "":
				if not bool(st["post"]) and st["cond"] != null and not _condition_boucle(st):
					break
				_exec_block(st["body"])
				if _sortie("do"):
					break
				if bool(st["post"]) and not _condition_boucle(st):
					break
				garde2 += 1
				if garde2 > 10000000:
					erreur("boucle infinie")
		"exit":
			var quoi: String = st["what"]
			_cadre()["exit"] = quoi
		"onerror":
			_cadre()["resume"] = bool(st["resume"])
			erreur_execution = ""


func _condition_boucle(st: Dictionary) -> bool:
	var c: bool = _vrai(_eval(st["cond"]))
	return not c if bool(st["until"]) else c


func _sortie(boucle: String) -> bool:
	var e: String = str(_cadre()["exit"])
	if e == boucle:
		_cadre()["exit"] = ""
		return true
	return e != ""


func _lire_var(nom: String):
	var c: Dictionary = _cadre()
	if c["vars"].has(nom):
		return c["vars"][nom]
	return _globals.get(nom)


func _ecrire_var(nom: String, v) -> void:
	var c: Dictionary = _cadre()
	if c["vars"].has(nom):
		c["vars"][nom] = v
	elif _globals.has(nom):
		_globals[nom] = v
	else:
		c["vars"][nom] = v


func _variable_existe(nom: String) -> bool:
	return _cadre()["vars"].has(nom) or _globals.has(nom)


func _affecter(cible: Dictionary, v) -> void:
	if erreur_execution != "":
		return
	match str(cible["k"]):
		"id":
			_ecrire_var(cible["name"], v)
		"mem":
			var o = _eval(cible["obj"])
			if erreur_execution == "":
				_host.vb_set(o, cible["name"], [], v)
		"idx":
			var t: Dictionary = cible["target"]
			var args: Array = _eval_args(cible["args"])
			if erreur_execution != "":
				return
			if str(t["k"]) == "mem":
				var o2 = _eval(t["obj"])
				if erreur_execution == "":
					_host.vb_set(o2, t["name"], args, v)
			elif str(t["k"]) == "id" and _variable_existe(t["name"]):
				var tab = _lire_var(t["name"])
				if tab is Array and args.size() == 1:
					tab[int(_num(args[0]))] = v
				else:
					erreur("Type incompatible")
			else:
				erreur("Affectation impossible")
		_:
			erreur("Affectation impossible")


func _executer_appel(cible: Dictionary, args_extra: Array) -> void:
	match str(cible["k"]):
		"id":
			var nom: String = cible["name"]
			_appeler_nom(nom, args_extra, true)
		"mem":
			var o = _eval(cible["obj"])
			var va: Array = _eval_args(args_extra)
			if erreur_execution == "":
				_host.vb_call(o, cible["name"], va)
		"idx":
			var t: Dictionary = cible["target"]
			var args: Array = cible["args"] + args_extra
			if str(t["k"]) == "mem":
				var o2 = _eval(t["obj"])
				var va2: Array = _eval_args(args)
				if erreur_execution == "":
					_host.vb_call(o2, t["name"], va2)
			elif str(t["k"]) == "id":
				_appeler_nom(t["name"], args, true)
			else:
				_eval(cible)


## A bare name: user procedure, built-in function, variable or host object.
func _appeler_nom(nom: String, noeuds_args: Array, instruction: bool):
	if subs.has(nom) and not _variable_existe(nom):
		var va4: Array = _eval_args(noeuds_args)
		if erreur_execution != "":
			return null
		return _appeler_proc(subs[nom], va4, noeuds_args)
	if _variable_existe(nom):
		var v = _lire_var(nom)
		if noeuds_args.is_empty():
			return v
		if v is Array:
			var i: int = int(_num(_eval(noeuds_args[0])))
			if i >= 0 and i < v.size():
				return v[i]
			erreur("L'indice n'appartient pas à la sélection")
			return null
		if v is Object:
			return _host.vb_get(v, "", _eval_args(noeuds_args))
		erreur("Type incompatible : " + nom)
		return null
	var g = _host.vb_global(nom)
	if not (g is StringName and g == ABSENT):
		if noeuds_args.is_empty():
			return g
		return _host.vb_get(g, "", _eval_args(noeuds_args))
	var va5: Array = _eval_args(noeuds_args)
	if erreur_execution != "":
		return null
	var r = _builtin(nom, va5)
	if r is StringName and r == ABSENT:
		if noeuds_args.is_empty() and not instruction:
			return null  # implicitly declared variable (Empty)
		erreur("Type incompatible : '" + nom + "'")
		return null
	return r


func _appeler_proc(s: Dictionary, args: Array, noeuds_args: Array):
	var params: Array = s["params"]
	if args.size() > params.size():
		erreur("Nombre d'arguments incorrect : " + str(s["name"]))
		return null
	var vars: Dictionary = {}
	for i in range(params.size()):
		vars[params[i]["name"]] = args[i] if i < args.size() else null
	var nom: String = str(s["name"]).to_lower()
	if bool(s["is_func"]):
		vars[nom] = null
	_frames.append({"vars": vars, "resume": false, "exit": "", "name": nom, "is_func": s["is_func"]})
	if _frames.size() > 200:
		erreur("Espace pile insuffisant")
	else:
		_exec_block(s["body"])
	var cadre: Dictionary = _frames.pop_back()
	# ByRef write-back for plain variables
	if erreur_execution == "":
		for i in range(mini(params.size(), noeuds_args.size())):
			var na = noeuds_args[i]
			if bool(params[i]["byref"]) and na != null and str(na["k"]) == "id" and _variable_existe(na["name"]):
				_ecrire_var(na["name"], cadre["vars"].get(params[i]["name"]))
	return cadre["vars"].get(nom) if bool(s["is_func"]) else null


func _eval_args(noeuds: Array) -> Array:
	var r: Array = []
	for n in noeuds:
		r.append(null if n == null else _eval(n))
	return r


func _est_litteral(n) -> bool:
	if n == null:
		return false
	var k: String = str(n["k"])
	if k == "lit":
		return true
	if k == "neg" or k == "par":
		return _est_litteral(n["a"])
	return false


func _eval(n):
	if erreur_execution != "" or n == null:
		return null
	match str(n["k"]):
		"lit":
			return n["v"]
		"par":
			return _eval(n["a"])
		"id":
			return _appeler_nom(n["name"], [], false)
		"mem":
			var o = _eval(n["obj"])
			if erreur_execution != "":
				return null
			return _host.vb_get(o, n["name"], [])
		"idx":
			var t: Dictionary = n["target"]
			if str(t["k"]) == "id":
				return _appeler_nom(t["name"], n["args"], false)
			if str(t["k"]) == "mem":
				var o2 = _eval(t["obj"])
				var va3: Array = _eval_args(n["args"])
				if erreur_execution != "":
					return null
				return _host.vb_get(o2, t["name"], va3)
			var base = _eval(t)
			if base is Object:
				return _host.vb_get(base, "", _eval_args(n["args"]))
			erreur("Type incompatible")
			return null
		"neg":
			var v = _eval(n["a"])
			if v is String:
				v = _num(v)
			return -_num(v) if not (v is int) else -v
		"not":
			var a = _eval(n["a"])
			if a is bool:
				return not a
			if a == null:
				return -1
			return ~int(_clng(_num(a)))
		"cmp":
			return _comparer(n["op"], _eval(n["a"]), _eval(n["b"]), _est_litteral(n["a"]), _est_litteral(n["b"]))
		"bin":
			return _binaire(n["op"], _eval(n["a"]), _eval(n["b"]))
	erreur("Expression invalide")
	return null


# ---------------------------------------------------------------- values
func _vrai(v) -> bool:
	if v is bool:
		return v
	if v == null:
		return false
	if v is int or v is float:
		return v != 0
	if v is String:
		var l: String = v.to_lower()
		if l == "true" or l == "vrai":
			return true
		if l == "false" or l == "faux" or l == "":
			return false
		if l.is_valid_float():
			return float(l) != 0.0
		erreur("Type incompatible : '" + v + "'")
		return false
	return v != null


func _num(v):
	if v is int or v is float:
		return v
	if v is bool:
		return -1 if v else 0
	if v == null:
		return 0
	if v is String:
		var s: String = v.strip_edges().replace(",", ".")
		if s.is_valid_int():
			return int(s)
		if s.is_valid_float():
			return float(s)
		erreur("Type incompatible : '" + v + "'")
		return 0
	erreur("Type incompatible")
	return 0


static func chaine(v) -> String:
	if v == null:
		return ""
	if v is bool:
		return "Vrai" if v else "Faux"
	if v is float:
		if v == floor(v) and absf(v) < 1e15:
			return str(int(v))
		return str(v)
	return str(v)


func _comparer(op: String, a, b, a_lit: bool, b_lit: bool):
	if op == "is":
		return is_same(a, b)
	# Empty takes the type of the other side
	if a == null:
		a = "" if b is String else 0
	if b == null:
		b = "" if a is String else 0
	if a is bool:
		a = -1 if a else 0
	if b is bool:
		b = -1 if b else 0
	var na: bool = a is int or a is float
	var nb: bool = b is int or b is float
	var r: int
	if na and nb:
		r = _ordre(float(a), float(b))
	elif a is String and b is String:
		r = _ordre_chaine(a, b)
	elif na and b is String:
		if a_lit:
			r = _ordre(float(a), float(_num(b)))
		elif b_lit:
			r = _ordre_chaine(chaine(a), b)
		else:
			r = -1  # numeric Variant < string Variant
	elif a is String and nb:
		if b_lit:
			r = _ordre(float(_num(a)), float(b))
		elif a_lit:
			r = _ordre_chaine(a, chaine(b))
		else:
			r = 1
	elif a is Object or b is Object:
		r = 0 if is_same(a, b) else 1
	else:
		r = _ordre_chaine(chaine(a), chaine(b))
	if erreur_execution != "":
		return false
	match op:
		"=": return r == 0
		"<>": return r != 0
		"<": return r < 0
		">": return r > 0
		"<=": return r <= 0
		">=": return r >= 0
	return false


static func _ordre(x: float, y: float) -> int:
	return 0 if x == y else (-1 if x < y else 1)


static func _ordre_chaine(x: String, y: String) -> int:
	return 0 if x == y else (-1 if x < y else 1)


func _binaire(op: String, a, b):
	match op:
		"&":
			return chaine(a) + chaine(b)
		"+":
			if a is String and b is String:
				return a + b
			return _arith(op, _num(a), _num(b))
		"-", "*":
			return _arith(op, _num(a), _num(b))
		"/":
			var d = float(_num(b))
			if d == 0.0:
				erreur("Division par zéro")
				return 0
			return float(_num(a)) / d
		"\\":
			var x: int = _clng(float(_num(a)))
			var y: int = _clng(float(_num(b)))
			if y == 0:
				erreur("Division par zéro")
				return 0
			return int(float(x) / float(y))
		"mod":
			var x2: int = _clng(float(_num(a)))
			var y2: int = _clng(float(_num(b)))
			if y2 == 0:
				erreur("Division par zéro")
				return 0
			return x2 - y2 * int(float(x2) / float(y2))
		"^":
			return pow(float(_num(a)), float(_num(b)))
		"and", "or", "xor", "eqv", "imp":
			if a is bool and b is bool:
				match op:
					"and": return a and b
					"or": return a or b
					"xor": return a != b
					"eqv": return a == b
					"imp": return (not a) or b
			var ia: int = _clng(float(_num(a)))
			var ib: int = _clng(float(_num(b)))
			match op:
				"and": return ia & ib
				"or": return ia | ib
				"xor": return ia ^ ib
				"eqv": return ~(ia ^ ib)
				"imp": return (~ia) | ib
	erreur("Opérateur inconnu " + op)
	return null


func _arith(op: String, x, y):
	if x is int and y is int:
		match op:
			"+": return x + y
			"-": return x - y
			"*": return x * y
	var fx: float = float(x)
	var fy: float = float(y)
	match op:
		"+": return fx + fy
		"-": return fx - fy
		"*": return fx * fy
	return 0


# ---------------------------------------------------------------- built-ins
func _builtin(nom: String, a: Array):
	var n: int = a.size()
	match nom:
		"int":
			return _entier(floor(float(_num(a[0])))) if n == 1 else ABSENT
		"fix":
			var f: float = float(_num(a[0]))
			return _entier(floor(f) if f >= 0.0 else ceil(f))
		"cint", "clng":
			return _clng(float(_num(a[0])))
		"cdbl", "csng":
			return float(_num(a[0]))
		"cstr":
			return chaine(a[0])
		"cbool":
			return _vrai(a[0])
		"abs":
			var v = _num(a[0])
			return absi(v) if v is int else absf(v)
		"sgn":
			return signi(int(sign(float(_num(a[0])))))
		"sqr":
			return sqrt(float(_num(a[0])))
		"round":
			var dec: int = int(_num(a[1])) if n > 1 else 0
			var m: float = pow(10.0, dec)
			return float(_clng(float(_num(a[0])) * m)) / m if dec > 0 else _clng(float(_num(a[0])))
		"len":
			return chaine(a[0]).length()
		"left":
			return chaine(a[0]).left(int(_num(a[1])))
		"right":
			var s: String = chaine(a[0])
			return s.right(mini(int(_num(a[1])), s.length()))
		"mid":
			var s2: String = chaine(a[0])
			var debut: int = int(_num(a[1])) - 1
			return s2.substr(debut) if n < 3 else s2.substr(debut, int(_num(a[2])))
		"ucase":
			return chaine(a[0]).to_upper()
		"lcase":
			return chaine(a[0]).to_lower()
		"trim":
			return chaine(a[0]).strip_edges()
		"ltrim":
			return chaine(a[0]).strip_edges(true, false)
		"rtrim":
			return chaine(a[0]).strip_edges(false, true)
		"space":
			return " ".repeat(int(_num(a[0])))
		"instr":
			if n == 2:
				return chaine(a[0]).find(chaine(a[1])) + 1
			return chaine(a[1]).find(chaine(a[2]), int(_num(a[0])) - 1) + 1
		"replace":
			return chaine(a[0]).replace(chaine(a[1]), chaine(a[2]))
		"chr":
			return String.chr(int(_num(a[0])))
		"asc":
			var s3: String = chaine(a[0])
			return s3.unicode_at(0) if s3 != "" else 0
		"isnumeric":
			var s4: String = chaine(a[0]).strip_edges().replace(",", ".")
			return a[0] is int or a[0] is float or s4.is_valid_float()
		"isempty":
			return a[0] == null
		"rnd":
			_rng_last = _rnd()
			return _rng_last
		"timer":
			return float(Time.get_ticks_msec()) / 1000.0
		"msgbox":
			return 1
	return ABSENT


## CLng: banker's rounding (same as VB.clng, kept local so the engine has
## no dependency on the game autoloads)
static func _clng(v: float) -> int:
	var f: float = floorf(v)
	var diff: float = v - f
	if diff > 0.5:
		return int(f) + 1
	if diff < 0.5:
		return int(f)
	var fi: int = int(f)
	return fi if fi % 2 == 0 else fi + 1


## Rnd: [0, 1)
static func _rnd() -> float:
	var r: float = randf()
	return 0.0 if r >= 1.0 else r


static func _entier(f: float):
	return int(f) if absf(f) < 9.0e18 else f
