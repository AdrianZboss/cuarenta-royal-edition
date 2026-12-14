extends SceneTree
const Rules=preload("res://src/rules.gd")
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
	game.choices=Rules.options(4,game.table,game.last,true,0,game.cfg)
	game.choice_idx=0
	game.update_ui()
	for dims in [Vector2(720,1280),Vector2(720,1560),Vector2(720,1700)]:
		game.mobile_w=dims.x
		game.mobile_h=dims.y
		game.safe_top=70
		game.safe_bottom=16
		game.layout_mobile_zones()
		game.apply_mobile_rects()
		game.coach_text.text="Explicación extensa. ".repeat(300)
		game.refresh_preview()
		for reading_state in [false,true]:
			game.read_button.visible=reading_state
			await process_frame
			await process_frame
			var outer=game.coach_panel.get_global_rect()
			var preview=game.mobile_preview.get_global_rect()
			var action=game.mobile_action_row.get_global_rect()
			var play=game.play_button.get_global_rect()
			var footer=game.mobile_footer.get_global_rect()
			var header=game.mobile_header.get_global_rect()
			var info=game.mobile_info.get_global_rect()
			if preview.intersects(action) or action.intersects(play) or not outer.encloses(play) or outer.intersects(footer) or header.intersects(info) or footer.end.y>dims.y or outer.end.y>game.footer_top-11:
				printerr("FAIL mobile panel ",dims," ",outer," ",preview," ",action," ",play," footer ",footer," header ",header," info ",info)
				quit(1)
				return
	print("PASS compact mobile panel with long explanation across 3 screen sizes and 2 reading states")
	quit(0)
