extends Control
signal closed
signal cue(id: String)
const R=preload("res://src/rules.gd")
const L=preload("res://src/lesson.gd")
const T=preload("res://src/training.gd")
const M=preload("res://src/metrics.gd")
const NOIR=preload("res://src/noir.gdshader")
const GOLD=Color("e9c77d")
var root_box: VBoxContainer
var body: VBoxContainer
var scroll: ScrollContainer
var title: Label
var clock: Label
var footer: HBoxContainer
var action: Button
var hint_btn: Button
var feedback: Label
var capture: OptionButton
var table_row: HBoxContainer
var hand_row: HBoxContainer
var selected=-1
var choices: Array=[]
var pictures: Dictionary={}
var q: Dictionary={}
var profile=0
var mode="home"
var topic=0
var index=0
var target=0
var elapsed=0.0
var running=false
var hinted=false
var answered=false
var session_results: Array=[]
var review: Array=[]
var mobile=true
var living_cards=true
var first_try=true
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	var bg=ColorRect.new()
	bg.color=Color("090a0e")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin=MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in ["left","right"]: margin.add_theme_constant_override("margin_"+k,24)
	for k in ["top","bottom"]: margin.add_theme_constant_override("margin_"+k,52)
	root_box=VBoxContainer.new()
	root_box.add_theme_constant_override("separation",14)
	margin.add_child(root_box)
	var head=HBoxContainer.new()
	root_box.add_child(head)
	title=label("ACADEMIA",30,GOLD)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	head.add_child(title)
	clock=label("",20,Color("b9bdc7"))
	head.add_child(clock)
	head.add_child(button("Volver",back))
	scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	body=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",16)
	scroll.add_child(body)
	footer=HBoxContainer.new()
	root_box.add_child(footer)
	hint_btn=button("Pista",hint)
	footer.add_child(hint_btn)
	action=button("COMPROBAR",submit)
	action.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	footer.add_child(action)
func label(t: String,fs: int,color: Color=Color("e8e5df")) -> Label:
	var l=Label.new()
	l.text=t
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l
func button(t: String,cb: Callable) -> Button:
	var b=Button.new()
	b.text=t
	b.custom_minimum_size.y=58
	b.pressed.connect(cb)
	return b
func clear_body() -> void:
	for n in body.get_children():
		body.remove_child(n)
		n.queue_free()
	scroll.scroll_vertical=0
func section(t: String,detail: String,cb: Callable) -> void:
	var panel=PanelContainer.new()
	var st=StyleBoxFlat.new()
	st.bg_color=Color("15161b")
	st.border_color=Color("4c3d29")
	st.set_border_width_all(1)
	st.set_corner_radius_all(14)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: st.set_content_margin(side,16)
	panel.add_theme_stylebox_override("panel",st)
	body.add_child(panel)
	var col=VBoxContainer.new()
	col.add_theme_constant_override("separation",7)
	panel.add_child(col)
	var b=button(t,cb)
	b.add_theme_font_size_override("font_size",24)
	col.add_child(b)
	col.add_child(label(detail,20,Color("b9b7b4")))
func open_course(is_mobile: bool) -> void:
	mobile=is_mobile
	show()
	home()
func home() -> void:
	mode="home"
	running=false
	footer.hide()
	clock.text=""
	title.text="ACADEMIA"
	clear_body()
	body.add_child(label("Domina el Cuarenta",38,GOLD))
	body.add_child(label("Aprende, juega, repite. La precisión importa antes que la velocidad.",22))
	var p=OptionButton.new()
	for i in range(4): p.add_item(R.profile(i).name)
	p.select(profile)
	p.item_selected.connect(func(i: int): profile=i)
	body.add_child(p)
	section("01  ·  Curso completo","13 módulos en orden, con reglas, ejercicios y explicación de cada respuesta.",func(): begin("course",0,13))
	section("02  ·  Práctica por tema","Elige una habilidad y resuelve situaciones nuevas todas las veces que quieras.",topics)
	section("03  ·  Reto de velocidad","10 ejercicios mixtos. Mide tus decisiones sin eliminar el tiempo para aprender.",func(): begin("speed",0,10))
	section("04  ·  Repasar errores","Vuelve a intentar los ejercicios fallados de esta sesión y los últimos registrados.",review_errors)
	section("05  ·  Mi evolución","Aciertos, tiempo medio, mejor tiempo, pistas y comparación de sesiones.",dashboard)
func topics() -> void:
	mode="topics"
	clear_body()
	title.text="PRÁCTICA"
	for i in range(T.TOPICS.size()):
		section("%02d  ·  %s" % [i+1,T.TOPICS[i]],T.LESSONS[i],func(): begin("practice",i,0))
