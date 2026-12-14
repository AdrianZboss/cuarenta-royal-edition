extends Node2D
const Rules = preload("res://src/rules.gd")
const Lesson = preload("res://src/lesson.gd")
const GOLD = Color("e9c77d")
const VERSION = "0.5.4"
var mobile_preview: Label
var mobile_action_row: HBoxContainer
var mobile_select: OptionButton
var mobile_detail_btn: Button
var mobile_hint_note=""
var audio_voices: Array[AudioStreamPlayer]=[]
var next_voice=0
var ambience: AudioStreamPlayer
var ambience_on=true
var ambience_level=.16
const TutorQuestions=preload("res://src/tutor_questions.gd")
const Tutor=preload("res://src/tutor_panel.gd")
var tutor: Control
var tutor_auto=true
var tutor_prompted=false
var live_faces=true
const Metrics=preload("res://src/metrics.gd")
var decision_time=0.0
var decision_running=false
var decision_hint=false
var match_decisions: Array=[]
var clock_label: Label
var clock_refresh=0.0

const Salon = preload("res://src/salon.gd")
var intro_panel: Control
var history_panel: Control
var archive: Array = []
var match_started = ""
var gesture_velocity = Vector2.ZERO
var gesture_time = 0
var launch_velocity = Vector2.ZERO
var launch_card = -1
var premium_fx = true
var intro_enabled = true
var mobile_capture_label: Label
var table_ambient: ColorRect
const Academy = preload("res://src/academy.gd")
const TableEffects = preload("res://src/table_effects.gd")
const NativeUpdate = preload("res://src/native_update.gd")
var academy: Control
var table_effects: Node2D
var native_update: Control
var update_asset: Dictionary = {}
var score_labels: Array[Label] = []
var score_bars: Array[ProgressBar] = []
var score_tags: Array[Label] = []
var effects_on = true
var swipe_on = true
var touch_card = -1
var touch_index = -1
var touch_start = Vector2.ZERO
var touch_offset = Vector2.ZERO
var touch_dragging = false
const NOIR = preload("res://src/noir.gdshader")
var portrait = false
var mobile_w = 720.0
var mobile_h = 1280.0
var safe_top = 12.0
var safe_bottom = 12.0
var board_top = 180.0
var board_bottom = 840.0
var coach_top = 850.0
var footer_top = 1200.0
var mobile_base: ColorRect
var mobile_felt: Panel
var mobile_header: PanelContainer
var mobile_info: PanelContainer
var mobile_footer: PanelContainer
var mobile_hand_label: Label
var mobile_board_label: Label
var mobile_lesson_scroll: ScrollContainer
var mobile_capture_scroll: ScrollContainer
var sound_button: Button
var sound_check: CheckButton
var volume_level = 0.80
var options_signature = ""
var mobile_resize_pending = false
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
	portrait = OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--layout-test")
	if portrait:
		get_window().content_scale_size = Vector2i(720,1280)
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		if OS.has_feature("mobile"): DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
		measure_mobile()
	else:
		get_window().min_size = Vector2i(1024,600)
	load_preferences()
	Engine.max_fps = fps_limit
	make_world()
	make_ui()
	load_stats()
	load_archive()
	show_menu()
	academy = Academy.new()
	ui.add_child(academy)
	academy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	academy.closed.connect(func(): academy.hide())
	academy.cue.connect(play_sound)
	academy.hide()
	native_update = NativeUpdate.new()
	ui.add_child(native_update)
	native_update.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	native_update.hide()
	tutor=Tutor.new()
	ui.add_child(tutor)
	tutor.closed.connect(func(): tutor.hide())
	tutor.cue.connect(play_sound)
	tutor.hint_used.connect(func(): decision_hint=true)
	tutor.visibility_changed.connect(func():
		if is_instance_valid(coach_panel): coach_panel.visible=not tutor.visible)
	tutor.prepare.connect(prepare_tutor_move)
	tutor.hide()
	position_tutor()
	if portrait:
		get_window().size_changed.connect(request_mobile_resize)
		refresh_mobile.call_deferred()
	if OS.get_cmdline_user_args().has("--layout-test"): return
	if intro_enabled:
		intro_panel=Salon.new()
		ui.add_child(intro_panel)
		intro_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		intro_panel.closed.connect(func(): check_update.call_deferred(),CONNECT_ONE_SHOT)
		intro_panel.play_intro(portrait)
	else:
		check_update.call_deferred()

func make_world() -> void:
	var dimensions = Vector2(mobile_w,mobile_h) if portrait else Vector2(1600,900)
	var base = ColorRect.new()
	base.color = Color("08090d") if portrait else Color("101116")
	base.size = dimensions
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	if portrait: mobile_base = base
	var table_panel = Panel.new()
	table_panel.position = Vector2(12,board_top) if portrait else Vector2(280,112)
	table_panel.size = Vector2(mobile_w-24,board_bottom-board_top) if portrait else Vector2(1040,700)
	var felt = style(Color("15181c"),Color("927544"),48)
	felt.set_border_width_all(2)
	table_panel.add_theme_stylebox_override("panel",felt)
	table_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(table_panel)
	if portrait: mobile_felt = table_panel
	table_ambient=ColorRect.new()
	table_ambient.mouse_filter=Control.MOUSE_FILTER_IGNORE
	table_ambient.position=table_panel.position+Vector2(3,3)
	table_ambient.size=table_panel.size-Vector2(6,6)
	var ambient_mat=ShaderMaterial.new()
	ambient_mat.shader=preload("res://src/felt.gdshader")
	table_ambient.material=ambient_mat
	add_child(table_ambient)
	card_root = Node2D.new()
	card_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(card_root)
	table_effects = TableEffects.new()
	table_effects.z_index=250
	add_child(table_effects)
	table_effects.game=self
	for c in range(40):
		card_textures[c] = load(Rules.card_file(c))
	card_textures[-1] = preload("res://assets/cards/back.png")
	for i in range(6):
		var voice=AudioStreamPlayer.new()
		voice.max_polyphony=1
		add_child(voice)
		audio_voices.append(voice)
	audio=audio_voices[0]
	for id in ["deal","play","capture","fall","clean","combo","win","select","correct","error"]:
		var path="res://assets/audio/casino_"+id+".wav"
		if ResourceLoader.exists(path):
			sound_cache[id]=load(path)
		else:
			var old_id="play" if id in ["select","correct","error"] else id
			sound_cache[id]=load("res://assets/audio/"+old_id+".wav")
	ambience=AudioStreamPlayer.new()
	add_child(ambience)
	if ResourceLoader.exists("res://assets/audio/casino_room.wav"):
		var room=load("res://assets/audio/casino_room.wav").duplicate() as AudioStreamWAV
		room.loop_mode=AudioStreamWAV.LOOP_FORWARD
		room.loop_begin=0
		room.loop_end=int(room.get_length()*room.mix_rate)
		ambience.stream=room
	refresh_sound_mix()

