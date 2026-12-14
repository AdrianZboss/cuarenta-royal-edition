extends Node2D
const Rules = preload("res://src/rules.gd")
const Lesson = preload("res://src/lesson.gd")
const GOLD = Color("e9c77d")
const VERSION = "0.4.0"
const NOIR = preload("res://src/noir.gdshader")
var portrait = false
var sayings = 1
var vibration = true
var settings_panel: PanelContainer
var updater: HTTPRequest
var update_link = ""
var update_button: Button
var update_status: Label
var volume_slider: HSlider
var table_comment = ""
const INK = Color("e9e3d1")
const SAVE = "user://royal_save.json"
var cfg = Rules.profile(0)
var profile_id = 0
var level = 2
var seats = 2
var open_hands = false
var coach_on = true
var sound_on = true
var deck: Array = []
var hands: Array = []
var table: Array = []
var piles: Array = [[],[]]
var scores: Array = [0,0]
var dealer = 1
var turn = 0
var last = -1
var last_player = -1
var rounds: Array = []
var deal_number = 0
var hand_number = 0
var winner = -1
var history: Array = []
var pending_bonus: Array = []
var selected = -1
var choices: Array = []
var choice_idx = 0
var busy = false
var active = false
var generation = 0
var stats = {"played":0,"wins":0}
var card_nodes: Dictionary = {}
var card_tweens: Dictionary = {}
var card_textures: Dictionary = {}
var card_root: Node2D
const CARD_SIZE = Vector2(136,190.4)
var ui: Control
var title_text: Label
var score_text: Label
var status_text: Label
var turn_text: Label
var coach_text: Label
var log_text: RichTextLabel
var options_box: BoxContainer
var play_button: Button
var coach_panel: PanelContainer
var menu: PanelContainer
var menu_mode: OptionButton
var menu_difficulty: OptionButton
var menu_profile: OptionButton
var menu_visible: CheckButton
var resume_button: Button
var audio: AudioStreamPlayer
var sound_cache: Dictionary = {}
var fx: Label
var victory: PanelContainer
var victory_text: Label
var rules_panel: PanelContainer
# The pacing mode is independent of the rendering frame rate.
const PACES = ["Academia", "Cinemático", "Competitivo"]
var pace = 0
var fps_limit = 60
var pace_button: Button
var fps_button: Button
var stage_title = ""
var stage_detail = ""
var stage_actor = ""
var stage_marks: Array = []
var fx_tween: Tween
var read_button: Button
var reading = false
var reading_paused = false
var names = ["TÚ","RIVAL","ALIADO","RIVAL II"]

func _ready() -> void:
	portrait = OS.has_feature("mobile")
	if portrait:
		get_window().content_scale_size = Vector2i(720,1280)
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	else:
		get_window().min_size = Vector2i(1024,600)
	load_preferences()
	Engine.max_fps = fps_limit
	make_world()
	make_ui()
	load_stats()
	show_menu()
	check_update.call_deferred()

func make_world() -> void:
	var dimensions = Vector2(720,1280) if portrait else Vector2(1600,900)
	var base = ColorRect.new()
	base.color = Color("101116")
	base.size = dimensions
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	var table_panel = Panel.new()
	table_panel.position = Vector2(18,160) if portrait else Vector2(280,112)
	table_panel.size = Vector2(684,780) if portrait else Vector2(1040,700)
	var felt = style(Color("15181c"),Color("927544"),48)
	felt.set_border_width_all(2)
	table_panel.add_theme_stylebox_override("panel",felt)
	table_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(table_panel)
	card_root = Node2D.new()
	card_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(card_root)
	for c in range(40):
		card_textures[c] = load(Rules.card_file(c))
	card_textures[-1] = preload("res://assets/cards/back.png")
	audio = AudioStreamPlayer.new()
	audio.volume_db = -5.0
	audio.max_polyphony = 4
	for id in ["deal","play","capture","fall","clean","combo","win"]:
		sound_cache[id] = load("res://assets/audio/"+id+".wav")
	add_child(audio)

func deck_position() -> Vector2:
	return Vector2(65,405) if portrait else (Vector2(315,430) if seats==2 else Vector2(365,270))

func pile_position(side: int) -> Vector2:
	if portrait:
		return Vector2(650,735 if side==0 else 375)
	return Vector2(1248,680 if side==0 else 182) if seats==2 else Vector2(1190,735 if side==0 else 182)

func card_sprite(tex: Texture2D, tag: String, parent: Node2D) -> Sprite2D:
	var sprite = Sprite2D.new()
	sprite.name = tag
	sprite.texture = tex
	sprite.scale = CARD_SIZE / tex.get_size()
	parent.add_child(sprite)
	return sprite

func create_card(c: int) -> Node2D:
	var node = Node2D.new()
	card_root.add_child(node)
	var shadow = card_sprite(preload("res://assets/shadow.png"),"Shadow",node)
	shadow.position = Vector2(3,7)
	var face = card_sprite(card_textures[c],"Face",node)
	var back = card_sprite(card_textures[-1],"Back",node)
	var mat = ShaderMaterial.new()
	mat.shader = NOIR
	mat.set_shader_parameter("metal",Vector3(0.93,0.72,0.32) if int(c/10)%2==1 else Vector3(0.86,0.89,0.92))
	face.material = mat
	var reverse = ShaderMaterial.new()
	reverse.shader = NOIR
	reverse.set_shader_parameter("metal",Vector3(0.93,0.72,0.32))
	back.material = reverse
	var glow = card_sprite(preload("res://assets/highlight.png"),"Highlight",node)
	glow.hide()
	card_nodes[c] = node
	return node

func place(c: int, pos: Vector2, angle: float, face: bool, scale_value: float = 1.0, delay: float = 0.0, layer: int = 80, duration: float = 0.30) -> void:
	var node = card_nodes.get(c)
	if not is_instance_valid(node):
		node = create_card(c)
		node.position = deck_position()
	if card_tweens.has(c) and card_tweens[c].is_valid():
		card_tweens[c].kill()
	node.get_node("Face").visible = face
	node.get_node("Back").visible = not face
	var marked = stage_marks.has(c) or c == selected or (selected >= 0 and not choices.is_empty() and choices[choice_idx].take.has(c))
	node.get_node("Highlight").visible = marked
	node.z_index = layer + (25 if c == selected else 0)
	var t = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(node,"position",pos,duration).set_delay(delay)
	t.tween_property(node,"rotation",angle,duration).set_delay(delay)
	t.tween_property(node,"scale",Vector2.ONE*scale_value,duration).set_delay(delay)
	card_tweens[c] = t

