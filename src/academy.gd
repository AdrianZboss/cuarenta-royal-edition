extends Control
signal closed
const R=preload("res://src/rules.gd")
const L=preload("res://src/lesson.gd")
const NOIR=preload("res://src/noir.gdshader")
const GOLD=Color("e9c77d")
const LESSONS=[
	{"title":"01 · Tu primera carta","body":"Recibes cinco cartas. En cada turno juegas UNA. Si no puedes capturar, dejas la carta en la mesa. No robas otra carta.","table":[],"hand":[0,7,24],"last":-1,"answer":-1,"question":"La mesa está vacía. Elige cualquier carta.","tip":"Cualquiera es válida; una figura puede conservar tus cartas numéricas para sumas."},
	{"title":"02 · Igualdad","body":"Una carta captura otra del MISMO valor, sin importar el palo. Si queda otra carta en mesa y no es la última rival, no ganas puntos inmediatos.","table":[14,19],"hand":[4,6,0],"last":-1,"answer":4,"question":"¿Con qué carta recoges el cinco de la mesa?","tip":"Busca el 5. El palo no importa."},
	{"title":"03 · Suma","body":"Puedes recoger dos o más cartas numéricas que sumen el valor de tu carta. El as vale 1. Las figuras no se suman.","table":[1,12,19],"hand":[24,7,0],"last":12,"answer":24,"question":"¿Qué carta vale 2 + 3?","tip":"2 + 3 = 5. La K permanece en la mesa."},
	{"title":"04 · Secuencia","body":"Primero captura por igualdad o suma. Después puedes recoger valores consecutivos sin saltos: 1, 2, 3, 4, 5, 6, 7, J, Q, K.","table":[13,24,35,19],"hand":[3,8,0],"last":-1,"answer":3,"question":"¿Qué carta recoge 4, 5 y 6?","tip":"Empieza con 4; el 5 y 6 se encadenan. No puedes saltar hasta K."},
	{"title":"05 · Caída","body":"Si igualas la carta que el rival acaba de lanzar, ganas 2 puntos. Tiene que ser la última jugada rival del mismo reparto.","table":[19,14],"hand":[4,0,6],"last":14,"answer":4,"question":"El rival acaba de lanzar 5♥. Haz una caída.","tip":"Juega otro 5. Recoges el cinco, pero queda la K: no hay limpia."},
	{"title":"06 · Limpia","body":"Una captura que deja la mesa completamente vacía se llama limpia. En Academia suma 2 puntos, salvo las restricciones al llegar a 38.","table":[1,12],"hand":[24,7,0],"last":12,"answer":24,"question":"Vacía la mesa sin hacer caída.","tip":"Con 5 recoges 2 + 3. No igualaste la última carta rival; solo limpia."},
	{"title":"07 · Caída y limpia","body":"Si igualas la última carta rival y además vacías la mesa, juntas las dos acciones. En Academia se suman 4 puntos; algunos reglamentos familiares dan 2.","table":[14],"hand":[4,0,7],"last":14,"answer":4,"question":"Haz caída y limpia en una sola jugada.","tip":"El 5♠ iguala el último 5♥ y no queda ninguna carta."},
	{"title":"08 · Cartón y ronda","body":"Las cartas capturadas se guardan para el cartón; no son puntos inmediatos. Con 20 cartas, el cartón vale 6 puntos; 28 dan 14. Tres cartas iguales al repartir cinco forman ronda. Los puntos dependen del reglamento. En Academia, a 38 necesitas una caída.","table":[13,19],"hand":[3,8,0],"last":13,"answer":3,"question":"Practica otra caída para terminar.","tip":"Iguala el 4 recién lanzado. El marcador suma 2; guarda las cartas para el cartón."}
]
var lesson=0
var points=0
var mobile=true
var root_box: VBoxContainer
var table_row: HBoxContainer
var hand_row: HBoxContainer
var feedback: Label
var action: Button
var header: Label
var progress: ProgressBar
var selected=-1
var done=false
var cards: Dictionary={}
var current: Dictionary
var session=0
var content_scroll: ScrollContainer
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	var dim=ColorRect.new()
	dim.color=Color(0.025,0.027,0.04,.98)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin=MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,24)
	root_box=VBoxContainer.new()
	root_box.add_theme_constant_override("separation",10)
	margin.add_child(root_box)
	var top=HBoxContainer.new()
	root_box.add_child(top)
	header=label("ACADEMIA",25,GOLD)
	header.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(header)
	top.add_child(btn("Cerrar",func(): session+=1; hide(); closed.emit()))
	progress=ProgressBar.new()
	progress.max_value=LESSONS.size()
	progress.show_percentage=false
	progress.custom_minimum_size.y=10
	root_box.add_child(progress)
	content_scroll=ScrollContainer.new()
	content_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	content_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	root_box.add_child(content_scroll)
	var center=VBoxContainer.new()
	center.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation",14)
	content_scroll.add_child(center)
	var desc=label("",23)
	desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	desc.name="Description"
	center.add_child(desc)
	center.add_child(label("MESA",19,GOLD))
	table_row=HBoxContainer.new()
	table_row.alignment=BoxContainer.ALIGNMENT_CENTER
	table_row.add_theme_constant_override("separation",12)
	center.add_child(table_row)
	var question=label("",25,GOLD)
	question.name="Question"
	question.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	center.add_child(question)
	center.add_child(label("TU MANO · TOCA UNA CARTA",19,GOLD))
	hand_row=HBoxContainer.new()
	hand_row.alignment=BoxContainer.ALIGNMENT_CENTER
	hand_row.add_theme_constant_override("separation",12)
	center.add_child(hand_row)
	feedback=label("",22)
	feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	center.add_child(feedback)
	var nav=HBoxContainer.new()
	root_box.add_child(nav)
	var retry=btn("Repetir",repeat_lesson)
	nav.add_child(retry)
	action=btn("COMPROBAR",submit)
	action.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	nav.add_child(action)
