extends SceneTree
const Tutor=preload("res://src/tutor_panel.gd")
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var panel=Tutor.new()
	root.add_child(panel)
	for dims in [Vector2(696,280),Vector2(600,260),Vector2(480,240)]:
		panel.size=dims
		panel.open_question({"question":"¿Qué carta te permite ganar más puntos y recoger más cartas?","context":"Mesa: 7♦ · Última rival: 7♦","answers":[{"label":"3♥","ok":false},{"label":"4♣","ok":false},{"label":"5♠","ok":false},{"label":"7♣","ok":true},{"label":"K♥","ok":false}]},0)
		panel.timer_label.text="9999.9 s"
		await process_frame
		await process_frame
		var a=panel.timer_label.get_global_rect()
		var b=panel.close_btn.get_global_rect()
		var h=panel.header_row.get_global_rect()
		if a.intersects(b) or a.size.x<100 or h.size.y>65 or panel.size.y>dims.y+1 or b.end.x>panel.get_global_rect().end.x:
			printerr("FAIL tutor layout ",dims," timer ",a," close ",b," header ",h," panel ",panel.size)
			quit(1)
			return
	print("PASS tutor layout 3 viewport sizes")
	quit(0)
