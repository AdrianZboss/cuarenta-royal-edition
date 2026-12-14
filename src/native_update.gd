extends Control
const GOLD=Color("e9c77d")
const PREFIX="https://github.com/AdrianZboss/cuarenta-royal-edition/releases/download/"
var asset: Dictionary
var info: Label
var progress: ProgressBar
var action: Button
var fallback: Button
var cancel_button: Button
var timer: Timer
var manager
var activity
var wrapper
var download_id=-1
var complete=false
var expected=0
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	var veil=ColorRect.new()
	veil.color=Color(0.025,0.028,0.04,.97)
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel=PanelContainer.new()
	panel.custom_minimum_size.x=600
	var background=StyleBoxFlat.new()
	background.bg_color=Color("191b21")
	background.border_color=GOLD
	background.set_border_width_all(2)
	background.set_corner_radius_all(18)
	background.content_margin_left=22
	background.content_margin_right=22
	background.content_margin_top=22
	background.content_margin_bottom=22
	panel.add_theme_stylebox_override("panel",background)
	center.add_child(panel)
	var box=VBoxContainer.new()
	box.add_theme_constant_override("separation",18)
	panel.add_child(box)
	var title=Label.new()
	title.text="ACTUALIZACIÓN NOIR"
	title.add_theme_font_size_override("font_size",30)
	title.add_theme_color_override("font_color",GOLD)
	box.add_child(title)
	info=Label.new()
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size",22)
	info.custom_minimum_size=Vector2(500,105)
	box.add_child(info)
	progress=ProgressBar.new()
	progress.max_value=100.0
	progress.custom_minimum_size.y=28
	box.add_child(progress)
	action=make_button("Descargar",primary)
	box.add_child(action)
	fallback=make_button("Descargar en navegador",browser_download)
	box.add_child(fallback)
	cancel_button=make_button("Cerrar",close_panel)
	box.add_child(cancel_button)
	timer=Timer.new()
	timer.wait_time=.35
	timer.timeout.connect(poll)
	add_child(timer)
func make_button(t: String,callback: Callable) -> Button:
	var b=Button.new()
	b.text=t
	b.custom_minimum_size.y=58
	b.pressed.connect(callback)
	return b
func open_download(data: Dictionary) -> void:
	if download_id>=0 and str(asset.get("version",""))==str(data.get("version","")):
		show()
		return
	asset=data.duplicate()
	expected=int(asset.get("size",0))
	complete=false
	download_id=-1
	progress.value=0
	info.text="Versión "+str(asset.get("version",""))+" · %.1f MB\nDescarga desde el repositorio oficial." % (float(expected)/1000000.0)
	action.text="DESCARGAR ACTUALIZACIÓN"
	action.disabled=false
	fallback.show()
	show()
func primary() -> void:
	if complete:
		install()
	else:
		begin_download()
func begin_download() -> void:
	if download_id>=0: return
	var link=str(asset.get("browser_download_url",""))
	if not link.begins_with(PREFIX):
		info.text="Dirección de descarga no válida."
		return
	if not Engine.has_singleton("AndroidRuntime") or not Engine.has_singleton("JavaClassWrapper"):
		info.text="El gestor nativo no está disponible. Usa la descarga en navegador."
		return
	wrapper=Engine.get_singleton("JavaClassWrapper")
	var runtime=Engine.get_singleton("AndroidRuntime")
	activity=runtime.getActivity()
	if activity==null:
		info.text="Android no está listo. Usa el navegador."
		return
	manager=activity.getSystemService("download")
	var uri_class=wrapper.wrap("android.net.Uri")
	var request_class=wrapper.wrap("android.app.DownloadManager$Request")
	if manager==null or uri_class==null or request_class==null:
		info.text="No se pudo abrir el gestor de descargas."
		return
	var request=request_class.new(uri_class.parse(link))
	if request==null:
		info.text="No se pudo preparar la descarga."
		return
	var filename="Cuarenta-"+str(asset.get("version","")).validate_filename()+"-"+str(int(Time.get_unix_time_from_system()))+".apk"
	request.setTitle("Cuarenta Royal Edition")
	request.setDescription("Actualización "+str(asset.get("version","")))
	request.setMimeType("application/vnd.android.package-archive")
	request.setDestinationInExternalPublicDir("Download",filename)
	request.setNotificationVisibility(1)
	var id=manager.enqueue(request)
	if id==null or int(id)<0:
		info.text="No se pudo iniciar. Prueba el navegador."
		return
	download_id=int(id)
	info.text="Descargando actualización…"
	action.disabled=true
	fallback.hide()
	cancel_button.text="Ocultar"
	timer.start()
