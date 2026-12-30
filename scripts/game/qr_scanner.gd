class_name QrScanner
extends PanelContainer
## v10.39 co-op: the joining phone's "Scan code" screen. Asks for the camera (Android permission prompt),
## shows the back camera, and reads a frame about three times a second off the main thread until it finds the
## host's code. Emits `found` with the address, or `closed`.

signal found(address: String)
signal closed

const PREFIX := "VictorOps Zombies join "
const READ_EVERY := 0.33
const GRAY_SHADER := "shader_type canvas_item;\nuniform bool gray = false;\nvoid fragment() { vec4 c = texture(TEXTURE, UV); COLOR = gray ? vec4(c.rrr, 1.0) : c; }"

var _status: Label
var _view: TextureRect
var _feed: CameraFeed
var _tex: CameraTexture
var _wait := 0.0
var _task := -1
var _result := ""
var _done := false
var _asked := false

## The text the host phone shows as a code: plain words, so a phone's own camera app shows something sensible.
static func payload(address: String) -> String:
	return PREFIX + address

## The address inside a scanned code, or "" if it is not ours.
static func address_in(text: String) -> String:
	if not text.begins_with(PREFIX): return ""
	var a := text.trim_prefix(PREFIX).strip_edges()
	return a if NetCodec.valid_ipv4(a) else ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0, 0, 0, 0.97); add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 14); add_child(v)
	_view = TextureRect.new(); _view.custom_minimum_size = Vector2(640, 480); _view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var mat := ShaderMaterial.new(); var sh := Shader.new(); sh.code = GRAY_SHADER; mat.shader = sh; _view.material = mat
	v.add_child(_view)
	_status = Label.new(); _status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(800, 0); _status.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_status.add_theme_font_size_override("font_size", 24); v.add_child(_status)
	var back := Button.new(); back.text = "Back"; back.custom_minimum_size = Vector2(260, 58); back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.add_theme_font_size_override("font_size", 26); back.pressed.connect(_close); v.add_child(back)
	QrCode._tables()   # built here, so the reading thread never races to build them
	_start()

func _start() -> void:
	if OS.get_name() == "Android" and not ("android.permission.CAMERA" in OS.get_granted_permissions()):
		_status.text = "Allow the camera to scan the host phone's code"
		if not _asked:
			_asked = true
			get_tree().on_request_permissions_result.connect(_on_permission, CONNECT_ONE_SHOT)
			if OS.request_permission("android.permission.CAMERA"): _open_camera()
		return
	_open_camera()

func _on_permission(permission: String, granted: bool) -> void:
	if _done: return
	if permission.ends_with("CAMERA") and granted: _open_camera()
	elif permission.ends_with("CAMERA"):
		_status.text = "No camera access. You can still type the host's address."

func _open_camera() -> void:
	_status.text = "Starting the camera..."
	CameraServer.monitoring_feeds = true
	for _i in 30:   # the camera list can take a moment to fill
		if CameraServer.get_feed_count() > 0 or not is_inside_tree(): break
		await get_tree().create_timer(0.1).timeout
	if not is_inside_tree() or _done: return
	var feeds := CameraServer.feeds()
	if feeds.is_empty():
		_status.text = "No camera found. You can still type the host's address."; return
	_feed = feeds[0]
	for f in feeds:
		if f.get_position() == CameraFeed.FEED_BACK: _feed = f; break
	var formats: Array = _feed.get_formats()
	var pick := -1; var best := 1 << 30
	for i in formats.size():   # about 640 x 480 is plenty and quick to read
		var fw := int(formats[i].get("width", 0)); var fh := int(formats[i].get("height", 0))
		if fw <= 0 or fh <= 0: continue
		var score := absi(fw * fh - 640 * 480)
		if score < best: best = score; pick = i
	if pick >= 0: _feed.set_format(pick, {})
	_feed.feed_is_active = true
	_tex = CameraTexture.new(); _tex.camera_feed_id = _feed.get_id(); _tex.which_feed = CameraServer.FEED_RGBA_IMAGE
	_view.texture = _tex
	(_view.material as ShaderMaterial).set_shader_parameter("gray", _feed.get_datatype() != CameraFeed.FEED_RGB)
	_status.text = "Point the camera at the code on the host phone"
	if _feed.get_datatype() == CameraFeed.FEED_EXTERNAL:
		_status.text = "This phone's camera can't be read by the game. You can still type the host's address."

func _process(dt: float) -> void:
	if _done or _tex == null: return
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task): return
		WorkerThreadPool.wait_for_task_completion(_task); _task = -1
		var a := address_in(_result)
		if a != "":
			_done = true; _stop(); found.emit(a); return
		if _result != "": _status.text = "That code isn't a VictorOps Zombies game"
	_wait -= dt
	if _wait > 0.0: return
	_wait = READ_EVERY
	var img := _tex.get_image()
	if img == null or img.is_empty(): return
	_task = WorkerThreadPool.add_task(func(): _result = QrScan.read_image(img), false, "qr scan")

func _close() -> void:
	_done = true; _stop(); closed.emit()

func _stop() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task); _task = -1
	if _feed: _feed.feed_is_active = false
	CameraServer.monitoring_feeds = false

func _exit_tree() -> void:
	if not _done: _done = true; _stop()
