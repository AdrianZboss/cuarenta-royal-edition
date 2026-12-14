extends RefCounted
const R=preload("res://src/rules.gd")
const L=preload("res://src/lesson.gd")
static func move_value(o: Dictionary) -> int:
	return int(o.points)*12+o.take.size()
static func build(hand: Array,table: Array,last: int,enemy: bool,score: int,cfg: Dictionary) -> Dictionary:
	var best=-1
	var moves=[]
	for c in hand:
		var o=R.best_option(c,table,last,enemy,score,cfg)
		moves.append({"card":c,"option":o,"value":move_value(o)})
		best=maxi(best,move_value(o))
	var result={"question":"","context":"","answers":[],"topic":"Decisión","best":{}}
	if best<=0:
		result.question="No tienes captura disponible. ¿Qué haces?"
		result.topic="Apertura"
		result.context="Mesa vacía." if table.is_empty() else "Mesa: "+R.names(table)
		result.answers=[{"label":"Dejar una carta","ok":true,"why":"Juega una carta. No recibes puntos ni robas otra."},{"label":"Robar otra carta","ok":false,"why":"En Cuarenta no robas después de cada turno."},{"label":"Cobrar dos puntos","ok":false,"why":"Dejar una carta no da puntos."}]
		result.answers.shuffle()
		return result
	result.question="¿Qué carta te permite ganar más puntos y, en empate, recoger más cartas?"
	result.context="Mesa: "+R.names(table)
	if enemy and table.has(last): result.context+=" · Última rival: "+R.card_name(last)
	for m in moves:
		var opt: Dictionary=m.option
		var good=m.value==best
		var why=L.explain(m.card,opt,score,cfg)
		if not good: why+="\nExiste otra carta con mejor resultado inmediato. Intenta encontrarla."
		result.answers.append({"label":R.card_name(m.card),"ok":good,"why":why,"card":m.card,"option":opt})
		if good and result.best.is_empty():
			result.best=m
			result.topic="Caída y limpia" if opt.fall and opt.clean else "Caída" if opt.fall else "Limpia" if opt.clean else "Secuencia" if opt.take.size()>opt.base.size() else "Suma" if opt.base.size()>1 else "Igualdad"
	# Do not imply a unique strategic answer: equal scores and capture counts are all accepted.
	return result