func poll() -> void:
	if download_id<0 or manager==null:
		timer.stop()
		return
	var query_class=wrapper.wrap("android.app.DownloadManager$Query")
	if query_class==null: return
	var cursor=manager.query(query_class.new())
	if cursor==null: return
	var found=false
	var status=0
	var received=0
	var total=0
	while cursor.moveToNext():
		if int(cursor.getLong(cursor.getColumnIndexOrThrow("_id")))!=download_id: continue
		found=true
		status=int(cursor.getInt(cursor.getColumnIndexOrThrow("status")))
		received=int(cursor.getLong(cursor.getColumnIndexOrThrow("bytes_so_far")))
		total=int(cursor.getLong(cursor.getColumnIndexOrThrow("total_size")))
		break
	cursor.close()
	if not found: return
	var size=total if total>0 else expected
	if size>0: progress.value=clampf(100.0*float(received)/float(size),0.0,100.0)
	info.text="Descargando actualización…\n%.1f / %.1f MB" % [received/1000000.0,maxi(size,0)/1000000.0]
	if status==4: info.text="Descarga pausada por Android. Comprueba la conexión."
	if status==16:
		timer.stop()
		download_id=-1
		info.text="No se completó la descarga. Intenta otra vez."
		action.disabled=false
		fallback.show()
		cancel_button.text="Cerrar"
	elif status==8:
		timer.stop()
		if expected>0 and received!=expected:
			manager.remove(PackedInt64Array([download_id]))
			download_id=-1
			info.text="El tamaño no coincide. Descarga de nuevo."
			action.disabled=false
			fallback.show()
			return
		complete=true
		progress.value=100
		info.text="Descarga completa. Pulsa Instalar. Android comprobará la firma y te pedirá autorización."
		action.text="INSTALAR ACTUALIZACIÓN"
		action.disabled=false
		cancel_button.text="Cerrar"
func install() -> void:
	if not complete: return
	var uri=manager.getUriForDownloadedFile(download_id)
	var intent_class=wrapper.wrap("android.content.Intent")
	if uri==null or intent_class==null:
		open_downloads()
		return
	var pm=activity.getPackageManager()
	if pm!=null and not pm.canRequestPackageInstalls():
		var settings_intent=intent_class.new("android.settings.MANAGE_UNKNOWN_APP_SOURCES")
		var uri_class=wrapper.wrap("android.net.Uri")
		settings_intent.setData(uri_class.parse("package:"+str(activity.getPackageName())))
		activity.startActivity(settings_intent)
		info.text="Autoriza a Cuarenta para instalar esta actualización. Regresa y pulsa Instalar otra vez."
		return
	var intent=intent_class.new("android.intent.action.VIEW")
	intent.setDataAndType(uri,"application/vnd.android.package-archive")
	intent.addFlags(1)
	activity.startActivity(intent)
	if wrapper.get_exception()!=null:
		open_downloads()
func open_downloads() -> void:
	var intent_class=wrapper.wrap("android.content.Intent")
	if intent_class!=null:
		activity.startActivity(intent_class.new("android.intent.action.VIEW_DOWNLOADS"))
	info.text="Abre el APK descargado en Descargas para instalarlo."
func browser_download() -> void:
	var link=str(asset.get("browser_download_url",""))
	if link.begins_with(PREFIX): OS.shell_open(link)
func close_panel() -> void:
	hide()
