extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.active=true
	game.turn=0
	game.busy=false
	game.menu.hide()
	game.hands=[[0,4,6,8,9],[10,11,12,13,14]]
	game.table=[24,35]
	game.last=24
	game.last_player=1
	game.selected=4
	game.choices=game.Rules.options(4,game.table,game.last,true,0,game.cfg)
	game.choice_idx=0
	game.update_ui()
	for dims in [Vector2(696,264),Vector2(696,322)]:
		game.coach_panel.size=dims
		game.coach_text.text="Explicación extensa. ".repeat(300)
		game.refresh_preview()
		await process_frame
		await process_frame
		var outer=game.coach_panel.get_global_rect()
		var preview=game.mobile_preview.get_global_rect()
		var action=game.mobile_action_row.get_global_rect()
		var play=game.play_button.get_global_rect()
		if preview.intersects(action) or action.intersects(play) or not outer.encloses(play) or game.coach_panel.size.y>dims.y+1:
			printerr("FAIL mobile panel ",dims," ",outer," ",preview," ",action," ",play)
			quit(1)
			return
	print("PASS compact mobile panel with long explanation")
	quit(0)