func redraw(dealing: bool = false, duration: float = 0.30) -> void:
	if not active:
		return
	for i in range(deck.size()):
		var stack_pos = deck_position()
		place(deck[i],stack_pos+Vector2(0,-i*.55),0,false,.68,0.0,1+i,duration)
	layout_table(table,duration)
	for p in range(seats):
		var hand = hands[p]
		for i in range(hand.size()):
			var c = hand[i]
			var target = hand_target(p,i,hand.size())
			var pos: Vector2 = target.pos
			if p == 0 and c == selected: pos.y -= 26
			place(c,pos,target.angle,p == 0 or open_hands,target.scale,i*.055 if dealing else 0.0,130+i,duration)
	for side in range(2):
		for i in range(piles[side].size()):
			var pos = pile_position(side)
			place(piles[side][i],pos+Vector2(0,-i*.5),0,false,.56,0.0,35+i,duration)
	update_ui()

func hand_target(p: int, i: int, count: int) -> Dictionary:
	var offset = i-(count-1)/2.0
	if portrait:
		if p==0:
			return {"pos":Vector2(360+offset*127,840+abs(offset)*3),"angle":offset*.025,"scale":.91}
		if seats==2 or p==2:
			return {"pos":Vector2(360-offset*89,245 if seats==2 else 206),"angle":0.0,"scale":.62}
		return {"pos":Vector2(64 if p==1 else 656,575+offset*33),"angle":0.0,"scale":.40}
	var pos = Vector2(800+offset*145,710+abs(offset)*5)
	var ang = offset*.047
	var sc = 1.16 if p == 0 else .79
	if (p == 1 and seats == 2) or p == 2:
		pos = Vector2(800-offset*109,182)
		ang = PI+offset*.03 if not open_hands else -offset*.03
	elif p == 1:
		pos = Vector2(350,450+offset*52)
		ang = PI/2
		sc = .54
	elif p == 3:
		pos = Vector2(1250,450-offset*52)
		ang = -PI/2
		sc = .54
	return {"pos":pos,"angle":ang,"scale":sc}

func layout_table(cards: Array, duration: float, incoming: int = -1) -> void:
	if portrait:
		var cols = 4
		var lines = maxi(1,int(ceil(cards.size()/float(cols))))
		var sc = minf(.73,1.65/lines)
		var dx = 145.0*sc
		var dy = 197.0*sc
		for i in range(cards.size()):
			var row = int(i/cols)
			var n = mini(cols,cards.size()-row*cols)
			var x = 360+(i%cols-(n-1)/2.0)*dx
			var y = 545+(row-(lines-1)/2.0)*dy
			place(cards[i],Vector2(x,y),0,true,sc,0.0,190 if cards[i]==incoming else 80+i,duration)
		return
	var columns = 6 if seats == 2 else 5
	var rows = maxi(1,int(ceil(cards.size()/float(columns))))
	var table_scale = minf(1.0,1.65/rows)
	var spacing_x = 144.0*table_scale
	var spacing_y = 197.0*table_scale
	for i in range(cards.size()):
		var row = int(i/columns)
		var col = i%columns
		var in_row = mini(columns,cards.size()-row*columns)
		var x = 800+(col-(in_row-1)/2.0)*spacing_x
		var y = 440+(row-(rows-1)/2.0)*spacing_y
		place(cards[i],Vector2(x,y),0,true,table_scale,0.0,190 if cards[i]==incoming else 80+i,duration)

func timing(a: float, b: float, c: float) -> float:
	return [a,b,c][pace]

func stage(title: String, detail: String, actor: String = "") -> void:
	stage_title = title
	stage_detail = detail
	stage_actor = actor
	update_ui()

func clear_stage() -> void:
	stage_title = ""
	stage_detail = ""
	stage_actor = ""
	stage_marks = []
	reading = false
	reading_paused = false
	if is_instance_valid(read_button): read_button.hide()
	for node in card_nodes.values():
		if is_instance_valid(node): node.get_node("Highlight").hide()
	if is_instance_valid(fx_tween): fx_tween.kill()
	if is_instance_valid(fx): fx.hide()

func mark_cards(cards: Array) -> void:
	stage_marks = cards.duplicate()
	for c in card_nodes:
		var node = card_nodes[c]
		if is_instance_valid(node): node.get_node("Highlight").visible = stage_marks.has(c)

func toggle_reading() -> void:
	if not reading: return
	reading_paused = not reading_paused
	read_button.text = "Continuar explicación" if reading_paused else "Pausar explicación"

func wait_reading(duration: float, token: int) -> void:
	# Time only advances while the explanation is not paused. No blocking main thread.
	reading = true
	reading_paused = false
	read_button.text = "Pausar explicación"
	read_button.visible = pace != 2 and coach_on
	var elapsed = 0.0
	while elapsed < duration:
		await get_tree().create_timer(.10).timeout
		if token != generation: return
		if not reading_paused: elapsed += .10
	reading = false
	reading_paused = false
	read_button.hide()

func cycle_pace() -> void:
	if busy: return
	pace = (pace+1)%PACES.size()
	save_preferences()
	update_ui()

func cycle_fps() -> void:
	fps_limit = 120 if fps_limit == 60 else 60
	Engine.max_fps = fps_limit
	save_preferences()
	update_ui()

func style(fill: Color, edge: Color = Color("88774b"), corner: int = 10) -> StyleBoxFlat:
	var b = StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = edge
	b.set_border_width_all(1)
	b.shadow_color = Color(0,0,0,.23)
	b.shadow_size = 4
	b.shadow_offset = Vector2(0,2)
	b.set_corner_radius_all(corner)
	b.content_margin_left = 14
	b.content_margin_right = 14
	b.content_margin_top = 8
	b.content_margin_bottom = 8
	return b

func text_label(content: String, size: int = 20, color: Color = INK) -> Label:
	var l = Label.new()
	l.text = content
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	if size >= 28 and not OS.has_feature("mobile"):
		var heading_font = SystemFont.new()
		heading_font.font_names = PackedStringArray(["Georgia", "DejaVu Serif", "Times New Roman"])
		l.add_theme_font_override("font",heading_font)
	return l

func button(content: String, callback: Callable) -> Button:
	var b = Button.new()
	b.text = content
	b.custom_minimum_size.y = 48 if OS.has_feature("mobile") else 40
	b.pressed.connect(callback)
	return b

func panel_at(parent: Control, a: Vector4, offsets: Vector4) -> PanelContainer:
	var p = PanelContainer.new()
	parent.add_child(p)
	p.anchor_left = a.x
	p.anchor_top = a.y
	p.anchor_right = a.z
	p.anchor_bottom = a.w
	p.offset_left = offsets.x
	p.offset_top = offsets.y
	p.offset_right = offsets.z
	p.offset_bottom = offsets.w
	p.add_theme_stylebox_override("panel",style(Color("191b21"),Color("80643c")))
	return p

func vbox(parent: Node, gap: int = 8) -> VBoxContainer:
	var b = VBoxContainer.new()
	b.add_theme_constant_override("separation",gap)
	parent.add_child(b)
	return b

