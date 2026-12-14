extends Control
signal closed
const GOLD=Color("e9c77d")
const NOIR=preload("res://src/noir.gdshader")
var elapsed=0.0
var intro=false
var finished=false
var shell: VBoxContainer
var journal_list: VBoxContainer
var records: Array=[]
var current: Array=[]
var mode=0
var summary: Label
var filter_button: Button
var detail: Label
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
func label(t: String,fs: int,color: Color=Color("ebe6db")) -> Label:
	var l=Label.new()
	l.text=t
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l
func button(t: String,cb: Callable) -> Button:
	var b=Button.new()
	b.text=t
	b.custom_minimum_size.y=54
	b.pressed.connect(cb)
	return b
func panel_style(fill: Color=Color("191a20")) -> StyleBoxFlat:
	var st=StyleBoxFlat.new()
	st.bg_color=fill
	st.border_color=Color("685538")
	st.set_border_width_all(1)
	st.set_corner_radius_all(12)
	st.content_margin_left=18
	st.content_margin_right=18
	st.content_margin_top=14
	st.content_margin_bottom=14
	return st
func setup() -> void:
	var bg=ColorRect.new()
	bg.color=Color("090a0e")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin=MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,28)
	for side in ["top","bottom"]: margin.add_theme_constant_override("margin_"+side,65)
	shell=VBoxContainer.new()
	shell.add_theme_constant_override("separation",14)
	margin.add_child(shell)
func play_intro(mobile: bool) -> void:
	intro=true
	setup()
	shell.alignment=BoxContainer.ALIGNMENT_CENTER
	var over=label("Q U I T O   •   E C U A D O R",19,GOLD)
	over.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	shell.add_child(over)
	var hand=HBoxContainer.new()
	hand.alignment=BoxContainer.ALIGNMENT_CENTER
	hand.add_theme_constant_override("separation",16)
	shell.add_child(hand)
	var i=0
	for path in ["KS","AH","QD"]:
		var card=TextureRect.new()
		card.texture=load("res://assets/cards/"+path+".png")
		card.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		card.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.custom_minimum_size=Vector2(145,204) if mobile else Vector2(175,245)
		var mat=ShaderMaterial.new()
		mat.shader=NOIR
		mat.set_shader_parameter("metal",Vector3(.93,.72,.32) if i>0 else Vector3(.86,.89,.92))
		mat.set_shader_parameter("figure",i!=1)
		mat.set_shader_parameter("phase",float(i)*.29)
		card.material=mat
		hand.add_child(card)
		card.modulate.a=0.0
		card.scale=Vector2(.65,.65)
		var t=create_tween().set_parallel(true)
		t.tween_property(card,"modulate:a",1.0,.7).set_delay(.17*float(i))
		t.tween_property(card,"scale",Vector2.ONE,.85).set_delay(.17*float(i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i+=1
	var title=label("CUARENTA",62,GOLD)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	shell.add_child(title)
	var subtitle=label("R O Y A L   E D I T I O N\nQuito Noir · Salon privé",24)
	subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	shell.add_child(subtitle)
	var enter=button("ENTRAR AL SALÓN",close)
	shell.add_child(enter)
	title.modulate.a=0
	subtitle.modulate.a=0
	var tween=create_tween().set_parallel(true)
	tween.tween_property(title,"modulate:a",1.0,.85).set_delay(.55)
	tween.tween_property(subtitle,"modulate:a",1.0,.85).set_delay(.8)
	get_tree().create_timer(3.6).timeout.connect(close)
func close() -> void:
	if finished: return
	finished=true
	hide()
	closed.emit()
	queue_free()
func show_journal(log: Array,archive: Array,stats: Dictionary,scores: Array,mobile: bool) -> void:
	setup()
	current=log
	records=archive
	var top=HBoxContainer.new()
	shell.add_child(top)
	var title=label("DIARIO DEL SALÓN",29,GOLD)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(button("Cerrar",close))
	var summary_panel=PanelContainer.new()
	summary_panel.add_theme_stylebox_override("panel",panel_style())
	shell.add_child(summary_panel)
	var col=VBoxContainer.new()
	summary_panel.add_child(col)
	var wins=int(stats.get("wins",0))
	var played=int(stats.get("played",0))
	col.add_child(label("%d PARTIDAS     ·     %d VICTORIAS" % [played,wins],24,GOLD))
	col.add_child(label("Efectividad %.0f%%   |   Marcador actual %02d : %02d" % [100.0*float(wins)/maxi(1,played),int(scores[0]),int(scores[1])],20))
	var nav=HBoxContainer.new()
	shell.add_child(nav)
	for i in range(3):
		var b=button(["Mesa actual","Partidas","Puntuaciones"][i],func(): mode=i; render_journal())
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size",18)
		nav.add_child(b)
	detail=label("",18,Color("bba77f"))
	shell.add_child(detail)
	var scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	shell.add_child(scroll)
	journal_list=VBoxContainer.new()
	journal_list.add_theme_constant_override("separation",10)
	journal_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(journal_list)
	render_journal()
func clear_list() -> void:
	for child in journal_list.get_children():
		journal_list.remove_child(child)
		child.queue_free()
func entry(title: String,body: String) -> void:
	var panel=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",panel_style())
	journal_list.add_child(panel)
	var col=VBoxContainer.new()
	col.add_theme_constant_override("separation",5)
	panel.add_child(col)
	col.add_child(label(title,19,GOLD))
	if not body.is_empty(): col.add_child(label(body,21))
func render_journal() -> void:
	clear_list()
	if mode==1:
		detail.text="Últimas 50 partidas completadas · toca para ver el detalle."
		if records.is_empty(): entry("Aún no hay partidas archivadas","Las nuevas partidas terminadas se guardarán aquí. Tus estadísticas previas se conservan.")
		for rec in records:
			var points=rec.get("scores",[0,0])
			var title=("%s  %02d : %02d" % ["VICTORIA" if rec.get("won",false) else "DERROTA",int(points[0]),int(points[1])])
			var b=button(title+"   ›",func(): show_record(rec))
			journal_list.add_child(b)
			journal_list.add_child(label(str(rec.get("date",""))+" · "+str(rec.get("mode",""))+" · "+str(rec.get("difficulty","")),17,Color("bba77f")))
	else:
		detail.text="Jugadas recientes primero." if mode==0 else "Solo anotaciones que cambiaron el marcador."
		var shown=0
		for i in range(current.size()-1,-1,-1):
			var line=str(current[i])
			if mode==2 and (not line.contains("+") or line.contains("+0")): continue
			entry("%03d  ·  %s" % [i+1,"PUNTOS" if line.contains("+") and not line.contains("+0") else "MESA"],line)
			shown+=1
		if shown==0: entry("Sin movimientos","Comienza una partida para llenar el diario.")
func show_record(rec: Dictionary) -> void:
	clear_list()
	detail.text="Detalle de partida · "+str(rec.get("profile",""))
	journal_list.add_child(button("‹ Volver a partidas",render_journal))
	var log=rec.get("history",[])
	for i in range(log.size()-1,-1,-1):
		entry("JUGADA %03d" % [i+1],str(log[i]))