func deck_position() -> Vector2:
	return Vector2(74,board_top+190) if portrait else (Vector2(315,430) if seats==2 else Vector2(365,270))

func pile_position(side: int) -> Vector2:
	if portrait:
		return Vector2(mobile_w-74,board_bottom-268 if side==0 else board_top+190)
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
	mat.set_shader_parameter("face_motion",true)
	mat.set_shader_parameter("figure",Rules.rank(c)>=8)
	mat.set_shader_parameter("phase",float(c)*.173)
	mat.set_shader_parameter("life",1.0 if effects_on and live_faces else 0.0)
	face.material = mat
	var reverse = ShaderMaterial.new()
	reverse.shader = NOIR
	reverse.set_shader_parameter("metal",Vector3(0.93,0.72,0.32))
	reverse.set_shader_parameter("face_motion",false)
	reverse.set_shader_parameter("phase",float(c)*.137)
	reverse.set_shader_parameter("life",1.0 if effects_on else 0.0)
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
	if c==launch_card:
		var start: Vector2=node.position
		var start_angle: float=node.rotation
		var start_scale: Vector2=node.scale
		var bend=Vector2(clampf(launch_velocity.x*.075,-90.0,90.0),-minf(105.0,start.distance_to(pos)*.32))
		t.tween_method(func(f: float):
			var arc=sin(f*PI)
			node.position=start.lerp(pos,f)+bend*arc
			node.rotation=lerpf(start_angle,angle,f)+arc*.12
			node.scale=start_scale.lerp(Vector2.ONE*scale_value,f)*(1.0+arc*.12)
		,0.0,1.0,duration).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		launch_card=-1
		launch_velocity=Vector2.ZERO
	else:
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
			if p == 0 and c == selected: pos.y -= (28 if portrait else 26)
			if p==0 and c==selected and effects_on: target.scale *= 1.045
			place(c,pos,target.angle,p == 0 or open_hands,target.scale,i*.055 if dealing else 0.0,130+i,duration)
	for side in range(2):
		for i in range(piles[side].size()):
			var pos = pile_position(side)
			place(piles[side][i],pos+Vector2(0,-i*.5),0,false,.56,0.0,35+i,duration)
	update_ui()

func hand_target(p: int, i: int, count: int) -> Dictionary:
	var offset = i-(count-1)/2.0
	if portrait:
		var middle = mobile_w/2.0
		if p==0:
			var step = minf(132.0,(mobile_w-160.0)/4.0)
			return {"pos":Vector2(middle+offset*step,board_bottom-105),"angle":0.0,"scale":.96}
		if seats==2 or p==2:
			return {"pos":Vector2(middle-offset*100,board_top+89),"angle":0.0,"scale":.65}
		var side_y = board_top+290.0
		return {"pos":Vector2(70 if p==1 else mobile_w-70,side_y+offset*31),"angle":0.0,"scale":.40}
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
		var upper = board_top+164.0
		var lower = board_bottom-227.0
		var avail = maxf(85.0,lower-upper)
		var width = mobile_w-(230.0 if seats==4 else 170.0)
		var sc = minf(.90,minf(width/(cols*145.0),avail/(lines*197.0)))
		if cards.size()<4: sc=minf(.94,minf(width/(maxi(1,cards.size())*145.0),avail/197.0))
		var dx = 145.0*sc
		var dy = 197.0*sc
		for i in range(cards.size()):
			var row = int(i/cols)
			var n = mini(cols,cards.size()-row*cols)
			var x = mobile_w/2.0+(i%cols-(n-1)/2.0)*dx
			var y = (upper+lower)/2.0+(row-(lines-1)/2.0)*dy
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
	if is_instance_valid(table_effects): table_effects.clear_bursts()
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
	read_button.text = ("Seguir" if reading_paused else "Pausa") if portrait else ("Continuar explicación" if reading_paused else "Pausar explicación")

func wait_reading(duration: float, token: int) -> void:
	# Time only advances while the explanation is not paused. No blocking main thread.
	reading = true
	reading_paused = false
	read_button.text = "Pausa" if portrait else "Pausar explicación"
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

func measure_mobile() -> void:
	var physical = Vector2(get_window().size)
	if physical.x<=0 or physical.y<=0: return
	var factor = minf(physical.x/720.0,physical.y/1280.0)
	mobile_w = maxf(720.0,physical.x/factor)
	mobile_h = maxf(1280.0,physical.y/factor)
	safe_top = 12.0
	safe_bottom = 12.0
	var screen = DisplayServer.screen_get_size()
	var safe = DisplayServer.get_display_safe_area()
	if safe.size.x>0 and safe.size.y>0 and absf(float(screen.y)-physical.y)<100.0:
		safe_top = clampf(float(safe.position.y)/factor+8.0,12.0,96.0)
		safe_bottom = clampf(float(screen.y-safe.end.y)/factor+8.0,12.0,80.0)
	layout_mobile_zones()

func mobile_zone_height(control: Control, floor_height: float) -> float:
	if not is_instance_valid(control): return floor_height
	return maxf(floor_height,ceilf(control.get_combined_minimum_size().y)+6.0)

func mobile_header_height() -> float:
	return mobile_zone_height(mobile_header,168.0)

func mobile_info_height() -> float:
	return mobile_zone_height(mobile_info,60.0)

func mobile_footer_height() -> float:
	return mobile_zone_height(mobile_footer,90.0)

func layout_mobile_zones() -> void:
	# Allocate from the measured controls and then place the table in the remainder.
	# Floors also cover delayed font/theme updates on mobile and headless tests.
	footer_top = mobile_h-safe_bottom-mobile_footer_height()
	coach_top = footer_top-12.0-mobile_zone_height(coach_panel,clampf(mobile_h*.224,352.0,390.0))
	board_top = safe_top+mobile_header_height()+8.0+mobile_info_height()+8.0
	board_bottom = coach_top-12.0