func make_ui() -> void:
	var canvas = CanvasLayer.new()
	add_child(canvas)
	ui = Control.new()
	canvas.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme = Theme.new()
	theme.default_font_size = 19
	var interface_font = SystemFont.new()
	interface_font.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "Arial"])
	if not OS.has_feature("mobile"):
		theme.default_font = interface_font
	for kind in ["Button","OptionButton","CheckButton"]:
		theme.set_stylebox("normal",kind,style(Color("26272e")))
		theme.set_stylebox("hover",kind,style(Color("3b3529"),GOLD))
		theme.set_stylebox("pressed",kind,style(Color("665235"),GOLD))
		theme.set_stylebox("disabled",kind,style(Color("1b1c22"),Color("3d3e45")))
		theme.set_color("font_color",kind,INK)
		theme.set_color("font_hover_color",kind,GOLD)
	ui.theme = theme
	if portrait:
		make_portrait_ui()
		return
	var top = panel_at(ui,Vector4(0,0,1,0),Vector4(16,12,-16,94))
	var row = HBoxContainer.new()
	top.add_child(row)
	var branding = vbox(row,0)
	branding.add_child(text_label("CUARENTA",30,GOLD))
	branding.add_child(text_label("R O Y A L   E D I T I O N",13))
	var sep = Control.new()
	sep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sep)
	score_text = text_label("TÚ  00  /  40     •     RIVAL  00  /  40",28,GOLD)
	score_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(score_text)
	var sep2 = Control.new()
	sep2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sep2)
	row.add_child(button("Reglas",func(): rules_panel.visible = not rules_panel.visible))
	row.add_child(button("Menú",show_menu))
	var left = panel_at(ui,Vector4(0,0,0,.72),Vector4(16,108,252,0))
	var lb = vbox(left)
	lb.add_child(text_label("MESA PRIVADA",20,GOLD))
	status_text = text_label("",16)
	status_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.add_child(status_text)
	lb.add_child(HSeparator.new())
	lb.add_child(text_label("ÚLTIMAS JUGADAS",16,GOLD))
	log_text = RichTextLabel.new()
	log_text.bbcode_enabled = false
	log_text.scroll_following = true
	log_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_text.custom_minimum_size.y = 150
	log_text.add_theme_font_size_override("normal_font_size",16)
	lb.add_child(log_text)
	coach_panel = panel_at(ui,Vector4(1,0,1,.75),Vector4(-280,108,-16,0))
	var cb = vbox(coach_panel,7)
	cb.add_child(text_label("ACADEMIA REAL",20,GOLD))
	coach_text = text_label("",17)
	coach_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cb.add_child(coach_text)
	read_button = button("Pausar explicación",toggle_reading)
	cb.add_child(read_button)
	read_button.hide()
	cb.add_child(button("Pista táctica",show_hint))
	cb.add_child(HSeparator.new())
	cb.add_child(text_label("CAPTURA ELEGIDA",16,GOLD))
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cb.add_child(scroll)
	options_box = vbox(scroll,6)
	options_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_button = button("Jugar carta" if OS.has_feature("mobile") else "Jugar carta  [Espacio]",human_play)
	cb.add_child(play_button)
	var bottom = panel_at(ui,Vector4(0,1,1,1),Vector4(16,-62,-16,-12))
	var br = HBoxContainer.new()
	bottom.add_child(br)
	turn_text = text_label("",17,GOLD)
	turn_text.clip_text = true
	turn_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	br.add_child(turn_text)
	br.add_child(button("Entrenador",func():
		coach_on = not coach_on
		if not coach_on: reading_paused = false
		if is_instance_valid(read_button): read_button.visible = reading and coach_on and pace != 2
		update_ui()))
	br.add_child(button("Sonido",func(): sound_on = not sound_on; update_ui()))
	pace_button = button("Ritmo: Academia",cycle_pace)
	br.add_child(pace_button)
	fps_button = button("FPS: 60",cycle_fps)
	fps_button.tooltip_text = "Límite de renderizado; VSync y el monitor pueden limitar los FPS reales."
	br.add_child(fps_button)
	if not OS.has_feature("mobile"):
		br.add_child(button("Pantalla completa",toggle_fullscreen))
	fx = text_label("",34,GOLD)
	ui.add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	fx.position = Vector2(470,288)
	fx.size = Vector2(660,58)
	fx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.hide()
	make_menu()
	make_rules_panel()
	victory = panel_at(ui,Vector4(.5,.5,.5,.5),Vector4(-300,-185,300,185))
	var vb = vbox(victory,16)
	victory_text = text_label("",32,GOLD)
	victory_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	victory_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(victory_text)
	vb.add_child(button("Revancha",start_match))
	vb.add_child(button("Volver al salón",show_menu))
	victory.hide()
	make_settings()

func make_portrait_ui() -> void:
	ui.theme.default_font_size = 24
	var top = panel_at(ui,Vector4(0,0,1,0),Vector4(12,10,-12,96))
	var header = HBoxContainer.new()
	top.add_child(header)
	var brand = vbox(header,0)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.add_child(text_label("CUARENTA",30,GOLD))
	score_text = text_label("TÚ 00  ·  RIVAL 00",25)
	brand.add_child(score_text)
	header.add_child(button("Reglas",func(): rules_panel.visible = not rules_panel.visible))
	header.add_child(button("Menú",show_menu))
	var info = panel_at(ui,Vector4(0,0,1,0),Vector4(12,104,-12,162))
	var ib = vbox(info,0)
	status_text = text_label("",18,GOLD)
	status_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ib.add_child(status_text)
	log_text = RichTextLabel.new()
	ui.add_child(log_text)
	log_text.hide()
	var center = text_label("Q U I T O   •   N O I R",24,Color("716344"))
	center.position = Vector2(0,340)
	center.size = Vector2(720,35)
	center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(center)
	var hand_label = text_label("T U   M A N O",21,GOLD)
	hand_label.position = Vector2(0,733)
	hand_label.size = Vector2(720,32)
	hand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hand_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hand_label)
	coach_panel = panel_at(ui,Vector4(0,0,1,0),Vector4(12,938,-12,1198))
	var cb = vbox(coach_panel,5)
	var line = HBoxContainer.new()
	cb.add_child(line)
	turn_text = text_label("",21,GOLD)
	turn_text.clip_text = true
	turn_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(turn_text)
	line.add_child(button("Pista",show_hint))
	read_button = button("Pausa",toggle_reading)
	line.add_child(read_button)
	read_button.hide()
	var lesson_scroll = ScrollContainer.new()
	lesson_scroll.custom_minimum_size.y = 90
	lesson_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lesson_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cb.add_child(lesson_scroll)
	coach_text = text_label("",21)
	coach_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coach_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lesson_scroll.add_child(coach_text)
	var capture_scroll = ScrollContainer.new()
	capture_scroll.custom_minimum_size.y = 58
	capture_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cb.add_child(capture_scroll)
	options_box = HBoxContainer.new()
	capture_scroll.add_child(options_box)
	play_button = button("JUGAR CARTA",human_play)
	play_button.custom_minimum_size.y = 58
	cb.add_child(play_button)
	var bottom = panel_at(ui,Vector4(0,1,1,1),Vector4(12,-72,-12,-10))
	var br = HBoxContainer.new()
	bottom.add_child(br)
	var word = text_label("NOIR  /  "+VERSION,19,GOLD)
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	br.add_child(word)
	br.add_child(button("Ajustes",func(): settings_panel.visible = not settings_panel.visible))
	br.add_child(button("Historial",show_history))
	fx = text_label("",31,GOLD)
	fx.position = Vector2(10,410)
	fx.size = Vector2(700,52)
	fx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fx)
	fx.hide()
	make_menu()
	make_rules_panel()
	victory = panel_at(ui,Vector4(.5,.5,.5,.5),Vector4(-320,-220,320,220))
	var vb = vbox(victory,16)
	victory_text = text_label("",34,GOLD)
	victory_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	victory_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(victory_text)
	vb.add_child(button("Revancha",start_match))
	vb.add_child(button("Volver al salón",show_menu))
	victory.hide()
	make_settings()