func begin(m: String,t: int,n: int) -> void:
	mode=m
	topic=t
	index=0
	target=n
	session_results=[]
	next_question()
func review_errors() -> void:
	review=[]
	var data=M.read_data()
	var list: Array=data.get("academy",[])
	for i in range(list.size()-1,-1,-1):
		var e=list[i]
		if not e.get("correct",false) and e.has("question"):
			review.append(e.question)
			if review.size()>=20: break
	if review.is_empty():
		clear_body()
		mode="topics"
		body.add_child(label("No hay errores registrados. Practica primero para crear tu repaso.",24))
		return
	begin("review",0,review.size())
func next_question() -> void:
	if target>0 and index>=target:
		results()
		return
	var t=topic
	if mode=="course": t=index
	elif mode=="speed": t=randi_range(1,T.TOPICS.size()-1)
	q=review[index].duplicate(true) if mode=="review" else T.generated(t,profile)
	render_question()
func render_question() -> void:
	clear_body()
	footer.show()
	hint_btn.show()
	hint_btn.disabled=false
	action.text="COMPROBAR"
	action.disabled=true
	selected=-1
	choices=[]
	pictures.clear()
	elapsed=0.0
	hinted=false
	answered=false
	first_try=true
	running=true
	title.text="RETO %02d/%02d" % [index+1,target] if mode=="speed" else "LECCIÓN %02d" % (int(q.topic)+1)
	body.add_child(label(T.TOPICS[int(q.topic)],34,GOLD))
	if mode!="speed": body.add_child(label(T.LESSONS[int(q.topic)],20,Color("c1bfb9")))
	body.add_child(label(R.profile(int(q.profile)).name+"  ·  Marcador %d" % int(q.score),17,Color("b9a17a")))
	body.add_child(label(q.question,25))
	if not q.table.is_empty():
		body.add_child(label("MESA / CARTAS CONOCIDAS",17,GOLD))
		table_row=HBoxContainer.new()
		table_row.alignment=BoxContainer.ALIGNMENT_CENTER
		table_row.add_theme_constant_override("separation",7)
		body.add_child(table_row)
		for c in q.table: card(table_row,int(c),false,int(c)==int(q.last))
	elif q.kind=="move": body.add_child(label("Mesa vacía",22,Color("a6b4b0")))
	if q.kind=="move":
		body.add_child(label("TU MANO",17,GOLD))
		hand_row=HBoxContainer.new()
		hand_row.alignment=BoxContainer.ALIGNMENT_CENTER
		hand_row.add_theme_constant_override("separation",7)
		body.add_child(hand_row)
		for c in q.hand: card(hand_row,int(c),true,false)
		capture=OptionButton.new()
		capture.fit_to_longest_item=false
		capture.custom_minimum_size.y=54
		capture.add_item("Selecciona una carta")
		capture.disabled=true
		body.add_child(capture)
	else:
		capture=OptionButton.new()
		capture.hide()
		body.add_child(capture)
		for v in q.options:
			body.add_child(button(str(v),func(): selected=int(v); action.disabled=false; feedback.text="Elegiste "+str(v)+"."))
	feedback=label("Elige tu respuesta.",22,Color("b8c0cb"))
	body.add_child(feedback)
func card(row: HBoxContainer,c: int,interactive: bool,last: bool) -> void:
	var col=VBoxContainer.new()
	row.add_child(col)
	var pic=TextureButton.new()
	pic.texture_normal=load(R.card_file(c))
	pic.ignore_texture_size=true
	pic.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size=Vector2(108,151) if mobile else Vector2(122,171)
	var material_card=ShaderMaterial.new()
	material_card.shader=NOIR
	material_card.set_shader_parameter("metal",Vector3(.93,.72,.32) if int(c/10)%2==1 else Vector3(.86,.89,.92))
	material_card.set_shader_parameter("figure",R.rank(c)>=8)
	material_card.set_shader_parameter("phase",float(c)*.173)
	material_card.set_shader_parameter("life",1.0 if living_cards else 0.0)
	pic.material=material_card
	pic.mouse_filter=Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	col.add_child(pic)
	var cap=label(R.card_name(c)+(" *" if last else ""),17,GOLD if last else Color("bdbfc4"))
	cap.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(cap)
	if last: pic.modulate=Color("fff0bd")
	pictures[c]={"pic":pic,"cap":cap}
	if interactive: pic.pressed.connect(func(): choose(c))
