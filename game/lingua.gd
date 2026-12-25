extends Translation
## L'inglese. La frase italiana e' la chiave della sua traduzione (testi/en.json): quello che non c'e' resta com'e'.
## Vale da sola per ogni scritta (Label, Button, Label3D: Godot chiede qui); chi disegna il testo a mano passa da G.t().
## Molte frasi del gioco si compongono strada facendo («Parla con » + nome, «%d su %d»): si riconosce il modello e si traducono i pezzi.
const SEGNI := "✦◈▸▶•→←↑↓↻✓◆›"
static var en := false
static var _d := {}          # frase -> inglese
static var _m := []          # frasi con dei buchi: [RegEx, pezzi inglesi, il pezzo italiano piu' lungo]
static var _pre := []        # inizi: «Parla con »
static var _suf := []        # finali: «: portalo al calderone»
static var _c := {}          # gia' viste
static var _io: Translation
static var prova := false    # nelle prove si tiene l'elenco di quello che nessuno ha tradotto
static var mancanti := {}

func _get_message(t: StringName, _ctx: StringName) -> StringName: return StringName(di(String(t)))

static func scegli(si: bool) -> void:
	if si and _d.is_empty(): _leggi()
	si = si and not _d.is_empty()
	if si == en: return
	en = si; _c.clear()
	if en:
		if _io == null: _io = load("res://game/lingua.gd").new(); _io.locale = "en"
		TranslationServer.add_translation(_io); TranslationServer.set_locale("en")
	else: TranslationServer.remove_translation(_io); TranslationServer.set_locale("it")

static func _leggi() -> void:
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://testi/en.json")); if not j is Dictionary: return
	var buco := RegEx.create_from_string("%[-+0-9.]*[a-z%]"); var lett := RegEx.create_from_string("[A-Za-zÀ-ú]{2}")
	for k: String in j:
		if j[k] == null: continue
		var v: String = j[k]; _d[k] = v
		if k.contains("%"):
			var r := "(?s)^"; var u := 0; var lungo := ""; var en_p := []; var uv := 0
			for b in buco.search_all(k):
				var p := k.substr(u, b.get_start() - u); if p.length() > lungo.length(): lungo = p
				var t := b.get_string(); r += _piano(p) + ("%" if t == "%%" else ("(.*?)" if t.ends_with("s") else "([-+]?[\\d.]+)")); u = b.get_end()
			var c := k.substr(u); if c.length() > lungo.length(): lungo = c
			for b in buco.search_all(v): if b.get_string() != "%%": en_p.append(v.substr(uv, b.get_start() - uv).replace("%%", "%")); uv = b.get_end()
			en_p.append(v.substr(uv).replace("%%", "%"))
			if lett.search(k.replace("%s", "").replace("%d", "")) or k.begins_with("%s") or k.contains("«"): _m.append([RegEx.create_from_string(r + _piano(c) + "$"), en_p, lungo, k.length()])
		elif k.length() > 3:
			if k.ends_with(" "): _pre.append(k)
			if k[0] in " .:,;—": _suf.append(k)
	_m.sort_custom(func(a, b): return a[2].length() * 100 + a[3] > b[2].length() * 100 + b[3]); _pre.sort_custom(func(a, b): return a.length() > b.length()); _suf.sort_custom(func(a, b): return a.length() > b.length())

static func _piano(t: String) -> String:
	for q in "\\.^$|?*+()[]{}": t = t.replace(q, "\\" + q)
	return t

static func di(t: String) -> String:
	if not en or t == "": return t
	if _c.has(t): return _c[t]
	if _c.size() > 4000: _c.clear()
	var r := _cerca(t, 0); _c[t] = r; _c[r] = r
	if prova and r == t and not _d.has(t) and not t.begins_with("[") and _parole(t) and not mancanti.has(t): mancanti[t] = true; print("MANCA «", t, "»")
	return r

static func gia(t: String) -> String:
	## questa e' gia' inglese (o contiene il nome di un tasto): non cercarla piu'
	if en: _c[t] = t
	return t

static func _parole(t: String) -> bool:
	var n := 0
	for i in t.length(): n = n + 1 if t[i].to_lower() != t[i].to_upper() else 0; if n >= 2: return true
	return false

static func _cerca(t: String, p: int) -> String:
	if _d.has(t): return _d[t]
	if p > 4 or t.length() < 2 or t.is_valid_float(): return t
	if t.length() < 8 and t.contains(",") and t.replace(",", ".").is_valid_float(): return t.replace(",", ".")      # 0,8 kg -> 0.8 kg
	var s := t.strip_edges()
	if s == "": return t
	if s.length() < t.length(): var a := t.find(s); var x := _cerca(s, p + 1); return t.left(a) + x + t.substr(a + s.length()) if x != s else _pezzi(t, p)
	return _pezzi(t, p)

static func _pezzi(t: String, p: int) -> String:
	if t[0] in SEGNI and t.length() > 2: return t[0] + _cerca(t.substr(1), p + 1)
	for q in _m:
		if not t.contains(q[2]): continue
		var m: RegExMatch = q[0].search(t); if m == null: continue
		var o: String = q[1][0]; var g := 1
		for i in range(1, q[1].size()): o += _cerca(m.get_string(g), p + 1) + q[1][i]; g += 1
		return o
	for q: String in _pre: if t.begins_with(q): return _d[q] + _cerca(t.substr(q.length()), p + 1)
	for q: String in _suf: if t.ends_with(q): return _cerca(t.left(t.length() - q.length()), p + 1) + _d[q]
	for q in ["\n", "   ·   ", "  ·  ", "    ", " · ", " — ", ": "]:
		if t.contains(q):
			var l := Array(t.split(q)); var o := l.map(func(z): return _cerca(z, p + 1)); if o != l: return q.join(PackedStringArray(o))
	if t.contains(", "):      # un elenco di nomi: solo se si conoscono tutti
		var l := Array(t.split(", ")); if l.all(func(z): return _d.has(z)): return ", ".join(PackedStringArray(l.map(func(z): return _d[z])))
	return t