func show_history() -> void:
	var dialog = AcceptDialog.new()
	dialog.title = "Historial de la mesa"
	var body = RichTextLabel.new()
	body.custom_minimum_size = Vector2(580,420)
	body.text = "\n\n".join(PackedStringArray(history))
	dialog.add_child(body)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered()

func make_menu() -> void:
	menu = panel_at(ui,Vector4(.5,.5,.5,.5),Vector4(-328,-490,328,490) if portrait else Vector4(-320,-410,320,410))
	var box = vbox(menu,10)
	var head = text_label("CUARENTA",58,GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var sub = text_label("Q U I T O   N O I R   /   V 0.4",20,GOLD)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	box.add_child(text_label("El salón privado de naipes ecuatorianos",18))
	box.add_child(HSeparator.new())
	box.add_child(text_label("Modalidad",18,GOLD))
	menu_mode = OptionButton.new()
	menu_mode.add_item("Duelo · tú contra la IA")
	menu_mode.add_item("Parejas · tú + aliado IA contra dos IA")
	box.add_child(menu_mode)
	box.add_child(text_label("Dificultad",18,GOLD))
	menu_difficulty = OptionButton.new()
	for n in ["Aprendiz","Fácil","Normal","Difícil","Maestro"]:
		menu_difficulty.add_item(n)
	menu_difficulty.select(2)
	box.add_child(menu_difficulty)
	box.add_child(text_label("Reglamento",18,GOLD))
	menu_profile = OptionButton.new()
	for i in range(4):
		menu_profile.add_item(Rules.profile(i).name)
	box.add_child(menu_profile)
	menu_visible = CheckButton.new()
	menu_visible.text = "Mostrar cartas de los rivales (entrenamiento)"
	box.add_child(menu_visible)
	box.add_child(button("COMENZAR PARTIDA",start_match))
	resume_button = button("Continuar partida guardada",resume_match)
	box.add_child(resume_button)
	box.add_child(button("Ajustes",func(): settings_panel.show()))
	update_button = button("Buscar actualización",check_update)
	box.add_child(update_button)
	update_status = text_label("Versión "+VERSION,18,GOLD)
	update_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(update_status)
	if not portrait: box.add_child(button("Salir",func(): get_tree().quit()))

func make_rules_panel() -> void:
	rules_panel = panel_at(ui,Vector4(.5,.5,.5,.5),Vector4(-328,-485,328,485) if portrait else Vector4(-410,-290,410,290))
	var b = vbox(rules_panel)
	b.add_child(text_label("EL REGLAMENTO DEL SALÓN",30,GOLD))
	var body = RichTextLabel.new()
	body.bbcode_enabled = true
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.text = "[b]Baraja[/b] · 40 cartas: A, 2–7, J, Q, K de cada palo. Cinco por jugador; no se roba.\n\n[b]Capturar[/b] · Elige una carta del mismo valor o un conjunto numérico cuya suma iguale tu carta. Después recoge la secuencia ascendente sin saltos. Puedes elegir entre varias bases o dejar tu carta.\n\n[b]Caída[/b] · 2 puntos al igualar la última carta del rival en el mismo reparto. [b]Limpia[/b] · 2 al vaciar la mesa. Combo según perfil.\n\n[b]Ronda[/b] · Tres iguales al recibir cinco; se anuncia automáticamente. Cuatro iguales: victoria en los perfiles originales; +8 en Quito 2026. Desde 30 se bloquea la ronda. Quito 2026: 2 por ronda; 8 por doble ronda. Clásico: 4 por ronda y 10 adicionales por caída en ronda, aplicados automáticamente al final del reparto.\n\n[b]Cartón[/b] · Al agotar 40 cartas, 20 capturas dan 6; cada adicional suma 1, redondeado a par. Mayoría inferior a 20 da 2; empate favorece al no repartidor. Las sobrantes de mesa no cuentan.\n\n[b]38 que no juega[/b] · Solo caída en Academia y Familiar. Clásico permite también cartón. No hay puntos por limpia desde 38.\n\n[b]Ganar[/b] · 40 puntos. En parejas se suman capturas y puntos del aliado. Las reglas de mesa y sanciones humanas varían. Quito 2026 está inspirado en las reglas publicadas por Metro Ecuador (04/12/2026); no es una certificación de torneo. Las faltas físicas de reparto y las chicas al mejor de tres no están simuladas.\n\n[b]Controles[/b] · Toca o selecciona una carta, elige la captura y pulsa Jugar. En PC también puedes usar Espacio. 1–5 selecciona carta. F11 pantalla completa."
	b.add_child(body)
	b.add_child(button("Cerrar",func(): rules_panel.hide()))
	rules_panel.hide()

func toggle_fullscreen() -> void:
	var mode = get_window().mode
	get_window().mode = Window.MODE_WINDOWED if mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func show_menu() -> void:
	generation += 1
	clear_stage()
	for t in card_tweens.values():
		if t.is_valid(): t.kill()
	if active and winner < 0 and not busy:
		save_match()
	busy = false
	selected = -1
	choices = []
	menu.show()
	if is_instance_valid(victory): victory.hide()
	resume_button.disabled = not FileAccess.file_exists(SAVE)
	update_ui()

func start_match() -> void:
	generation += 1
	clear_stage()
	for t in card_tweens.values():
		if t.is_valid(): t.kill()
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	seats = 2 if menu_mode.selected == 0 else 4
	level = menu_difficulty.selected
	profile_id = menu_profile.selected
	cfg = Rules.profile(profile_id)
	open_hands = menu_visible.button_pressed
	coach_on = true
	scores = [0,0]
	dealer = randi_range(0,seats-1)
	hand_number = 0
	winner = -1
	active = true
	busy = false
	history = []
	menu.hide()
	victory.hide()
	new_hand()

func new_hand() -> void:
	busy = true
	var token = generation
	hand_number += 1
	deck = range(40)
	hands = []
	for p in range(seats): hands.append([])
	table = []
	piles = [[],[]]
	deal_number = 0
	last = -1
	last_player = -1
	selected = -1
	choices = []
	add_log("Vuelta %d · reparte %s" % [hand_number,names[dealer]])
	stage("REUNIENDO LA BARAJA","Se juntan las 40 cartas. El marcador se conserva.",names[dealer])
	var gather = timing(.65,.45,.18)
	redraw(false,gather)
	await get_tree().create_timer(gather+.06).timeout
	if token != generation: return
	stage("BARAJANDO","Se mezclan los naipes antes del nuevo reparto.",names[dealer])
	var center = deck_position()
	var split = timing(.60,.40,.13)
	for i in range(deck.size()):
		var offset = -48.0 if i<20 else 48.0
		place(deck[i],center+Vector2(offset,-(i%20)*.55),-.13 if i<20 else .13,false,.68,0.0,1+i,split)
	play_sound("deal")
	await get_tree().create_timer(split+.06).timeout
	if token != generation: return
	deck.shuffle()
	var mix = timing(.65,.42,.16)
	for i in range(deck.size()):
		place(deck[i],center+Vector2(0,-i*.55),0,false,.68,(i%5)*timing(.055,.035,.01),1+i,mix)
	await get_tree().create_timer(mix+timing(.35,.20,.07)).timeout
	if token != generation: return
	clear_stage()
	deal()

func deal() -> void:
	busy = true
	var token = generation
	deal_number += 1
	last = -1
	last_player = -1
	turn = (dealer+1)%seats
	pending_bonus = []
	rounds = []
	for p in range(seats): rounds.append(0)
	stage("REPARTIENDO","Cinco cartas para cada jugador. No se roba durante la tanda.",names[dealer])
	# One card at a time; all cards are allocated in the same seat order as v0.2.
	var travel = timing(.40,.30,.14)
	var interval = timing(.30,.19,.065)
	for i in range(seats):
		var p = (dealer+1+i)%seats
		for j in range(5):
			var c = deck.pop_back()
			hands[p].append(c)
			var target = hand_target(p,j,5)
			place(c,target.pos,target.angle,p==0 or open_hands,target.scale,0.0,130+j,travel)
			stage("REPARTIENDO","%s recibe su carta %d de 5. Quedan %d en el mazo." % [names[p],j+1,deck.size()],names[dealer])
			play_sound("play")
			await get_tree().create_timer(interval).timeout
			if token != generation: return
	await get_tree().create_timer(travel+.05).timeout
	if token != generation: return
	for p in range(seats): hands[p].sort_custom(func(a,b): return Rules.rank(a) < Rules.rank(b))
	redraw(false,timing(.35,.25,.12))
	await get_tree().create_timer(timing(.40,.30,.16)).timeout
	if token != generation: return
	for i in range(seats):
		var p = (dealer+1+i)%seats
		var r = Rules.ronda_rank(hands[p])
		rounds[p] = maxi(0,r)
		if r < 0 and profile_id == 3:
			stage("DOBLE RONDA +8","Cuatro cartas iguales en el reglamento Quito 2026.",names[p])
			await wait_reading(timing(2.0,1.1,.35),token)
			if token != generation: return
			award(p%2,8)
			if winner >= 0: return
		elif r < 0:
			add_log("%s · cuatro iguales" % names[p])
			clear_stage()
			scores[p%2] = 40
			finish(p%2)
			return
		if r > 0 and scores[p%2] < 30:
			add_log("%s canta ronda +%d" % [names[p],cfg.ronda])
			stage("RONDA +%d" % cfg.ronda,"%s recibió tres cartas del mismo valor." % names[p],names[p])
			play_sound("fall")
			await wait_reading(timing(2.0,1.1,.35),token)
			if token != generation: return
			award(p%2,cfg.ronda)
			if winner >= 0: return
	add_log("Reparto %d · %d en el mazo" % [deal_number,deck.size()])
	clear_stage()
	redraw()
	schedule_turn(.35)

func add_log(s: String) -> void:
	history.append(s)
	if history.size() > 150: history.pop_front()

func award(side: int, pts: int) -> void:
	if pts <= 0 or winner >= 0: return
	scores[side] = mini(40,scores[side]+pts)
	if scores[side] >= 40: finish(side)

func finish(side: int) -> void:
	if winner >= 0: return
	winner = side
	clear_stage()
	busy = false
	stats.played += 1
	if side == 0: stats.wins += 1
	var f = FileAccess.open("user://stats.json",FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(stats))
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	add_log("¡CUARENTA! Victoria de %s" % ("tu equipo" if side == 0 else "los rivales"))
	victory_text.text = ("¡CUARENTA!\nVICTORIA REAL" if side == 0 else "FIN DE LA PARTIDA\nGANA EL RIVAL") + "\n%d  :  %d\nVictorias: %d / %d" % [scores[0],scores[1],stats.wins,stats.played]
	victory.show()
	play_sound("win")
	update_ui()

func play_sound(id: String) -> void:
	if not sound_on: return
	audio.stream = sound_cache[id]
	audio.pitch_scale = randf_range(.96,1.04) if id in ["play","deal","capture"] else 1.0
	audio.play()

func flash(s: String) -> void:
	if is_instance_valid(fx_tween): fx_tween.kill()
	fx.text = s
	fx.modulate = Color(1,1,1,1)
	fx.show()
	fx_tween = create_tween()
	fx_tween.tween_interval(timing(1.8,1.0,.3))
	fx_tween.tween_property(fx,"modulate:a",0.0,timing(.35,.3,.18))
	fx_tween.tween_callback(fx.hide)

func is_enemy(p: int) -> bool:
	return last_player >= 0 and last_player%2 != p%2

func schedule_turn(delay: float = .35) -> void:
	if winner >= 0 or menu.visible: return
	clear_stage()
	if turn == 0:
		busy = false
		update_ui()
		save_match()
		return
	busy = true
	stage("PENSANDO", "El rival evalúa sus opciones antes de jugar." if seats==2 else "%s evalúa sus opciones." % names[turn],names[turn])
	var token = generation
	await get_tree().create_timer(timing(1.8,1.05,.26)+delay*.2).timeout
	if token != generation or not active or winner >= 0 or menu.visible: return
	var move = choose_ai(turn)
	execute_move(turn,move.card,move.option)

func choose_ai(p: int, force_smart: bool = false) -> Dictionary:
	var moves = []
	var seen = table.duplicate()
	seen.append_array(piles[0]); seen.append_array(piles[1]); seen.append_array(hands[p])
	for c in hands[p]:
		for o in Rules.options(c,table,last,is_enemy(p),scores[p%2],cfg):
			var val = o.points*12.0+o.take.size()*2.6
			if o.take.is_empty():
				var same = 0
				for k in seen:
					if Rules.rank(k) == Rules.rank(c): same += 1
				val -= (4-same)*(2.5 if table.is_empty() else 1.2)
				if Rules.rank(c) <= 7: val -= (8-Rules.rank(c))*.15
				# Avoid feeding a rival sum or sequence, based only on visible ranks.
				if level >= 3 or force_smart:
					var future = table.duplicate(); future.append(c)
					var danger = 0.0
					for hypothetical in range(40):
						if seen.has(hypothetical): continue
						var reply = Rules.best_option(hypothetical,future,c,true,scores[1-p%2],cfg)
						danger += reply.points*1.4+reply.take.size()*.3
					val -= danger / maxf(1.0,40.0-seen.size()) * (1.8 if level == 4 or force_smart else 1.0)
			elif scores[p%2]+o.points >= 40: val += 1000
			moves.append({"card":c,"option":o,"value":val})
	if not force_smart and level <= 1 and randf() < (.45 if level == 0 else .22):
		return moves.pick_random()
	moves.sort_custom(func(a,b): return a.value > b.value)
	return moves[0]

func execute_move(p: int, c: int, opt: Dictionary) -> void:
	if winner >= 0 or not hands[p].has(c): return
	busy = true
	var token = generation
	selected = -1
	choices = []
	clear_stage()
	var previous = last_player
	var fallen = last
	var explanation = Lesson.explain(c,opt,scores[p%2],cfg)
	table_comment = local_saying(p,c,opt)
	if not table_comment.is_empty():
		add_log(names[p]+": «"+table_comment+"»")
		explanation += "\n«"+table_comment+"»"
	if portrait and vibration and opt.points>0:
		Input.vibrate_handheld(45)
	# Keep the table and score unchanged until the explanation and sweep are visible.
	hands[p].erase(c)
	var displayed = table.duplicate()
	displayed.append(c)
	stage("CARTA EN JUEGO", "%s juega %s." % [names[p],Rules.card_name(c)],names[p])
	var travel = timing(.72,.55,.20)
	layout_table(displayed,travel,c)
	await get_tree().create_timer(travel+.04).timeout
	if token != generation: return
	play_sound("play")
	if opt.take.is_empty():
		stage("DEJA EN MESA",explanation,names[p])
		await wait_reading(timing(1.85,.90,.24),token)
		if token != generation: return
		table.append(c)
		last = c
		last_player = p
		add_log("%s deja %s" % [names[p],Rules.card_name(c)])
	else:
		# Every affected card stays face-up and highlighted while the lesson is shown.
		mark_cards([c]+opt.take)
		stage(opt.desc.to_upper(),explanation,names[p])
		if opt.points > 0 and displayed.size() <= (6 if seats==2 else 5):
			var caption = "CAÍDA + LIMPIA" if opt.fall and opt.clean and scores[p%2]<38 else "CAÍDA" if opt.fall else "LIMPIA"
			flash(caption+"  +"+str(opt.points))
		if opt.fall and opt.clean: play_sound("combo")
		elif opt.fall: play_sound("fall")
		elif opt.clean: play_sound("clean")
		else: play_sound("capture")
		await wait_reading(timing(3.35,1.8,.40) if coach_on else timing(1.55,1.0,.32),token)
		if token != generation: return
		stage("RECOGIENDO", "%s recoge %d cartas para su cartón. %d puntos por esta jugada." % [names[p],opt.take.size()+1,opt.points],names[p])
		var sweep = timing(.94,.68,.24)
		var stagger = timing(.10,.065,.025)
		var captured = opt.take.duplicate()
		captured.append(c)
		var pile_pos = pile_position(p%2)
		for i in range(captured.size()):
			place(captured[i],pile_pos+Vector2(0,-(piles[p%2].size()+i)*.5),0,true,.56,i*stagger,190+i,sweep)
		await get_tree().create_timer(sweep+stagger*maxi(0,captured.size()-1)+.06).timeout
		if token != generation: return
		play_sound("capture")
		for k in opt.take:
			table.erase(k)
			piles[p%2].append(k)
		piles[p%2].append(c)
		last = -1
		last_player = -1
		add_log("%s · %s: %s (+%d)" % [names[p],opt.desc,Rules.names([c]+opt.take),opt.points])
		if cfg.bonus and opt.fall and previous >= 0 and rounds[previous] == Rules.rank(fallen) and scores[p%2] < 30:
			pending_bonus.append(p%2)
			rounds[previous] = 0
		mark_cards([])
		stage("PUNTOS Y CARTÓN", "+%d puntos · +%d cartas. El marcador se actualiza ahora." % [opt.points,captured.size()],names[p])
		award(p%2,opt.points)
		if winner >= 0:
			clear_stage()
			redraw(false,.2)
			return
	turn = (p+1)%seats
	redraw(false,timing(.38,.27,.13))
	await get_tree().create_timer(timing(.65,.40,.18)).timeout
	if token != generation: return
	clear_stage()
	var end_of_deal = true
	for h in hands:
		if not h.is_empty(): end_of_deal = false
	if end_of_deal:
		finish_deal()
	else:
		schedule_turn(.35)

func finish_deal() -> void:
	var token = generation
	for team in pending_bonus:
		if scores[team] < 30 and winner < 0:
			add_log("Caída en ronda · equipo %d +10" % (team+1))
			stage("CAÍDA EN RONDA +10","Bonificación del reglamento clásico.")
			await wait_reading(timing(2.0,1.0,.25),token)
			if token != generation: return
			award(team,10)
	pending_bonus = []
	if winner >= 0: return
	if not deck.is_empty():
		deal()
		return
	var a = piles[0].size()
	var b = piles[1].size()
	var side = 0 if a>b else 1 if b>a else 1-dealer%2
	var pts = Rules.carton_points(piles[side].size(),piles[1-side].size(),side != dealer%2)
	if scores[side] == 38 and not cfg.carton38: pts = 0
	stage("CONTEO DEL CARTÓN","Se cuentan las capturas, no las cartas sobrantes en la mesa.")
	await get_tree().create_timer(timing(.9,.5,.12)).timeout
	if token != generation: return
	for i in range(1,maxi(a,b)+1):
		stage("CONTANDO CARTAS","Tú/equipo: %d de %d\nRival: %d de %d" % [mini(i,a),a,mini(i,b),b])
		fx.text = "%d  /  %d" % [mini(i,a),mini(i,b)]
		fx.modulate = Color.WHITE
		fx.show()
		if i%5==0: play_sound("play")
		await get_tree().create_timer(timing(.14,.085,.025)).timeout
		if token != generation: return
	add_log("CARTÓN · %d vs %d · equipo %d +%d" % [a,b,side+1,pts])
	var count = piles[side].size()
	var detail = Lesson.carton(count,pts,scores[side],cfg)
	stage("CARTÓN +%d" % pts,detail,"TÚ" if side==0 else "RIVAL")
	flash("CARTÓN  +"+str(pts))
	await wait_reading(timing(3.0,1.6,.5),token)
	if token != generation: return
	award(side,pts)
	update_ui()
	if winner >= 0:
		clear_stage()
		return
	clear_stage()
	dealer = (dealer+1)%seats
	new_hand()

func select_card(c: int) -> void:
	if not active or turn != 0 or busy or winner >= 0 or menu.visible: return
	if not hands[0].has(c): return
	selected = c
	choices = Rules.options(c,table,last,is_enemy(0),scores[0],cfg)
	choices.sort_custom(func(a,b): return a.points*20+a.take.size() > b.points*20+b.take.size())
	choice_idx = 0
	redraw()

func human_play() -> void:
	if selected < 0 or choices.is_empty() or busy or turn != 0 or winner >= 0 or menu.visible or rules_panel.visible: return
	await execute_move(0,selected,choices[choice_idx])

func update_ui() -> void:
	if not is_instance_valid(score_text): return
	score_text.text = ("%s %02d  ·  RIVAL %02d" if portrait else "%s  %02d / 40     •     RIVAL  %02d / 40") % ["EQUIPO" if seats==4 else "TÚ",scores[0],scores[1]]
	if is_instance_valid(pace_button):
		pace_button.text = "Ritmo: "+PACES[pace]
		pace_button.disabled = busy and active and not menu.visible
	if is_instance_valid(fps_button): fps_button.text = "FPS: %d" % fps_limit
	if not active: return
	status_text.text = "%s\nVuelta %d · Reparto %d\nReparte: %s\nMazo: %d\nCartón: %d / %d\nMesa: %d cartas" % [cfg.name,hand_number,deal_number,names[dealer],deck.size(),piles[0].size(),piles[1].size(),table.size()]
	if portrait:
		status_text.text = "Vuelta %d · Reparto %d · Mazo %d · Cartón %d/%d" % [hand_number,deal_number,deck.size(),piles[0].size(),piles[1].size()]
	log_text.text = "\n\n".join(PackedStringArray(history))
	turn_text.text = ("PARTIDA TERMINADA" if winner>=0 else (stage_actor+" · " if not stage_actor.is_empty() else "")+stage_title if not stage_title.is_empty() else "TU TURNO · selecciona una carta" if turn==0 and not busy else "Juega %s…" % names[turn])+"   |   "+("Sonido" if sound_on else "Silencio")
	for n in options_box.get_children():
		options_box.remove_child(n)
		n.queue_free()
	if selected >= 0 and not choices.is_empty():
		for i in range(choices.size()):
			var o = choices[i]
			var label = ("● " if i==choice_idx else "○ ")+o.desc+"\n"+(Rules.names(o.take) if not o.take.is_empty() else "Sin captura")+"  +"+str(o.points)
			var b = button(label,func(): choice_idx = i; redraw())
			b.add_theme_font_size_override("font_size",15)
			b.custom_minimum_size.y = 53
			if portrait: b.custom_minimum_size.x = 180
			options_box.add_child(b)
	else:
		options_box.add_child(text_label("Animación en curso" if busy else "Selecciona una carta",15))
	play_button.disabled = selected < 0 or busy or turn!=0 or winner>=0
	if winner >= 0: coach_text.text = "La partida ha terminado."
	elif not stage_title.is_empty():
		coach_text.text = stage_title+"\n"+stage_detail if coach_on else stage_title
	elif not coach_on: coach_text.text = "Entrenador desactivado. Puedes solicitar una pista si la necesitas."
	elif turn != 0 or busy: coach_text.text = "Observa la carta que juega el rival y recuerda su valor."
	elif scores[0] == 38: coach_text.text = "¡38 que no juega! Busca una caída. "+("Este perfil admite también el cartón." if cfg.carton38 else "La limpia y el cartón no puntúan.")
	elif selected>=0:
		var o = choices[choice_idx]
		coach_text.text = Rules.card_name(selected)+"\n"+Lesson.explain(selected,o,scores[0],cfg)
	else: coach_text.text = "¿Puedes igualar, sumar o iniciar una secuencia? Si no, evita regalar una caída."

func show_hint() -> void:
	if not active or turn!=0 or busy or winner>=0: return
	var move = choose_ai(0,true)
	select_card(move.card)
	for i in range(choices.size()):
		if choices[i].take == move.option.take:
			choice_idx=i
			break
	redraw()
	var reason = Lesson.explain(move.card,move.option,scores[0],cfg)
	if move.option.take.is_empty():
		var known = table.duplicate()
		known.append_array(piles[0]); known.append_array(piles[1]); known.append_array(hands[0])
		var n = 0
		for k in known:
			if Rules.rank(k)==Rules.rank(move.card): n += 1
		reason = "Quedan %d cartas de ese valor fuera de las conocidas. %s" % [4-n,"No hay riesgo de caída directa." if n==4 else "Podrían estar en el mazo o en otras manos."]
	coach_text.text = "PISTA · "+Rules.card_name(move.card)+"\n"+reason+"\nSolo sugerencia: puedes elegir otra jugada."

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11: toggle_fullscreen(); return
		if not active or menu.visible or rules_panel.visible or victory.visible: return
		if event.keycode == KEY_SPACE: human_play(); return
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			var i = event.keycode-KEY_1
			if i < hands[0].size(): select_card(hands[0][i])
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not active or turn!=0 or busy or menu.visible or rules_panel.visible or winner>=0 or (is_instance_valid(settings_panel) and settings_panel.visible): return
		var best = -1
		var distance = 100000.0
		for c in hands[0]:
			var n = card_nodes[c]
			var local_pos = n.to_local(event.position)
			var delta = event.position-n.global_position
			if abs(local_pos.x)<CARD_SIZE.x/2 and abs(local_pos.y)<CARD_SIZE.y/2 and delta.length()<distance:
				distance=delta.length(); best=c
		if best>=0:
			if event.double_click and best==selected and not OS.has_feature("mobile"): human_play()
			else: select_card(best)

func save_match() -> void:
	# Saves only stable turns. An interrupted animation retains the last stable save.
	if not active or winner>=0 or busy or turn!=0: return
	var f = FileAccess.open(SAVE,FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"deck":deck,"hands":hands,"table":table,"piles":piles,"scores":scores,"dealer":dealer,"turn":turn,"last":last,"last_player":last_player,"rounds":rounds,"pending_bonus":pending_bonus,"deal_number":deal_number,"hand_number":hand_number,"history":history,"seats":seats,"profile":profile_id,"level":level,"open_hands":open_hands}))

