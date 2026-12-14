extends RefCounted
const R=preload("res://src/rules.gd")
const L=preload("res://src/lesson.gd")
static func move_value(o: Dictionary) -> int:
	return int(o.points)*12+o.take.size()
static func build(hand: Array,table: Array,last: int,enemy: bool,score: int,cfg: Dictionary,known: Array=[]) -> Dictionary:
	var best=-1
	var moves=[]
	for c in hand:
		var o=R.best_option(c,table,last,enemy,score,cfg)
		var visible={}
		for k in known+table+hand:
			if R.rank(k)==R.rank(c): visible[k]=true
		moves.append({"card":c,"option":o,"value":move_value(o),"unseen":4-visible.size()})
		best=maxi(best,move_value(o))
	var result={"question":"¿Qué carta jugarías primero?","context":"Mesa vacía." if table.is_empty() else "Mesa: "+R.names(table),"answers":[],"topic":"Decisión","best":{},"score":score,"cfg":cfg,"has_capture":best>0}
	if enemy and table.has(last): result.context+=" · Última rival: "+R.card_name(last)
	if best<=0: result.topic="Descarte"
	for m in moves:
		var opt: Dictionary=m.option
		var good=m.value==best
		var why=L.explain(m.card,opt,score,cfg)
		if opt.take.is_empty():
			why+="\nQuedan %d cartas de ese valor sin ver. %s" % [m.unseen,"No pueden igualar directamente esta carta." if m.unseen==0 else "Podrían estar en el mazo o en manos ajenas; no sabes con certeza si el rival tiene una."]
		if not good: why+="\nOtra carta ofrece más puntos inmediatos o, en empate, más cartas. Tu jugada sigue siendo legal."
		var reasons=[]
		if opt.take.is_empty():
			reasons.append("Sin captura")
			if m.unseen==0: reasons.append("Evita caída directa")
		else:
			reasons.append("Igualdad" if opt.base.size()==1 else "Suma")
			if opt.take.size()>opt.base.size(): reasons.append("Secuencia")
			if opt.fall: reasons.append("Caída")
			if opt.clean: reasons.append("Limpia")
			if opt.fall and opt.clean: reasons.append("Caída y limpia")
		result.answers.append({"label":R.card_name(m.card),"ok":good,"why":why,"card":m.card,"option":opt,"reasons":reasons,"unseen":m.unseen})
		if good and result.best.is_empty():
			result.best=m
			if best>0: result.topic="Caída y limpia" if opt.fall and opt.clean else "Caída" if opt.fall else "Limpia" if opt.clean else "Secuencia" if opt.take.size()>opt.base.size() else "Suma" if opt.base.size()>1 else "Igualdad"
	return result