func set_mobile_rect(control: Control, rect: Rect2) -> void:
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.position=rect.position
	control.size=rect.size

func request_mobile_resize() -> void:
	mobile_resize_pending=true
	if not busy or not active: refresh_mobile.call_deferred()

func refresh_mobile() -> void:
	if not portrait or not is_instance_valid(mobile_header): return
	if busy and active:
		mobile_resize_pending=true
		return
	mobile_resize_pending=false
	measure_mobile()
	apply_mobile_rects()
	if active: redraw(false,.16)

func apply_mobile_rects() -> void:
	layout_mobile_zones()
	mobile_base.size=Vector2(mobile_w,mobile_h)
	mobile_felt.position=Vector2(12,board_top)
	mobile_felt.size=Vector2(mobile_w-24,board_bottom-board_top)
	table_ambient.position=mobile_felt.position+Vector2(3,3)
	table_ambient.size=mobile_felt.size-Vector2(6,6)
	set_mobile_rect(mobile_header,Rect2(12,safe_top,mobile_w-24,mobile_header_height()))
	set_mobile_rect(mobile_info,Rect2(18,safe_top+mobile_header_height()+8.0,mobile_w-36,mobile_info_height()))
	set_mobile_rect(coach_panel,Rect2(12,coach_top,mobile_w-24,footer_top-coach_top-12))
	set_mobile_rect(mobile_footer,Rect2(12,footer_top,mobile_w-24,mobile_footer_height()))
	set_mobile_rect(mobile_hand_label,Rect2(0,board_bottom-252,mobile_w,25))
	set_mobile_rect(mobile_board_label,Rect2(0,board_top+5,mobile_w,21))
	set_mobile_rect(fx,Rect2(12,board_top+153,mobile_w-24,36))
	position_tutor()

func compact_mobile_button(b: BaseButton) -> void:
	for state in ["normal","hover","pressed","disabled","focus"]:
		var inherited=b.get_theme_stylebox(state)
		if inherited is StyleBoxFlat:
			var st=inherited.duplicate() as StyleBoxFlat
			st.content_margin_top=4
			st.content_margin_bottom=4
			st.content_margin_left=10
			st.content_margin_right=10
			b.add_theme_stylebox_override(state,st)

func make_portrait_ui() -> void:
	ui.theme.default_font_size = 23
	mobile_header = panel_at(ui,Vector4.ZERO,Vector4(12,safe_top,mobile_w-12,safe_top+120))
	mobile_header.add_theme_stylebox_override("panel",style(Color("101116"),Color("332c22"),14))
	var header_col = vbox(mobile_header,5)
	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation",8)
	header_col.add_child(header)
	var brand = text_label("CUARENTA  ·  NOIR",22,GOLD)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.clip_text=true
	header.add_child(brand)
	clock_label=text_label("00.0 s",21,Color("b6bfc9"))
	clock_label.clip_text=true
	clock_label.custom_minimum_size.x=100
	clock_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(clock_label)
	var menu_btn=button("Menú",show_menu)
	menu_btn.custom_minimum_size.y=40
	menu_btn.add_theme_font_size_override("font_size",20)
	compact_mobile_button(menu_btn)
	header.add_child(menu_btn)
	score_text = text_label("",18)
	score_text.hide()
	header_col.add_child(score_text)
	var score_row = HBoxContainer.new()
	score_row.add_theme_constant_override("separation",14)
	header_col.add_child(score_row)
	for side in range(2):
		var group = vbox(score_row,1)
		group.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var top_line=HBoxContainer.new()
		group.add_child(top_line)
		var tag=text_label("TÚ" if side==0 else "RIVAL",19,GOLD if side==0 else Color("cdd4e1"))
		tag.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		top_line.add_child(tag)
		score_tags.append(tag)
		var number=text_label("00 / 40",31,GOLD if side==0 else Color("e2e6ef"))
		top_line.add_child(number)
		score_labels.append(number)
		var bar=ProgressBar.new()
		bar.max_value=40.0
		bar.show_percentage=false
		bar.custom_minimum_size.y=8
		var track=StyleBoxFlat.new()
		track.bg_color=Color("30313a")
		track.set_corner_radius_all(4)
		bar.add_theme_stylebox_override("background",track)
		var fill=StyleBoxFlat.new()
		fill.bg_color=GOLD if side==0 else Color("a8b5cc")
		fill.set_corner_radius_all(4)
		bar.add_theme_stylebox_override("fill",fill)
		group.add_child(bar)
		score_bars.append(bar)
	mobile_info = panel_at(ui,Vector4.ZERO,Vector4(18,safe_top+128,mobile_w-18,safe_top+168))
	var transparent=StyleBoxEmpty.new()
	mobile_info.add_theme_stylebox_override("panel",transparent)
	var ib = vbox(mobile_info,0)
	status_text = text_label("",18,Color("b3b1b0"))
	status_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status_text.clip_text=true
	status_text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	ib.add_child(status_text)
	log_text = RichTextLabel.new()
	ui.add_child(log_text)
	log_text.hide()
	mobile_board_label = text_label("Q U I T O   •   N O I R",17,Color("a08a5c"))
	mobile_board_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mobile_board_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(mobile_board_label)
	mobile_hand_label = text_label("T U   M A N O",19,GOLD)
	mobile_hand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mobile_hand_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(mobile_hand_label)
	coach_panel = panel_at(ui,Vector4.ZERO,Vector4(12,coach_top,mobile_w-12,footer_top-10))
	coach_panel.add_theme_stylebox_override("panel",style(Color("111218"),Color("3d3426"),14))
	coach_panel.clip_contents=true
	var cb = vbox(coach_panel,6)
	var line = HBoxContainer.new()
	line.add_theme_constant_override("separation",6)
	cb.add_child(line)
	turn_text = text_label("",19,GOLD)
	turn_text.clip_text = true
	turn_text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	turn_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(turn_text)
	for title in ["Pista","Tutor","Detalle"]:
		var callback=show_hint if title=="Pista" else show_coach_detail if title=="Tutor" else show_full_analysis
		var b=button(title,callback)
		b.add_theme_font_size_override("font_size",18)
		b.custom_minimum_size=Vector2(82,42)
		compact_mobile_button(b)
		line.add_child(b)
	read_button = button("Pausa",toggle_reading)
	read_button.add_theme_font_size_override("font_size",16)
	read_button.custom_minimum_size=Vector2(76,42)
	compact_mobile_button(read_button)
	line.add_child(read_button)
	read_button.hide()
	# Full explanation is retained separately; only a bounded summary is drawn.
	coach_text=text_label("",20)
	coach_text.hide()
	cb.add_child(coach_text)
	mobile_preview=text_label("",20)
	mobile_preview.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	mobile_preview.clip_text=true
	mobile_preview.max_lines_visible=2
	mobile_preview.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	mobile_preview.custom_minimum_size.y=56
	mobile_preview.size_flags_vertical=Control.SIZE_FILL
	cb.add_child(mobile_preview)
	mobile_action_row=HBoxContainer.new()
	mobile_action_row.add_theme_constant_override("separation",10)
	cb.add_child(mobile_action_row)
	mobile_capture_label=text_label("CAPTURA",15,Color("b8a17b"))
	mobile_capture_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	mobile_action_row.add_child(mobile_capture_label)
	mobile_select=OptionButton.new()
	mobile_select.fit_to_longest_item=false
	mobile_select.clip_text=true
	mobile_select.add_theme_font_size_override("font_size",18)
	mobile_select.custom_minimum_size.y=48
	compact_mobile_button(mobile_select)
	mobile_select.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	mobile_action_row.add_child(mobile_select)
	mobile_select.item_selected.connect(func(i: int):
		if i>=0 and i<choices.size():
			choice_idx=i
			redraw(false,.12))
	options_box=HBoxContainer.new()
	options_box.hide()
	cb.add_child(options_box)
	var gap=Control.new()
	gap.size_flags_vertical=Control.SIZE_EXPAND_FILL
	cb.add_child(gap)
	play_button = button("JUGAR CARTA",human_play)
	play_button.custom_minimum_size.y = 58
	play_button.add_theme_font_size_override("font_size",21)
	compact_mobile_button(play_button)
	var primary_style=style(Color("b38a48"),Color("f0d59a"),12)
	primary_style.content_margin_top=4
	primary_style.content_margin_bottom=4
	play_button.add_theme_stylebox_override("normal",primary_style)
	play_button.add_theme_color_override("font_color",Color("110e0a"))
	play_button.add_theme_color_override("font_hover_color",Color("110e0a"))
	cb.add_child(play_button)
	mobile_footer = panel_at(ui,Vector4.ZERO,Vector4(12,footer_top,mobile_w-12,mobile_h-safe_bottom))
	var br = HBoxContainer.new()
	br.add_theme_constant_override("separation",8)
	mobile_footer.add_child(br)
	mobile_footer.add_theme_stylebox_override("panel",style(Color("101116"),Color("332c22"),12))
	var word = text_label("NOIR "+VERSION,16,GOLD)
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	br.add_child(word)
	sound_button=button("Sonido",toggle_sound)
	sound_button.add_theme_font_size_override("font_size",20)
	br.add_child(sound_button)
	br.add_child(button("Historial",show_history))
	br.add_child(button("Reglas",func(): rules_panel.visible=not rules_panel.visible))
	for child in br.get_children():
		if child is Button:
			child.add_theme_font_size_override("font_size",19)
			compact_mobile_button(child)
	fx = text_label("",28,GOLD)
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
	refresh_mobile()