func int_array(data: Array) -> Array:
	var out = []
	for n in data: out.append(int(n))
	return out

func resume_match() -> void:
	var f = FileAccess.open(SAVE,FileAccess.READ)
	if not f: return
	var d = JSON.parse_string(f.get_as_text())
	if not d is Dictionary or not d.has("deck") or not d.has("hands"): return
	generation += 1
	clear_stage()
	for t in card_tweens.values():
		if t.is_valid(): t.kill()
	deck=int_array(d.deck); table=int_array(d.table); scores=int_array(d.scores)
	hands=[]; piles=[]
	for h in d.hands: hands.append(int_array(h))
	for p in d.piles: piles.append(int_array(p))
	dealer=int(d.dealer); turn=int(d.turn); last=int(d.last); last_player=int(d.last_player)
	rounds=int_array(d.rounds); pending_bonus=int_array(d.pending_bonus)
	deal_number=int(d.deal_number); hand_number=int(d.hand_number); history=d.history
	seats=int(d.seats); profile_id=int(d.profile); cfg=Rules.profile(profile_id); level=int(d.level); open_hands=bool(d.open_hands)
	menu_mode.select(0 if seats==2 else 1); menu_difficulty.select(level); menu_profile.select(profile_id); menu_visible.button_pressed=open_hands
	selected=-1; choices=[]; winner=-1; active=true; busy=false
	menu.hide(); victory.hide(); redraw(); schedule_turn()

