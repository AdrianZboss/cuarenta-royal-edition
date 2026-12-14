extends SceneTree
const T=preload("res://src/training.gd")
const R=preload("res://src/rules.gd")
func _initialize() -> void:
	for p in range(4):
		for t in range(T.TOPICS.size()):
			for i in range(12):
				var q=T.generated(t,p)
				if q.kind=="theory":
					if not q.options.has(q.answer): quit(1); return
				else:
					var ok=false
					var seen=[]
					for c in q.table+q.hand:
						if seen.has(c): quit(2); return
						seen.append(c)
					for c in q.hand:
						for o in R.options(c,q.table,q.last,q.enemy,q.score,R.profile(p)):
							if T.correct_move(q,c,o): ok=true
					if not ok: print("FAIL topic ",t," profile ",p); quit(3); return
	print("PASS 624 generated exercises")
	quit(0)
