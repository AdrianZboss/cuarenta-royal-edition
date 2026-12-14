extends PanelContainer
signal closed
signal cue(id: String)
signal prepare(card: int,option: Dictionary)
const M=preload("res://src/metrics.gd")
const GOLD=Color("e9c77d")
var box: VBoxContainer
var header_row: HBoxContainer
var content_scroll: ScrollContainer
var heading: Label
var body: VBoxContainer
var feedback: Label
var choices: GridContainer
var bottom: HBoxContainer
var close_btn: Button
var ready_btn: Button
var timer_label: Label
var q: Dictionary={}
var profile=0
var elapsed=0.0
var running=false
var answered=false
var had_error=false
var selected_answer: Dictionary={}
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	clip_contents=true
	var st=StyleBoxFlat.new()
	st.bg_color=Color("111218")
	st.border_color=Color("9e7946")
	st.set_border_width_all(1)
	st.set_corner_radius_all(14)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: st.set_content_margin(side,12)
	add_theme_stylebox_override("panel",st)
	box=VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	add_child(box)
	header_row=HBoxContainer.new()
	header_row.add_theme_constant_override("separation",8)
	header_row.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	header_row.custom_minimum_size.y=42
	box.add_child(header_row)
	heading=label("TUTOR",19,GOLD)
	heading.autowrap_mode=TextServer.AUTOWRAP_OFF
	heading.clip_text=true
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	header_row.add_child(heading)
	timer_label=label("0.0 s",18,Color("a8b2c0"))
	timer_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	timer_label.clip_text=true
	timer_label.custom_minimum_size=Vector2(104,38)
	timer_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	timer_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	header_row.add_child(timer_label)
	close_btn=button("Omitir",close_tutor)
	close_btn.custom_minimum_size=Vector2(96,40)
	close_btn.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	header_row.add_child(close_btn)
	content_scroll=ScrollContainer.new()
	content_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	content_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content_scroll.clip_contents=true
	box.add_child(content_scroll)
	body=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",5)
	content_scroll.add_child(body)
	bottom=HBoxContainer.new()
	box.add_child(bottom)
	ready_btn=button("CONTINUAR",continue_tutor)
	ready_btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bottom.add_child(ready_btn)
func label(t: String,fs: int,color: Color=Color("e9e5dd")) -> Label:
	var l=Label.new()
	l.text=t
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l
func button(t: String,cb: Callable) -> Button:
	var b=Button.new()
	b.text=t
	b.add_theme_font_size_override("font_size",18)
	b.custom_minimum_size.y=42
	b.clip_text=true
	b.pressed.connect(cb)
	return b
func clear_body() -> void:
	for n in body.get_children():
		body.remove_child(n)
		n.queue_free()
func open_question(data: Dictionary,p: int) -> void:
	q=data
	profile=p
	elapsed=0.0
	running=true
	answered=false
	had_error=false
	selected_answer={}
	heading.text="TUTOR · TU DECISIÓN"
	timer_label.text="0.0 s"
	close_btn.text="Omitir"
	bottom.hide()
	clear_body()
	body.add_child(label(q.question,21))
	body.add_child(label(q.context,16,Color("b4b4b8")))
	choices=GridContainer.new()
	choices.columns=2 if q.answers.size()==3 and str(q.answers[0].label).length()>7 else 3
	choices.add_theme_constant_override("h_separation",5)
	choices.add_theme_constant_override("v_separation",5)
	body.add_child(choices)
	for a in q.answers:
		var b=button(a.label,func(): respond(a))
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		choices.add_child(b)
	feedback=label("",19)
	body.add_child(feedback)
	content_scroll.scroll_vertical=0
	show()
func respond(a: Dictionary) -> void:
	if answered: return
	cue.emit("correct" if a.ok else "error")
	M.record("tutor",{"topic":q.topic,"seconds":elapsed,"correct":a.ok,"hint":had_error,"profile":profile})
	feedback.text=("¡Correcto! " if a.ok else "Todavía no. ")+a.why
	feedback.add_theme_color_override("font_color",Color("e9d6a2") if a.ok else Color("e5b9a0"))
	if not a.ok:
		had_error=true
		content_scroll.set_deferred("scroll_vertical",9999)
		return
	answered=true
	running=false
	selected_answer=a
	heading.text="TUTOR · CORRECTO"
	for b in choices.get_children(): b.disabled=true
	ready_btn.text="PREPARAR CARTA" if a.has("card") else "CONTINUAR"
	bottom.show()
	var sc=body.get_parent()
	sc.set_deferred("scroll_vertical",9999)
func open_explanation(message: String) -> void:
	q={}
	running=false
	selected_answer={}
	heading.text="TUTOR · ANÁLISIS"
	timer_label.text="—"
	close_btn.text="Cerrar"
	clear_body()
	body.add_child(label(message,20))
	ready_btn.text="CONTINUAR"
	bottom.show()
	content_scroll.scroll_vertical=0
	show()
func continue_tutor() -> void:
	if selected_answer.has("card"):
		var a=selected_answer
		close_tutor()
		prepare.emit(int(a.card),a.option)
	else: close_tutor()
func close_tutor() -> void:
	running=false
	hide()
	closed.emit()
func _process(delta: float) -> void:
	if visible and running:
		elapsed+=minf(delta,.10)
		timer_label.text="%.1f s" % minf(elapsed,9999.9)