func load_stats() -> void:
	var f = FileAccess.open("user://stats.json",FileAccess.READ)
	if f:
		var data = JSON.parse_string(f.get_as_text())
		if data is Dictionary and data.has("played") and data.has("wins"):
			stats={"played":int(data.played),"wins":int(data.wins)}


func local_saying(p: int,c: int,opt: Dictionary) -> String:
	if sayings==0: return ""
	if opt.fall and opt.clean: return "¡Caída y limpia! "+("¡Chucha, qué jugada!" if sayings==2 else "¡Eso merece un canelazo!")
	if opt.fall: return "¡Dos por shunsho!"
	if opt.clean: return "¡Toma para que estudies!"
	if seats==4 and last_player>=0 and last_player%2==p%2 and opt.take.has(last): return "Marido tiene"
	if opt.take.is_empty():
		match Rules.rank(c):
			2: return "La nobleza obliga"
			7: return "Soy machacheño"
			8: return "José me llamo"
		if randf()<.18: return "Cuerito tierno"
	return ""

func load_preferences() -> void:
	var f = FileAccess.open("user://noir_settings.json",FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			pace = clampi(int(d.get("pace",0)),0,2)
			fps_limit = int(d.get("fps",60))
			if fps_limit not in [30,60,120]: fps_limit=60
			sayings = clampi(int(d.get("sayings",1)),0,2)
			vibration = bool(d.get("vibration",true))
			sound_on = bool(d.get("sound",true))

func save_preferences() -> void:
	var f = FileAccess.open("user://noir_settings.json",FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"pace":pace,"fps":fps_limit,"sayings":sayings,"vibration":vibration,"sound":sound_on}))

