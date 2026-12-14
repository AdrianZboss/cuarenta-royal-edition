extends RefCounted
const R=preload("res://src/rules.gd")
const L=preload("res://src/lesson.gd")
const TOPICS=["Primer turno","Igualdad","Suma","Secuencia","Caída","Limpia","Caída y limpia","38 que no juega","Ronda","Cartón","Variantes","Memoria","Estrategia"]
const LESSONS=[
"Juega una carta por turno. Si no puedes capturar, queda en la mesa. Cada reparto tiene cinco cartas por jugador.",
"El mismo valor captura, sin importar el palo. No toda igualdad es caída.",
"El as vale 1. Dos o más cartas numéricas pueden sumar el valor de tu carta. J, Q y K no se suman.",
"Después de igualar o sumar, recoge valores consecutivos sin saltos: A, 2, 3, 4, 5, 6, 7, J, Q, K.",
"Iguala la última carta de un rival en el mismo reparto. Vale 2 puntos.",
"Una captura que deja la mesa vacía suma 2 puntos, salvo la restricción a 38.",
"Caída y limpia juntas valen 4 en Academia, 2 en Familiar. Comprueba tu reglamento.",
"En Academia, a 38 solo ganas con caída. Clásico y Quito también admiten cartón.",
"Tres cartas iguales en el reparto forman ronda; cuatro iguales tienen tratamiento diferente según perfil.",
"20 cartas capturadas dan 6 puntos, más 1 por cada adicional, redondeado al par superior. La mayoría inferior a 20 vale 2 en los perfiles del juego.",
"Los cuatro perfiles del juego cambian ronda, combo y cartón a 38. No todos los hogares usan las mismas reglas.",
"Hay cuatro cartas de cada valor. Cuenta las visibles para estimar el riesgo; no adivines la mano rival.",
"Prioriza puntos y capturas cuando sea posible. El mejor movimiento estratégico puede depender de cartas aún desconocidas."
]
static func move_value(o: Dictionary) -> int:
	return int(o.points)*12+o.take.size()
static func matches(o: Dictionary,topic: int) -> bool:
	match topic:
		1: return o.base.size()==1 and not o.fall and not o.clean and o.take.size()==1
		2: return o.base.size()>1
		3: return not o.base.is_empty() and o.take.size()>o.base.size()
		4: return o.fall and not o.clean
		5: return o.clean and not o.fall
		6: return o.fall and o.clean
		7: return o.fall and o.points==2
		_: return false
static func generated(topic: int,profile: int) -> Dictionary:
	var cfg=R.profile(profile)
	if topic>=8 and topic<=11: return theory(topic,profile)
	var score=38 if topic==7 else 0
	var table: Array=[]
	var hand: Array=[]
	var last=-1
	var enemy=false
	if topic==0:
		hand=range(40)
		hand.shuffle()
		hand=hand.slice(0,5)
	else:
		for attempt in range(220):
			var pool=range(40)
			pool.shuffle()
			var n=randi_range(1,5)
			table=pool.slice(0,n)
			hand=pool.slice(n,n+5)
			enemy=topic in [4,6,7,12]
			last=int(table[-1]) if enemy else -1
			var found=false
			for c in hand:
				for o in R.options(c,table,last,enemy,score,cfg):
					if matches(o,topic) or (topic==12 and not o.take.is_empty()): found=true
			if found: break
			if attempt==219:
				match topic:
					1: table=[14,19]; hand=[4,6,0,27,38]
					2: table=[1,12,19]; hand=[24,7,0,16,38]
					3: table=[13,24,35,19]; hand=[3,8,0,17,26]
					4: table=[19,14]; hand=[4,0,6,27,38]
					5: table=[1,12]; hand=[24,7,0,16,38]
					6,7: table=[14]; hand=[4,0,7,26,38]
					_: table=[14,19]; hand=[4,6,0,27,38]
				if topic in [4,6,7]: last=14; enemy=true
				elif topic==12: last=int(table[-1]); enemy=true
				else: last=-1; enemy=false
	var question=["Elige una carta para abrir la mesa.","Captura por igualdad, sin caída ni limpia.","Captura usando una suma.","Encuentra una captura con secuencia.","Haz una caída sin limpiar toda la mesa.","Haz una limpia sin caída.","Combina caída y limpia.","Estás a 38: busca una caída para ganar."][topic] if topic<8 else "Elige la jugada que más puntos y después más cartas obtiene."
	return {"topic":topic,"profile":profile,"score":score,"table":table,"hand":hand,"last":last,"enemy":enemy,"question":question,"kind":"move"}
static func correct_move(q: Dictionary,c: int,o: Dictionary) -> bool:
	var topic=int(q.topic)
	if topic==0: return o.take.is_empty()
	if topic==12:
		var best=-1
		for k in q.hand:
			for opt in R.options(k,q.table,q.last,q.enemy,q.score,R.profile(q.profile)): best=maxi(best,move_value(opt))
		return move_value(o)==best
	return matches(o,topic)
static func theory(topic: int,profile: int) -> Dictionary:
	var cfg=R.profile(profile)
	var q=""
	var answer=0
	var explain=""
	var cards: Array=[]
	match topic:
		8:
			var r=randi_range(0,9)
			cards=[r,r+10,r+20,(r+1)%10+30,(r+2)%10]
			q="Acabas de recibir estas cinco cartas. ¿Cuántos puntos da la ronda antes de 30?"
			answer=int(cfg.ronda)
			explain="Tres cartas de igual valor forman ronda. En este perfil vale %d." % answer
		9:
			var n=randi_range(20,32)
			q="Capturaste %d cartas y ganaste el cartón. ¿Cuántos puntos recibes?" % n
			answer=R.carton_points(n,40-n,true)
			explain=L.carton(n,answer,0,cfg)
		10:
			if randi()%2==0:
				q="Con menos de 38 puntos, ¿cuánto vale una caída y limpia en este perfil?"
				answer=int(cfg.combo)
				explain="Este reglamento concede %d por el combo." % answer
			else:
				q="A 38, ¿cuántos puntos aporta una limpia sin caída?"
				answer=0
				explain="Una limpia sola no aporta puntos a 38. El cartón depende del perfil."
		11:
			var rank=randi_range(0,9)
			var n=randi_range(1,4)
			for i in range(n): cards.append(rank+10*i)
			q="Estas cartas del mismo valor ya son conocidas. ¿Cuántas de ese valor siguen sin verse?"
			answer=4-n
			explain="Hay cuatro por valor. 4 menos %d = %d desconocidas; pueden estar en el mazo o en manos ajenas." % [n,answer]
	var options=[answer]
	for v in [0,2,4,6,8,10,12,14,16,18,1,3,5,7,20]:
		if not options.has(v) and options.size()<4: options.append(v)
	if topic==9:
		options=[answer,maxi(0,answer-2),answer+2,answer+4]
	options.shuffle()
	return {"kind":"theory","topic":topic,"profile":profile,"question":q,"answer":answer,"options":options,"explain":explain,"table":cards,"hand":[],"last":-1,"score":0,"enemy":false}
