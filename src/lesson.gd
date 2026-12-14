extends RefCounted
const R = preload("res://src/rules.gd")

static func explain(card: int, opt: Dictionary, score: int, cfg: Dictionary) -> String:
	var name = R.card_name(card)
	if opt.take.is_empty():
		return name+" queda en la mesa. No se recogen cartas ni se suman puntos. El siguiente jugador puede intentar capturarla."
	var parts = PackedStringArray()
	if opt.base.size()==1:
		parts.append("Igualdad: %s = %s (mismo valor)." % [name,R.card_name(opt.base[0])])
	else:
		var nums = PackedStringArray()
		for c in opt.base: nums.append(str(R.rank(c)))
		parts.append("Suma: %s = %d. Se usa %s." % [" + ".join(nums),R.rank(card),name])
	if opt.take.size()>opt.base.size():
		var seq = PackedStringArray([R.RANKS[R.rank(card)-1]])
		for i in range(opt.base.size(),opt.take.size()): seq.append(R.RANKS[R.rank(opt.take[i])-1])
		parts.append("Secuencia: "+" → ".join(seq)+" (sin saltos).")
	if opt.fall: parts.append("Caída: iguala la última carta rival.")
	if opt.clean:
		if score==38: parts.append("Limpia: mesa vacía; a 38 no añade puntos.")
		elif opt.fall and cfg.combo==2: parts.append("Limpia: mesa vacía; este perfil da 2 por ambas.")
		else: parts.append("Limpia: la mesa queda vacía.")
	parts.append("+%d puntos · %d cartas." % [opt.points,opt.take.size()+1])
	return "\n".join(parts)

static func carton(count: int, pts: int, score: int, cfg: Dictionary) -> String:
	if score==38 and not cfg.carton38: return "A 38 este perfil no permite puntuar por cartón."
	if count>=20:
		var extra = count-20
		var raw = 6+extra
		return "%d cartas: 6 por las primeras 20 + %d adicionales = %d%s. Se suman %d puntos." % [count,extra,raw," (redondeado a %d)" % pts if raw%2!=0 else "",pts]
	return "%d capturas. Con mayoría inferior a 20, este perfil otorga %d puntos." % [count,pts]