func make_settings() -> void:
	settings_panel = panel_at(ui,Vector4(.5,.5,.5,.5),Vector4(-320,-330,320,330) if portrait else Vector4(-300,-320,300,320))
	var b = vbox(settings_panel,9)
	b.add_child(text_label("AJUSTES NOIR",32,GOLD))
	b.add_child(text_label("Ritmo y rendimiento",22))
	if portrait:
		pace_button = button("Ritmo: "+PACES[pace],cycle_pace)
		b.add_child(pace_button)
		fps_button = button("FPS: %d" % fps_limit,cycle_fps)
		b.add_child(fps_button)
	else:
		b.add_child(button("Cambiar ritmo",cycle_pace))
		b.add_child(button("Cambiar FPS",cycle_fps))
	var economy = button("Ahorro · 30 FPS",func():
		fps_limit=30
		Engine.max_fps=30
		save_preferences()
		update_ui())
	b.add_child(economy)
	var sound = CheckButton.new()
	sound.text="Sonido"
	sound.button_pressed=sound_on
	sound.toggled.connect(func(value: bool): sound_on=value; save_preferences())
	b.add_child(sound)
	var vib = CheckButton.new()
	vib.text="Vibración táctil"
	vib.button_pressed=vibration
	vib.toggled.connect(func(value: bool): vibration=value; save_preferences())
	b.add_child(vib)
	var trainer = CheckButton.new()
	trainer.text="Explicaciones de Academia"
	trainer.button_pressed=coach_on
	trainer.toggled.connect(func(value: bool):
		coach_on=value
		if not value: reading_paused=false
		update_ui())
	b.add_child(trainer)
	var tone = OptionButton.new()
	for t in ["Mesa silenciosa","Humor quiteño familiar","Picardía adulta"]: tone.add_item(t)
	tone.select(sayings)
	tone.item_selected.connect(func(index: int): sayings=index; save_preferences())
	b.add_child(tone)
	b.add_child(button("Cerrar ajustes",func(): settings_panel.hide()))
	settings_panel.hide()

