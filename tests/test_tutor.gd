extends SceneTree
const T=preload("res://src/tutor_questions.gd")
const R=preload("res://src/rules.gd")
func _initialize() -> void:
	for profile in range(4):
		for i in range(150):
			var pool=range(40)
			pool.shuffle()
			var n=randi_range(0,8)
			var table=pool.slice(0,n)
			var hand=pool.slice(n,n+5)
			var score=38 if i%4==0 else 0
			var last=int(table[-1]) if n>0 else -1
			var q=T.build(hand,table,last,n>0,score,R.profile(profile))
			var ok=false
			for a in q.answers:
				if a.ok: ok=true
				if a.has("card") and not hand.has(a.card): quit(2); return
			if not ok: quit(1); return
	print("PASS 600 tutor scenarios")
	quit(0)