func toggle_sound() -> void:
	sound_on=not sound_on
	refresh_sound_mix()
	if is_instance_valid(sound_check): sound_check.set_pressed_no_signal(sound_on)
	save_preferences()
	update_ui()
	if sound_on: play_sound("play")

func show_history() -> void:
	if is_instance_valid(history_panel):
		history_panel.queue_free()
	history_panel=Salon.new()
	ui.add_child(history_panel)
	history_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	history_panel.show_journal(history.duplicate(),archive.duplicate(true),stats.duplicate(),scores.duplicate(),portrait)

func make_menu() -> void:
	menu = panel_at(ui,Vector4(.5,.5,.5,.5),Vector4(-328,-550,328,550) if portrait else Vector4(-320,-435,320,435))
	var menu_scroll=ScrollContainer.new()
	menu_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	menu.add_child(menu_scroll)
	var box = vbox(menu_scroll,13)
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var head = text_label("CUARENTA",58,GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var sub = text_label("Q U I T O   N O I R   /   V 0.5.4",20,GOLD)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	box.add_child(text_label("El salón privado de naipes ecuatorianos",18))
	var learn=button("ACADEMIA  ·  ENTRENAR",open_academy)
	learn.custom_minimum_size.y=70
	learn.add_theme_stylebox_override("normal",style(Color("b38a48"),GOLD,12))
	learn.add_theme_color_override("font_color",Color("120e08"))
	box.add_child(learn)
	box.add_child(text_label("PARTIDA LIBRE",18,GOLD))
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
	menu_visible.text = "Ver cartas del rival (práctica)" if portrait else "Mostrar cartas de los rivales (entrenamiento)"
	box.add_child(menu_visible)
	box.add_child(button("COMENZAR PARTIDA",start_match))
	resume_button = button("Continuar partida guardada",resume_match)
	box.add_child(resume_button)
	box.add_child(button("Ajustes",func(): settings_panel.show()))
	box.add_child(button("Historial y estadísticas",show_history))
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
	if is_instance_valid(tutor): tutor.hide()
	decision_running=false
	touch_card=-1
	touch_index=-1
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
	if is_instance_valid(tutor): tutor.hide()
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
	match_decisions=[]
	decision_running=false
	match_started=Time.get_datetime_string_from_system(false,true)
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
		var spread = 22.0 if portrait else 48.0
		var offset = -spread if i<20 else spread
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
			play_sound("deal")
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
	if history.size() > 600: history.pop_front()

func award(side: int, pts: int) -> void:
	if pts <= 0 or winner >= 0: return
	var gained=mini(40-scores[side],pts)
	scores[side] = mini(40,scores[side]+pts)
	update_ui()
	if portrait and effects_on and score_labels.size()==2:
		var number=score_labels[side]
		number.pivot_offset=number.size/2.0
		var glow=create_tween()
		number.scale=Vector2.ONE*1.12
		number.modulate=Color("fff6c9")
		glow.tween_property(number,"scale",Vector2.ONE,.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		glow.parallel().tween_property(number,"modulate",Color.WHITE,.45)
		table_effects.burst(Vector2(mobile_w/2.0,board_top+148),GOLD if side==0 else Color("dce6ff"),true)
		flash(("TÚ" if side==0 else "RIVAL")+"  +"+str(gained)+" PUNTOS")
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
	archive_match(side)
	victory_text.text = ("¡CUARENTA!\nVICTORIA REAL" if side == 0 else "FIN DE LA PARTIDA\nGANA EL RIVAL") + "\n%d  :  %d\nVictorias: %d / %d" % [scores[0],scores[1],stats.wins,stats.played]
	if not match_decisions.is_empty():
		var total=0.0
		for d in match_decisions: total+=float(d.get("seconds",0.0))
		victory_text.text+="\n%.1f s por jugada · %d decisiones" % [total/match_decisions.size(),match_decisions.size()]
	decision_running=false
	victory.show()
	play_sound("win")
	update_ui()

func play_sound(id: String) -> void:
	if not sound_on or volume_level<=0.0 or not sound_cache.has(id): return
	var voice: AudioStreamPlayer=audio_voices[next_voice]
	for v in audio_voices:
		if not v.playing:
			voice=v
			break
	next_voice=(next_voice+1)%audio_voices.size()
	voice.stream=sound_cache[id]
	voice.volume_db=linear_to_db(maxf(volume_level,.001))-3.0
	voice.pitch_scale=randf_range(.94,1.06) if id in ["play","deal","capture","select"] else 1.0
	voice.play()

func refresh_sound_mix() -> void:
	for voice in audio_voices:
		voice.volume_db=linear_to_db(maxf(volume_level,.001))-3.0
		if not sound_on or volume_level<=0.0: voice.stop()
	if not is_instance_valid(ambience): return
	ambience.volume_db=linear_to_db(maxf(volume_level*ambience_level,.0001))-5.0
	if sound_on and ambience_on and volume_level>0.0 and ambience_level>0.0 and ambience.stream!=null:
		if not ambience.playing: ambience.play()
	elif ambience.playing: ambience.stop()

func flash(s: String) -> void:
	if is_instance_valid(fx_tween): fx_tween.kill()
	fx.text = s
	fx.modulate = Color(1,1,1,1)
	fx.pivot_offset=fx.size/2.0
	fx.scale=Vector2.ONE*.86 if effects_on else Vector2.ONE
	fx.show()
	fx_tween = create_tween()
	if effects_on: fx_tween.tween_property(fx,"scale",Vector2.ONE,.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fx_tween.tween_interval(timing(1.8,1.0,.3))
	fx_tween.tween_property(fx,"modulate:a",0.0,timing(.35,.3,.18))
	fx_tween.tween_callback(fx.hide)

func is_enemy(p: int) -> bool:
	return last_player >= 0 and last_player%2 != p%2

func schedule_turn(delay: float = .35) -> void:
	if winner >= 0 or menu.visible: return
	if portrait and mobile_resize_pending:
		busy=false
		refresh_mobile()
	clear_stage()
	if turn == 0:
		busy = false
		decision_time=0.0
		mobile_hint_note=""
		decision_hint=false
		decision_running=true
		tutor_prompted=false
		update_ui()
		save_match()
		if coach_on and tutor_auto and pace==0:
			auto_tutor.call_deferred(generation)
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
	var travel = timing(.78,.60,.24)
	if p==0 and portrait and launch_card==c:
		travel=clampf(480.0/maxf(550.0,launch_velocity.length()),.30,.64)
	elif effects_on and premium_fx:
		launch_card=c
		launch_velocity=Vector2(0,-350)
	layout_table(displayed,travel,c)
	if effects_on: table_effects.follow_card(c,travel)
	await get_tree().create_timer(travel+.04).timeout
	if token != generation: return
	play_sound("play")
	if effects_on and card_nodes.has(c): table_effects.burst(card_nodes[c].position,Color("e9c77d"),false)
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
		if effects_on:
			var caption = "CAÍDA + LIMPIA" if opt.fall and opt.clean else "CAÍDA" if opt.fall else "LIMPIA" if opt.clean else "SECUENCIA" if opt.take.size()>opt.base.size() else "SUMA" if opt.base.size()>1 else "IGUALDAD"
			flash(caption+("  +"+str(opt.points) if opt.points>0 else "  ·  CARTÓN"))
			for k in [c]+opt.take:
				if card_nodes.has(k): table_effects.burst(card_nodes[k].position,Color("ffd17a") if opt.points>0 else Color("a8e6dc"),opt.points>0)
		if opt.fall and opt.clean: play_sound("combo")
		elif opt.fall: play_sound("fall")
		elif opt.clean: play_sound("clean")
		else: play_sound("capture")
		await wait_reading(timing(3.35,1.8,.40) if coach_on else timing(1.55,1.0,.32),token)
		if token != generation: return
		stage("RECOGIENDO", "%s recoge %d cartas para su cartón. %d puntos por esta jugada." % [names[p],opt.take.size()+1,opt.points],names[p])
		var sweep = timing(1.06,.78,.28)
		var stagger = timing(.10,.065,.025)
		var captured = opt.take.duplicate()
		captured.append(c)
		var pile_pos = pile_position(p%2)
		for i in range(captured.size()):
			if effects_on and premium_fx: table_effects.follow_card(captured[i],sweep+i*stagger)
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
	if selected!=c: play_sound("select")
	mobile_hint_note=""
	selected = c
	choices = Rules.options(c,table,last,is_enemy(0),scores[0],cfg)
	choices.sort_custom(func(a,b): return a.points*20+a.take.size() > b.points*20+b.take.size())
	choice_idx = 0
	redraw()

func human_play() -> void:
	if is_instance_valid(tutor) and tutor.visible: return
	if selected < 0 or choices.is_empty() or busy or turn != 0 or winner >= 0 or menu.visible or rules_panel.visible or (is_instance_valid(settings_panel) and settings_panel.visible): return
	record_decision(selected,choices[choice_idx])
	await execute_move(0,selected,choices[choice_idx])

func update_ui() -> void:
	if not is_instance_valid(score_text): return
	score_text.text = ("%s %02d  ·  RIVAL %02d" if portrait else "%s  %02d / 40     •     RIVAL  %02d / 40") % ["EQUIPO" if seats==4 else "TÚ",scores[0],scores[1]]
	if score_labels.size()==2:
		score_tags[0].text="EQUIPO" if seats==4 else "TÚ"
		for side in range(2):
			score_labels[side].text="%02d / 40" % scores[side]
			score_bars[side].value=scores[side]
	if is_instance_valid(pace_button):
		pace_button.text = "Ritmo: "+PACES[pace]
		pace_button.disabled = busy and active and not menu.visible
	if is_instance_valid(fps_button): fps_button.text = "FPS: %d" % fps_limit
	if is_instance_valid(sound_button): sound_button.text = "Sonido ✓" if sound_on else "Silencio"
	if not active: return
	status_text.text = "%s\nVuelta %d · Reparto %d\nReparte: %s\nMazo: %d\nCartón: %d / %d\nMesa: %d cartas" % [cfg.name,hand_number,deal_number,names[dealer],deck.size(),piles[0].size(),piles[1].size(),table.size()]
	if portrait:
		status_text.text = "Reparto %d   ·   Mazo %d   ·   Cartón %d / %d" % [deal_number,deck.size(),piles[0].size(),piles[1].size()]
	log_text.text = "\n\n".join(PackedStringArray(history))
	var turn_caption = "PARTIDA TERMINADA" if winner>=0 else (stage_actor+" · " if not stage_actor.is_empty() else "")+stage_title if not stage_title.is_empty() else "TU TURNO · elige carta" if turn==0 and not busy else "Juega %s…" % names[turn]
	turn_text.text = turn_caption if portrait else turn_caption+"   |   "+("Sonido" if sound_on else "Silencio")
	var signature = str(selected)+":"+str(choice_idx)+":"+str(choices)+":"+str(busy)
	if options_signature!=signature:
		var selection_changed = not options_signature.begins_with(str(selected)+":")
		options_signature=signature
		if portrait:
			mobile_select.clear()
			for o in choices:
				mobile_select.add_item(compact_capture(o))
			if not choices.is_empty(): mobile_select.select(clampi(choice_idx,0,choices.size()-1))
		else:
			for n in options_box.get_children():
				options_box.remove_child(n)
				n.queue_free()
			if selected>=0 and not choices.is_empty():
				for i in range(choices.size()):
					var o=choices[i]
					var desc=("● " if i==choice_idx else "○ ")+o.desc+"\n"+(Rules.names(o.take) if not o.take.is_empty() else "Sin captura")+"  +"+str(o.points)
					var btn=button(desc,func(): choice_idx=i; redraw())
					btn.add_theme_font_size_override("font_size",15)
					options_box.add_child(btn)
			else: options_box.add_child(text_label("Selecciona una carta",15))
	if portrait:
		mobile_action_row.visible=selected>=0 and not busy and not choices.is_empty()
	play_button.disabled = selected < 0 or busy or turn!=0 or winner>=0
	var previous_lesson = coach_text.text
	if winner >= 0: coach_text.text = "La partida ha terminado."
	elif not stage_title.is_empty():
		coach_text.text = stage_title+"\n"+stage_detail if coach_on else stage_title
	elif not coach_on: coach_text.text = "Entrenador desactivado. Puedes solicitar una pista si la necesitas."
	elif turn != 0 or busy: coach_text.text = "Observa la carta que juega el rival y recuerda su valor."
	elif scores[0] == 38: coach_text.text = "¡38 que no juega! Busca una caída. "+("Este perfil admite también el cartón." if cfg.carton38 else "La limpia y el cartón no puntúan.")
	elif selected>=0:
		var o = choices[choice_idx]
		coach_text.text = Rules.card_name(selected)+"\n"+Lesson.explain(selected,o,scores[0],cfg)
	else: coach_text.text = "¿Qué puedes hacer con tu mano? Piensa primero. Usa Tutor para una pregunta o Pista si necesitas ayuda." if coach_on else "Elige una carta para jugar."
	if portrait: refresh_preview()

func compact_capture(o: Dictionary) -> String:
	if o.take.is_empty(): return "Dejar en mesa  ·  +0"
	var name="Caída + limpia" if o.fall and o.clean else "Caída" if o.fall else "Limpia" if o.clean else "Secuencia" if o.take.size()>o.base.size() else "Suma" if o.base.size()>1 else "Igualdad"
	return "%s  ·  +%d  ·  %d cartas" % [name,o.points,o.take.size()+1]

func refresh_preview() -> void:
	if not is_instance_valid(mobile_preview): return
	if not mobile_hint_note.is_empty(): mobile_preview.text=mobile_hint_note
	elif not stage_title.is_empty(): mobile_preview.text=stage_title+" · Consulta Detalle para leer más."
	elif winner>=0: mobile_preview.text="Partida terminada."
	elif selected>=0 and not choices.is_empty():
		mobile_preview.text=Rules.card_name(selected)+"  ·  "+compact_capture(choices[choice_idx])
	elif turn==0 and not busy: mobile_preview.text="¿Qué carta elegirías y por qué? Toca Tutor para razonar."
	else: mobile_preview.text="Observa la última carta rival."

func show_hint() -> void:
	if not can_touch_card(): return
	decision_hint=true
	show_coach_detail()
	if tutor.visible: tutor.give_hint()

func show_full_analysis() -> void:
	if not is_instance_valid(tutor) or menu.visible: return
	position_tutor()
	tutor.open_explanation(coach_text.text)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11: toggle_fullscreen(); return
		if not active or menu.visible or rules_panel.visible or victory.visible or (is_instance_valid(tutor) and tutor.visible): return
		if event.keycode == KEY_SPACE: human_play(); return
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			var i = event.keycode-KEY_1
			if i < hands[0].size(): select_card(hands[0][i])
	if not portrait and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not can_touch_card(): return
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
		f.store_string(JSON.stringify({"deck":deck,"hands":hands,"table":table,"piles":piles,"scores":scores,"dealer":dealer,"turn":turn,"last":last,"last_player":last_player,"rounds":rounds,"pending_bonus":pending_bonus,"deal_number":deal_number,"hand_number":hand_number,"history":history,"match_started":match_started,"decisions":match_decisions,"seats":seats,"profile":profile_id,"level":level,"open_hands":open_hands}))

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
	match_started=str(d.get("match_started",Time.get_datetime_string_from_system(false,true)))
	match_decisions=d.get("decisions",[])
	decision_running=false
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
			volume_level = clampf(float(d.get("volume",0.80)),0.0,1.0)
			effects_on=bool(d.get("effects",true))
			swipe_on=bool(d.get("swipe",true))
			premium_fx=bool(d.get("premium_fx",true))
			intro_enabled=bool(d.get("intro",true))
			tutor_auto=bool(d.get("tutor_auto",true))
			live_faces=bool(d.get("live_faces",true))
			ambience_on=bool(d.get("ambience_on",true))
			ambience_level=clampf(float(d.get("ambience_level",.16)),0.0,1.0)

func save_preferences() -> void:
	var f = FileAccess.open("user://noir_settings.json",FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"pace":pace,"fps":fps_limit,"sayings":sayings,"vibration":vibration,"sound":sound_on,"volume":volume_level,"effects":effects_on,"swipe":swipe_on,"premium_fx":premium_fx,"intro":intro_enabled,"tutor_auto":tutor_auto,"live_faces":live_faces,"ambience_on":ambience_on,"ambience_level":ambience_level}))

func make_settings() -> void:
	settings_panel = panel_at(ui,Vector4(.5,.5,.5,.5),Vector4(-320,-490,320,490) if portrait else Vector4(-300,-420,300,420))
	var setting_scroll=ScrollContainer.new()
	setting_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	settings_panel.add_child(setting_scroll)
	var b = vbox(setting_scroll,11)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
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
	sound_check = CheckButton.new()
	sound_check.text="Sonido"
	sound_check.button_pressed=sound_on
	sound_check.toggled.connect(func(value: bool):
		sound_on=value
		refresh_sound_mix()
		save_preferences()
		update_ui()
		if value: play_sound("play"))
	b.add_child(sound_check)
	var volume_row=HBoxContainer.new()
	b.add_child(volume_row)
	var volume_text=text_label("Volumen %d%%" % int(volume_level*100),20)
	volume_row.add_child(volume_text)
	volume_slider=HSlider.new()
	volume_slider.min_value=0.0
	volume_slider.max_value=1.0
	volume_slider.step=.05
	volume_slider.value=volume_level
	volume_slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	volume_slider.custom_minimum_size=Vector2(180,42)
	volume_row.add_child(volume_slider)
	volume_slider.value_changed.connect(func(value: float):
		volume_level=value
		refresh_sound_mix()
		volume_text.text="Volumen %d%%" % int(value*100)
		save_preferences())
	volume_slider.drag_ended.connect(func(_changed: bool): play_sound("play"))
	var room_toggle=CheckButton.new()
	room_toggle.text="Ambiente de salón"
	room_toggle.button_pressed=ambience_on
	room_toggle.toggled.connect(func(value: bool): ambience_on=value; refresh_sound_mix(); save_preferences())
	b.add_child(room_toggle)
	var room_row=HBoxContainer.new()
	b.add_child(room_row)
	var room_text=text_label("Ambiente %d%%" % int(ambience_level*100),19)
	room_row.add_child(room_text)
	var room_slider=HSlider.new()
	room_slider.min_value=0.0
	room_slider.max_value=1.0
	room_slider.step=.05
	room_slider.value=ambience_level
	room_slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	room_slider.custom_minimum_size=Vector2(160,42)
	room_row.add_child(room_slider)
	room_slider.value_changed.connect(func(value: float):
		ambience_level=value
		room_text.text="Ambiente %d%%" % int(value*100)
		refresh_sound_mix()
		save_preferences())
	var vib = CheckButton.new()
	vib.text="Vibración táctil"
	vib.button_pressed=vibration
	vib.toggled.connect(func(value: bool): vibration=value; save_preferences())
	b.add_child(vib)
	var light=CheckButton.new()
	light.text="Efectos luminosos"
	light.button_pressed=effects_on
	light.toggled.connect(func(value: bool): effects_on=value; sync_card_effects(); save_preferences())
	b.add_child(light)
	var premium=CheckButton.new()
	premium.text="Efectos de lujo · estelas y brillo"
	premium.button_pressed=premium_fx
	premium.toggled.connect(func(value: bool): premium_fx=value; save_preferences())
	b.add_child(premium)
	var living=CheckButton.new()
	living.text="Naipes vivos · figuras y destellos"
	living.button_pressed=live_faces
	living.toggled.connect(func(value: bool): live_faces=value; sync_card_effects(); save_preferences())
	b.add_child(living)
	var guided=CheckButton.new()
	guided.text="Preguntas automáticas (ritmo Academia)"
	guided.button_pressed=tutor_auto
	guided.toggled.connect(func(value: bool): tutor_auto=value; save_preferences())
	b.add_child(guided)
	var opening=CheckButton.new()
	opening.text="Intro cinematográfica"
	opening.button_pressed=intro_enabled
	opening.toggled.connect(func(value: bool): intro_enabled=value; save_preferences())
	b.add_child(opening)
	if portrait:
		var gesture=CheckButton.new()
		gesture.text="Lanzar cartas con el dedo"
		gesture.button_pressed=swipe_on
		gesture.toggled.connect(func(value: bool): swipe_on=value; save_preferences())
		b.add_child(gesture)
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
		open_update_download()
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
				update_asset=asset.duplicate()
				update_asset["version"]=tag
				update_button.text="Descargar versión "+tag
				update_status.text="Nueva versión "+tag+" disponible"
				var dialog=ConfirmationDialog.new()
				dialog.title="Actualización disponible"
				dialog.dialog_text="Cuarenta "+tag+" está disponible.\n"+("Descargar dentro del juego." if portrait else "Ver publicación en GitHub.")
				dialog.confirmed.connect(func(): open_update_download(); dialog.queue_free())
				dialog.canceled.connect(dialog.queue_free)
				add_child(dialog)
				dialog.popup_centered()
				return


func open_academy() -> void:
	if not is_instance_valid(academy): return
	academy.living_cards=live_faces and effects_on
	academy.open_course(portrait)

func open_update_download() -> void:
	if portrait and is_instance_valid(native_update):
		native_update.open_download(update_asset)
	else:
		OS.shell_open(update_link)

func can_touch_card() -> bool:
	return active and turn==0 and not busy and winner<0 and not menu.visible and not rules_panel.visible and not settings_panel.visible and not victory.visible and (not is_instance_valid(academy) or not academy.visible) and (not is_instance_valid(native_update) or not native_update.visible) and (not is_instance_valid(history_panel) or not history_panel.visible) and (not is_instance_valid(intro_panel) or not intro_panel.visible) and (not is_instance_valid(tutor) or not tutor.visible)

func card_at_point(pos: Vector2) -> int:
	var best=-1
	var distance=INF
	for c in hands[0]:
		if not card_nodes.has(c): continue
		var node=card_nodes[c]
		var local_pos=node.to_local(pos)
		var delta=pos-node.global_position
		if absf(local_pos.x)<CARD_SIZE.x/2.0 and absf(local_pos.y)<CARD_SIZE.y/2.0 and delta.length()<distance:
			distance=delta.length()
			best=c
	return best

func _input(event: InputEvent) -> void:
	if not portrait: return
	if event is InputEventScreenTouch:
		if event.pressed:
			if touch_index>=0 or not can_touch_card(): return
			var c=card_at_point(event.position)
			if c<0: return
			touch_index=event.index
			touch_card=c
			touch_start=event.position
			gesture_velocity=Vector2.ZERO
			gesture_time=Time.get_ticks_msec()
			touch_offset=card_nodes[c].position-event.position
			touch_dragging=false
			if selected!=c: select_card(c)
			if vibration: Input.vibrate_handheld(15)
			get_viewport().set_input_as_handled()
		elif event.index==touch_index:
			var c=touch_card
			var upward=touch_start.y-event.position.y
			var fresh=Time.get_ticks_msec()-gesture_time<170
			var flick=fresh and gesture_velocity.y < -420.0 and upward>32.0
			var drop=upward>78.0 and event.position.y<board_bottom-133.0
			var launch=touch_dragging and not event.canceled and can_touch_card() and selected==c and (flick or drop)
			touch_index=-1
			touch_card=-1
			touch_dragging=false
			get_viewport().set_input_as_handled()
			if launch:
				launch_card=c
				launch_velocity=gesture_velocity if fresh else Vector2(0,-320)
				human_play()
			elif can_touch_card():
				redraw(false,.18)
	elif event is InputEventScreenDrag and event.index==touch_index and touch_card>=0 and swipe_on and can_touch_card():
		var node=card_nodes[touch_card]
		if not touch_dragging and event.position.distance_to(touch_start)>8.0:
			touch_dragging=true
			if card_tweens.has(touch_card) and card_tweens[touch_card].is_valid(): card_tweens[touch_card].kill()
		if touch_dragging:
			gesture_velocity=gesture_velocity.lerp(event.velocity,.60)
			gesture_time=Time.get_ticks_msec()
			var target=event.position+touch_offset
			node.position=Vector2(clampf(target.x,75.0,mobile_w-75.0),clampf(target.y,board_top+100.0,board_bottom-90.0))
			node.rotation=clampf(gesture_velocity.x*.00020,-.20,.20)
			node.scale=Vector2.ONE*.995
			node.z_index=235
			if effects_on: table_effects.drag_position=node.position
		get_viewport().set_input_as_handled()


func load_archive() -> void:
	var f=FileAccess.open("user://noir_journal.json",FileAccess.READ)
	if f:
		var data=JSON.parse_string(f.get_as_text())
		if data is Array: archive=data

func archive_match(side: int) -> void:
	archive.push_front({"date":Time.get_datetime_string_from_system(false,true),"started":match_started,"won":side==0,"scores":scores.duplicate(),"mode":"Duelo" if seats==2 else "Parejas","profile":cfg.name,"difficulty":["Aprendiz","Fácil","Normal","Difícil","Maestro"][level],"history":history.duplicate(),"decisions":match_decisions.duplicate()})
	if archive.size()>50: archive.resize(50)
	var f=FileAccess.open("user://noir_journal.json",FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(archive))


func _process(delta: float) -> void:
	if decision_running and is_instance_valid(menu) and can_touch_card() :
		decision_time+=minf(delta,.10)
	clock_refresh+=delta
	if clock_refresh>=.10:
		clock_refresh=0.0
		if is_instance_valid(clock_label):
			clock_label.text="%.1f s" % minf(decision_time,9999.9) if decision_running else "— s"

func record_decision(c: int,opt: Dictionary) -> void:
	if not decision_running: return
	decision_running=false
	var best=0
	for k in hands[0]:
		for o in Rules.options(k,table,last,is_enemy(0),scores[0],cfg):
			best=maxi(best,int(o.points)*12+o.take.size())
	var chosen=int(opt.points)*12+opt.take.size()
	var data={"seconds":decision_time,"correct":chosen==best,"hint":decision_hint,"topic":"Partida","points":opt.points,"choice":Rules.card_name(c),"desc":opt.desc,"profile":profile_id}
	match_decisions.append(data)
	Metrics.record("game",data)
	add_log("Tu decisión · %.1f s · %s%s" % [decision_time,Rules.card_name(c)," · con pista" if decision_hint else ""])

func position_tutor() -> void:
	if not is_instance_valid(tutor): return
	if portrait:
		set_mobile_rect(tutor,Rect2(12,coach_top,mobile_w-24,footer_top-coach_top-12))
	else:
		set_mobile_rect(tutor,Rect2(1060,100,520,650))

func auto_tutor(token: int) -> void:
	if token!=generation or tutor_prompted or not can_touch_card(): return
	show_coach_detail()

func show_coach_detail() -> void:
	if not is_instance_valid(tutor): return
	position_tutor()
	if not can_touch_card():
		if active and not menu.visible and not tutor.visible:
			tutor.open_explanation(coach_text.text)
		return
	tutor_prompted=true
	var known=table.duplicate()
	known.append_array(hands[0])
	known.append_array(piles[0])
	known.append_array(piles[1])
	var question=TutorQuestions.build(hands[0],table,last,is_enemy(0),scores[0],cfg,known)
	tutor.open_question(question,profile_id)
	if selected>=0: tutor.choose_candidate(selected)

func prepare_tutor_move(c: int, opt: Dictionary) -> void:
	tutor.hide()
	if not can_touch_card(): return
	select_card(c)
	for i in range(choices.size()):
		if choices[i].take==opt.take and choices[i].points==opt.points:
			choice_idx=i
			break
	redraw(false,.18)

func sync_card_effects() -> void:
	for n in card_nodes.values():
		if not is_instance_valid(n): continue
		n.get_node("Face").material.set_shader_parameter("life",1.0 if effects_on and live_faces else 0.0)
		n.get_node("Back").material.set_shader_parameter("life",1.0 if effects_on else 0.0)