func choose(c: int) -> void:
	if answered: return
	cue.emit("select")
	selected=c
	for k in q.hand: pictures[k].cap.modulate=Color("f6d17e") if k==c else Color.WHITE
	choices=R.options(c,q.table,q.last,q.enemy,q.score,R.profile(q.profile))
	capture.clear()
	for o in choices:
		capture.add_item(o.desc+" · "+str(o.points)+" pts")
	capture.select(0)
	capture.disabled=false
	action.disabled=false
	feedback.text="Elegiste "+R.card_name(c)+". Selecciona cómo capturar."
func hint() -> void:
	if answered: return
	hinted=true
	if q.kind=="theory":
		feedback.text="PISTA · "+T.LESSONS[int(q.topic)]
		return
	for c in q.hand:
		for o in R.options(c,q.table,q.last,q.enemy,q.score,R.profile(q.profile)):
			if T.correct_move(q,c,o):
				feedback.text="PISTA · "+R.card_name(c)+"\n"+L.explain(c,o,q.score,R.profile(q.profile))
				return
func submit() -> void:
	if answered:
		index+=1
		next_question()
		return
	if selected<0: return
	var ok=false
	var explanation=""
	if q.kind=="theory":
		ok=selected==int(q.answer)
		explanation=q.explain
	else:
		if choices.is_empty(): return
		var o=choices[capture.selected]
		ok=T.correct_move(q,selected,o)
		explanation=L.explain(selected,o,q.score,R.profile(q.profile))
		if ok:
			for c in o.take: pictures[c].cap.modulate=GOLD
	var e={"topic":T.TOPICS[int(q.topic)],"seconds":elapsed,"correct":ok,"hint":hinted,"question":q.duplicate(true),"profile":q.profile}
	cue.emit("correct" if ok else "error")
	M.record("academy",e)
	session_results.append(e)
	if not ok and mode!="speed":
		first_try=false
		hinted=true
		feedback.text="Intenta otra vez.\n"+explanation+"\n"+T.LESSONS[int(q.topic)]
		return
	running=false
	answered=true
	for k in pictures:
		pictures[k].pic.disabled=true
	capture.disabled=true
	hint_btn.disabled=true
	feedback.text=("CORRECTO" if ok else "REPASA ESTA JUGADA")+"  ·  %.1f s\n" % elapsed+explanation
	if not ok: feedback.text+="\n"+T.LESSONS[int(q.topic)]
	action.text="SIGUIENTE"
func results() -> void:
	running=false
	mode="result"
	footer.hide()
	clock.text=""
	clear_body()
	body.add_child(label("Sesión completada",34,GOLD))
	metrics_block(session_results,"Tu sesión",false)
	body.add_child(button("Volver a entrenar",home))
	body.add_child(button("Mi evolución",dashboard))
func metrics_block(items: Array,heading: String,game: bool) -> void:
	var a=M.summary(items)
	body.add_child(label(heading,27,GOLD))
	body.add_child(label("%d decisiones   ·   %.1f s de media\nMejor acierto: %.1f s\n%s: %.0f%%\nSin pista y acertadas: %.0f%%" % [a.n,a.avg,a.best,"Óptimas por puntos/cartas" if game else "Aciertos",a.accuracy,a.independent],23))
	if items.size()>=6:
		var n=mini(10,int(items.size()/2))
		var first=M.summary(items.slice(0,n))
		var recent=M.summary(items.slice(items.size()-n))
		body.add_child(label("Primeras %d: %.1f s · Últimas %d: %.1f s\nAciertos: %.0f%% → %.0f%%" % [n,first.avg,n,recent.avg,first.accuracy,recent.accuracy],19,Color("b6c6bb")))
func dashboard() -> void:
	mode="dashboard"
	running=false
	footer.hide()
	clock.text=""
	clear_body()
	title.text="MI EVOLUCIÓN"
	var d=M.read_data()
	var a: Array=d.get("academy",[])
	metrics_block(a,"Academia",false)
	metrics_block(d.get("tutor",[]),"Tutor durante partidas",false)
	metrics_block(d.get("game",[]),"Partidas normales",true)
	body.add_child(label("El indicador de partidas compara puntos inmediatos y cartas capturadas, no predice todas las estrategias posibles.",19,Color("b9b7b4")))
	for name in T.TOPICS:
		var subset=[]
		for e in a:
			if e.get("topic","")==name: subset.append(e)
		if not subset.is_empty():
			var v=M.summary(subset)
			body.add_child(label("%s · %d intentos · %.0f%% · %.1f s" % [name,v.n,v.accuracy,v.avg],20))
func back() -> void:
	running=false
	if mode=="home":
		hide()
		closed.emit()
	else: home()
func _process(delta: float) -> void:
	if visible and running:
		elapsed+=minf(delta,.10)
		clock.text="%.1f s" % elapsed