func label(t: String,fs: int,color: Color=Color("ece8df")) -> Label:
	var l=Label.new()
	l.text=t
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",color)
	return l
func btn(t: String,callback: Callable) -> Button:
	var b=Button.new()
	b.text=t
	b.custom_minimum_size.y=58
	b.pressed.connect(callback)
	return b
func empty(row: Node) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
func open_course(is_mobile: bool) -> void:
	mobile=is_mobile
	lesson=0
	points=0
	show()
	load_lesson()
func repeat_lesson() -> void:
	if done: points=maxi(0,points-int(current.get("earned",0)))
	load_lesson()
func load_lesson() -> void:
	session+=1
	current=LESSONS[lesson].duplicate(true)
	selected=-1
	done=false
	cards.clear()
	header.text="ACADEMIA  %d / %d" % [lesson+1,LESSONS.size()]
	progress.value=lesson
	var center=table_row.get_parent()
	center.get_node("Description").text=current.title+"\n"+current.body
	center.get_node("Question").text=current.question
	empty(table_row)
	empty(hand_row)
	if current.table.is_empty():
		var empty_label=label("Mesa vacía",23)
		empty_label.custom_minimum_size.y=160
		table_row.add_child(empty_label)
	for c in current.table: add_card(table_row,c,false,c==current.last)
	for c in current.hand: add_card(hand_row,c,true,false)
	feedback.text="Puntos de práctica: %d\nSelecciona una carta y pulsa Comprobar." % points
	feedback.modulate=Color.WHITE
	action.text="COMPROBAR JUGADA"
	action.disabled=true
	content_scroll.scroll_vertical=0
func add_card(row: HBoxContainer,c: int,tappable: bool,last_card: bool) -> void:
	var box=VBoxContainer.new()
	box.add_theme_constant_override("separation",3)
	row.add_child(box)
	var frame=PanelContainer.new()
	var border=StyleBoxFlat.new()
	border.bg_color=Color("0b0c10")
	border.border_color=GOLD if last_card else Color("33343c")
	border.set_border_width_all(2)
	border.set_corner_radius_all(7)
	frame.add_theme_stylebox_override("panel",border)
	box.add_child(frame)
	var pic=TextureButton.new()
	pic.texture_normal=load(R.card_file(c))
	pic.ignore_texture_size=true
	pic.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size=Vector2(122,171) if mobile else Vector2(112,157)
	pic.disabled=not tappable
	pic.mouse_filter=Control.MOUSE_FILTER_STOP if tappable else Control.MOUSE_FILTER_IGNORE
	var mat=ShaderMaterial.new()
	mat.shader=NOIR
	mat.set_shader_parameter("metal",Vector3(.93,.72,.32) if int(c/10)%2==1 else Vector3(.86,.89,.92))
	pic.material=mat
	frame.add_child(pic)
	var cap=label(("Última rival" if last_card else R.card_name(c)),17,GOLD if last_card else Color("dedee4"))
	cap.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(cap)
	cards[c]={"frame":frame,"border":border,"pic":pic,"box":box}
	if tappable: pic.pressed.connect(func(): choose(c))
func choose(c: int) -> void:
	if done: return
	selected=c
	action.disabled=false
	for k in current.hand:
		var edge: StyleBoxFlat=cards[k].border
		edge.border_color=GOLD if k==c else Color("33343c")
		edge.set_border_width_all(3 if k==c else 2)
	feedback.text="Elegiste "+R.card_name(c)+". Comprueba la jugada."
	feedback.modulate=Color.WHITE
func submit() -> void:
	if done:
		if lesson+1>=LESSONS.size():
			hide()
			closed.emit()
			return
		lesson+=1
		load_lesson()
		return
	if selected<0: return
	var opt=R.best_option(selected,current.table,current.last,current.last>=0,0,R.profile(0))
	if current.answer>=0 and selected!=current.answer:
		feedback.text="Todavía no. "+L.explain(selected,opt,0,R.profile(0))+"\nPista: "+current.tip+"\nPrueba otra carta."
		feedback.modulate=Color("f1c2a4")
		return
	done=true
	current.earned=opt.points
	points+=int(opt.points)
	for c in current.hand: cards[c].pic.disabled=true
	for c in opt.take:
		cards[c].border.border_color=Color("ffe5a4")
		cards[c].border.set_border_width_all(4)
		var pulse=create_tween()
		var pic: TextureButton=cards[c].pic
		pic.pivot_offset=pic.size/2.0
		pulse.tween_property(pic,"scale",Vector2.ONE*1.07,.18)
		pulse.tween_property(pic,"scale",Vector2.ONE,.25)
	var chosen=cards[selected].pic
	chosen.pivot_offset=chosen.size/2.0
	var anim=create_tween()
	anim.tween_property(chosen,"scale",Vector2.ONE*1.08,.18)
	anim.tween_property(chosen,"scale",Vector2.ONE,.25)
	feedback.modulate=Color("e4d7a3")
	feedback.text="¡CORRECTO!\n"+L.explain(selected,opt,0,R.profile(0))+"\n"+current.tip+"\nPuntos de práctica: %d" % points
	progress.value=lesson+1
	action.text="TERMINAR ACADEMIA" if lesson+1>=LESSONS.size() else "SIGUIENTE LECCIÓN"