func check_update() -> void:
	if not update_link.is_empty():
		OS.shell_open(update_link)
		return
	if is_instance_valid(updater): return
	updater = HTTPRequest.new()
	add_child(updater)
	updater.timeout=12
	updater.request_completed.connect(update_result)
	update_status.text="Buscando versión..."
	var err = updater.request("https://api.github.com/repos/AdrianZboss/cuarenta-royal-edition/releases/latest",PackedStringArray(["Accept: application/vnd.github+json"]))
	if err != OK:
		update_status.text="No se pudo consultar. Intenta de nuevo."
		updater.queue_free()
		updater=null

func version_number(v: String) -> int:
	var parts = v.split(".")
	if parts.size()<3: return 0
	return int(parts[0])*1000000+int(parts[1])*1000+int(parts[2])

func update_result(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	updater.queue_free()
	updater=null
	update_status.text="Sin conexión o sin versión disponible."
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200: return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if not data is Dictionary: return
	var tag = str(data.get("tag_name","")).trim_prefix("v").split("-")[0]
	update_status.text="Estás al día · "+VERSION
	if version_number(tag)<=version_number(VERSION): return
	for asset in data.get("assets",[]):
		if asset is Dictionary and asset.get("name","")=="Cuarenta_Monte_Carlo_Android.apk":
			var link = str(asset.get("browser_download_url",""))
			if link.begins_with("https://github.com/AdrianZboss/cuarenta-royal-edition/releases/download/"):
				update_link=link if portrait else str(data.get("html_url",""))
				update_button.text="Descargar versión "+tag
				update_status.text="Nueva versión "+tag+" disponible"
				var dialog=ConfirmationDialog.new()
				dialog.title="Actualización disponible"
				dialog.dialog_text="Cuarenta "+tag+" está disponible.\nDescargar e instalar desde GitHub."
				dialog.confirmed.connect(func(): OS.shell_open(update_link); dialog.queue_free())
				dialog.canceled.connect(dialog.queue_free)
				add_child(dialog)
				dialog.popup_centered()
				return
