extends RefCounted
## The rules engine is independent from the 3D presentation.
const RANKS = ["A","2","3","4","5","6","7","J","Q","K"]
const SUITS = ["♠","♥","♣","♦"]
const SUIT_FILES = ["S","H","C","D"]
static func rank(c: int) -> int:
	return c % 10 + 1
static func card_name(c: int) -> String:
	return RANKS[rank(c)-1] + SUITS[int(c/10)]
static func card_file(c: int) -> String:
	return "res://assets/cards/" + RANKS[rank(c)-1] + SUIT_FILES[int(c/10)] + ".png"
static func names(cards: Array) -> String:
	var a = PackedStringArray()
	for c in cards:
		a.append(card_name(c))
	return " + ".join(a)
static func profile(index: int) -> Dictionary:
	if index == 3:
		return {"ronda":2,"combo":4,"carton38":true,"bonus":false,"name":"Quito 2026 · tradicional"}
	if index == 1:
		return {"ronda":4,"combo":4,"carton38":true,"bonus":true,"name":"Clásico · Pagat"}
	if index == 2:
		return {"ronda":2,"combo":2,"carton38":false,"bonus":false,"name":"Familiar · combo de 2"}
	return {"ronda":2,"combo":4,"carton38":false,"bonus":false,"name":"Academia · tu entrenamiento"}
static func sum_sets(table: Array, start: int, target: int, picked: Array, out: Array) -> void:
	if target == 0:
		if picked.size() >= 2:
			out.append(picked.duplicate())
		return
	for i in range(start, table.size()):
		var c = table[i]
		var r = rank(c)
		if r <= 7 and r <= target:
			var next = picked.duplicate()
			next.append(c)
			sum_sets(table,i+1,target-r,next,out)
static func extend_sequence(table: Array, base: Array, next_rank: int, results: Array) -> void:
	var candidates = []
	for c in table:
		if not base.has(c) and rank(c) == next_rank:
			candidates.append(c)
	if candidates.is_empty() or next_rank > 10:
		results.append(base.duplicate())
		return
	for c in candidates:
		var nxt = base.duplicate()
		nxt.append(c)
		extend_sequence(table,nxt,next_rank+1,results)
static func options(card: int, table: Array, last: int, previous_enemy: bool, score: int, cfg: Dictionary) -> Array:
	var bases = []
	for c in table:
		if rank(c) == rank(card):
			bases.append({"cards":[c],"type":"Igualdad"})
	if rank(card) <= 7:
		var sums = []
		sum_sets(table,0,rank(card),[],sums)
		for s in sums:
			bases.append({"cards":s,"type":"Suma"})
	var result = []
	for b in bases:
		var extended = []
		extend_sequence(table,b.cards,rank(card)+1,extended)
		for take in extended:
			var fall = previous_enemy and b.type == "Igualdad" and b.cards.has(last)
			var clean = take.size() == table.size()
			var pts = 2 if fall else 0
			if clean and score < 38:
				pts = int(cfg.combo) if fall else 2
			var desc = b.type
			if take.size() > b.cards.size():
				desc += " + secuencia"
			if fall:
				desc += " · CAÍDA"
			if clean:
				desc += " · LIMPIA"
			result.append({"take":take,"fall":fall,"clean":clean,"points":pts,"desc":desc,"base":b.cards})
	result.append({"take":[],"fall":false,"clean":false,"points":0,"desc":"Dejar en mesa","base":[]})
	return result
static func carton_points(count: int, other: int, nondealer: bool) -> int:
	if count < other or (count == other and not nondealer):
		return 0
	if count >= 20:
		return int(ceil((count-14)/2.0))*2
	return 2
static func ronda_rank(hand: Array) -> int:
	for r in range(1,11):
		var n = 0
		for c in hand:
			if rank(c) == r:
				n += 1
		if n == 4:
			return -r
		if n == 3:
			return r
	return 0
static func best_option(card: int, table: Array, last: int, enemy: bool, score: int, cfg: Dictionary) -> Dictionary:
	var opts = options(card,table,last,enemy,score,cfg)
	var best = opts[0]
	for o in opts:
		if o.points*12+o.take.size() > best.points*12+best.take.size():
			best = o
	return best
