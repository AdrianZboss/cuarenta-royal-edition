extends Node2D
var game: Node
var bursts: Array = []
var clock = 0.0
var drag_position = Vector2.ZERO
var trails: Dictionary={}
var trail_clock=0.0
func clear_bursts() -> void:
	bursts.clear()
	trails.clear()
	queue_redraw()
func burst(pos: Vector2, color: Color, strong: bool) -> void:
	if bursts.size()>10: bursts.pop_front()
	bursts.append({"pos":pos,"color":color,"strong":strong,"age":0.0,"seed":randf()*TAU})
func _process(delta: float) -> void:
	clock+=delta
	for item in bursts: item.age+=delta
	for i in range(bursts.size()-1,-1,-1):
		if bursts[i].age>0.85: bursts.remove_at(i)
	if is_instance_valid(game):
		trail_clock+=delta
		if game.touch_dragging and game.touch_card>=0 and game.premium_fx:
			follow_card(game.touch_card,.22)
		if trail_clock>=.025:
			trail_clock=0.0
			for key in trails.keys():
				var item=trails[key]
				item.left-=delta+.015
				if item.left<=0 or not game.card_nodes.has(key):
					trails.erase(key)
					continue
				var p=game.card_nodes[key].position
				item.points.append(p)
				if item.points.size()>12: item.points.pop_front()
		queue_redraw()
func _draw() -> void:
	if not is_instance_valid(game) or not game.effects_on or not game.active or game.menu.visible: return
	var marked: Array = game.stage_marks.duplicate()
	if game.selected>=0:
		marked.append(game.selected)
		if not game.choices.is_empty(): marked.append_array(game.choices[game.choice_idx].take)
	if game.premium_fx:
		for key in trails:
			var points=trails[key].points
			for i in range(1,points.size()):
				var strength=float(i)/float(points.size())
				draw_line(points[i-1],points[i],Color(.91,.67,.28,.13*strength),19.0*strength,true)
				draw_line(points[i-1],points[i],Color(1.0,.86,.53,.58*strength),3.0*strength,true)
	var pulse=0.72+sin(clock*5.0)*0.18
	for c in marked:
		if not game.card_nodes.has(c): continue
		var n=game.card_nodes[c]
		if not is_instance_valid(n): continue
		draw_set_transform(n.position,n.rotation,n.scale)
		var tint=Color("ffe5a4") if c==game.selected or game.stage_marks.has(c) else Color("9ee0db")
		for j in range(3):
			var spread=3.0+float(j)*3.5
			var outline=Rect2(Vector2(-68,-95.2)-Vector2.ONE*spread,Vector2(136,190.4)+Vector2.ONE*spread*2.0)
			draw_rect(outline,Color(tint.r,tint.g,tint.b,pulse*(.70-float(j)*.20)),false,2.5,true)
		draw_set_transform(Vector2.ZERO)
	for item in bursts:
		var q=clampf(item.age/.85,0.0,1.0)
		var opacity=(1.0-q)*(1.0-q)
		var col: Color=item.color
		var pos: Vector2=item.pos
		var radius=lerpf(12.0,105.0 if item.strong else 57.0,q)
		draw_arc(pos,radius,0,TAU,48,Color(col.r,col.g,col.b,opacity*.8),2.5,true)
		draw_arc(pos,radius*.72,0,TAU,40,Color(col.r,col.g,col.b,opacity*.4),5.0,true)
		for j in range(20 if item.strong and game.premium_fx else 12 if item.strong else 7):
			var angle=float(j)*TAU/float(20 if item.strong and game.premium_fx else 12 if item.strong else 7)+float(item.seed)
			var direction=Vector2.from_angle(angle)
			var point=pos+direction*radius*(.8+float(j%3)*.18)
			draw_line(point,point+direction*(8.0+float(j%4)*3.0)*(1.0-q),Color(col.r,col.g,col.b,opacity),2.8,true)
			draw_circle(point,2.0+float(j%2),Color(col.r,col.g,col.b,opacity))
	if game.touch_dragging and game.touch_card>=0 and game.card_nodes.has(game.touch_card):
		var p: Vector2=game.card_nodes[game.touch_card].position
		var target=Vector2(game.mobile_w/2.0,(game.board_top+game.board_bottom-110.0)/2.0)
		if p.distance_to(target)>18.0:
			draw_dashed_line(p,target,Color(0.95,0.79,0.48,0.45),2.0,13.0,true,true)
			draw_arc(target,23.0,0,TAU,32,Color(0.95,0.79,0.48,0.65),2.0,true)

func follow_card(c: int,duration: float) -> void:
	if not is_instance_valid(game) or not game.premium_fx: return
	if trails.has(c):
		trails[c].left=maxf(trails[c].left,duration)
	else:
		trails[c]={"left":duration+.15,"points":[]}
