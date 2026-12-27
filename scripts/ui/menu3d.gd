extends Control
## منيو 3D — نفس ترابيزة وإضاءة اللعب، والألعاب مجسّمات حقيقية على الترابيزة.

signal start_game(game_id: String, options: Dictionary)

const GAMES := [
	{"id": "ludo", "name": "لودو", "ready": true},
	{"id": "chess", "name": "شطرنج", "ready": false},
	{"id": "backgammon", "name": "طاولة", "ready": false},
	{"id": "domino", "name": "دومينو", "ready": false},
]

var viewport_container: SubViewportContainer
var vp: SubViewport
var world: Node3D
var cam: Camera3D
var lantern_lights: Array = []
var spots: Array = []

var board_root: Node3D
var spot_nodes: Array = []
var labels: Array = []
var white_mat: StandardMaterial3D
var black_mat: StandardMaterial3D
var toast_label: Label
var _last_mouse_ms := 0
var _last_tap_ms := 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	_build_viewport()
	cam.fov = 42.0
	cam.position = Vector3(0, 10.2, 10.0)
	cam.look_at_from_position(cam.position, Vector3(0, 0.4, 0.4), Vector3.UP)
	cam.h_offset = 0.0
	cam.v_offset = -0.4
	_build_environment()
	_build_table()
	_build_spots()
	_build_vignette()
	_build_hud()
	await get_tree().process_frame
	await get_tree().process_frame
	print("MENU3D ready kids=", world.get_child_count())


func _build_spots() -> void:
	board_root = Node3D.new()
	world.add_child(board_root)
	white_mat = StandardMaterial3D.new()
	white_mat.albedo_color = Color(0.97, 0.93, 0.84)
	white_mat.roughness = 0.26
	black_mat = StandardMaterial3D.new()
	black_mat.albedo_color = Color(0.13, 0.11, 0.10)
	black_mat.roughness = 0.22

	var xs := [-6.0, -2.0, 2.0, 6.0]
	var zs := [1.0, 0.1, 0.9, 0.0]
	for i in GAMES.size():
		var holder := Node3D.new()
		holder.position = Vector3(xs[i], 0.0, zs[i])
		holder.rotation = Vector3(deg_to_rad(-11.0), deg_to_rad(-3.0 + i * 2.0), deg_to_rad(1.0))
		holder.scale = Vector3(1.15, 1.15, 1.15)
		board_root.add_child(holder)
		spot_nodes.append(holder)
		match String(GAMES[i]["id"]):
			"ludo":
				_make_ludo(holder)
			"chess":
				_make_chess(holder)
			"backgammon":
				_make_backgammon(holder)
			"domino":
				_make_domino(holder)
		if not bool(GAMES[i]["ready"]):
			_dim(holder)


func _plinth(parent: Node3D, w: float, d: float) -> void:
	var p := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(w, 0.22, d)
	p.mesh = b
	p.position = Vector3(0, 0.11, 0)
	var m := _pbr("wood_dark", "Wood051_1K-JPG", Vector3(1.2, 1.2, 1))
	m.albedo_color = Color(0.42, 0.28, 0.18)
	m.roughness = 0.36
	p.material_override = m
	parent.add_child(p)


func _make_ludo(parent: Node3D) -> void:
	_plinth(parent, 3.2, 3.2)
	var b := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.0, 3.0)
	b.mesh = pm
	b.position = Vector3(0, 0.225, 0)
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets3d/ludo_board.png"):
		m.albedo_texture = load("res://assets3d/ludo_board.png")
	m.roughness = 0.5
	b.material_override = m
	parent.add_child(b)
	var prof := [
		Vector2(0.000, 0.000), Vector2(0.055, 0.000), Vector2(0.060, 0.008),
		Vector2(0.052, 0.020), Vector2(0.036, 0.038), Vector2(0.030, 0.060),
		Vector2(0.040, 0.078), Vector2(0.048, 0.092), Vector2(0.030, 0.100),
		Vector2(0.000, 0.104),
	]
	var mesh := _lathe(prof, 20)
	var cols := [Color(0.85, 0.16, 0.14), Color(0.13, 0.62, 0.28), Color(0.95, 0.72, 0.16), Color(0.18, 0.32, 0.78)]
	for i in 4:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var mm := StandardMaterial3D.new()
		mm.albedo_color = cols[i]
		mm.roughness = 0.25
		mi.material_override = mm
		mi.position = Vector3(-0.95 + (i % 2) * 0.35, 0.225, -0.95 + int(i / 2) * 0.35)
		parent.add_child(mi)


func _make_chess(parent: Node3D) -> void:
	_plinth(parent, 3.2, 3.2)
	var light := _pbr("wood_table", "Wood066_1K-JPG", Vector3(0.5, 0.5, 1))
	light.albedo_color = Color(0.99, 0.95, 0.86)
	light.roughness = 0.58
	var dark := _pbr("wood_dark", "Wood051_1K-JPG", Vector3(0.5, 0.5, 1))
	dark.albedo_color = Color(0.46, 0.29, 0.20)
	dark.roughness = 0.52
	var sq := BoxMesh.new()
	sq.size = Vector3(0.36, 0.03, 0.36)
	for r in 8:
		for f in 8:
			var m := MeshInstance3D.new()
			m.mesh = sq
			m.material_override = light if (f + r) % 2 == 0 else dark
			m.position = Vector3((f - 3.5) * 0.36, 0.235, (r - 3.5) * 0.36)
			parent.add_child(m)
	var prof := [
		Vector2(0.000, 0.000), Vector2(0.105, 0.000), Vector2(0.112, 0.010),
		Vector2(0.100, 0.024), Vector2(0.070, 0.040), Vector2(0.052, 0.072),
		Vector2(0.048, 0.120), Vector2(0.062, 0.150), Vector2(0.078, 0.172),
		Vector2(0.048, 0.196), Vector2(0.000, 0.208),
	]
	var mesh := _lathe(prof, 22)
	var spots2 := [[0, 6, true], [4, 7, true], [3, 0, false], [5, 1, false]]
	for s in spots2:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = white_mat if bool(s[2]) else black_mat
		mi.position = Vector3((int(s[0]) - 3.5) * 0.36, 0.25, (int(s[1]) - 3.5) * 0.36)
		parent.add_child(mi)


func _make_backgammon(parent: Node3D) -> void:
	_plinth(parent, 3.4, 2.6)
	var b := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.2, 2.4)
	b.mesh = pm
	b.position = Vector3(0, 0.225, 0)
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets3d/backgammon.png"):
		m.albedo_texture = load("res://assets3d/backgammon.png")
	m.roughness = 0.45
	b.material_override = m
	parent.add_child(b)
	var chk := CylinderMesh.new()
	chk.top_radius = 0.13
	chk.bottom_radius = 0.13
	chk.height = 0.07
	chk.radial_segments = 24
	for i in 6:
		var mi := MeshInstance3D.new()
		mi.mesh = chk
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(0.95, 0.93, 0.88) if i < 3 else Color(0.20, 0.12, 0.09)
		mm.roughness = 0.3
		mi.material_override = mm
		mi.position = Vector3(-1.15 + (i % 3) * 0.3, 0.26, -0.95 if i < 3 else 0.95)
		parent.add_child(mi)


func _make_domino(parent: Node3D) -> void:
	_plinth(parent, 3.4, 2.6)
	var tile := BoxMesh.new()
	tile.size = Vector3(1.5, 0.16, 0.72)
	var faces := [
		[Vector2(-0.35, 0.0), 3],
		[Vector2(0.0, 0.28), 5],
		[Vector2(0.42, -0.30), 2],
	]
	for fd in faces:
		var t := MeshInstance3D.new()
		t.mesh = tile
		var tm := StandardMaterial3D.new()
		tm.albedo_color = Color(0.96, 0.94, 0.89)
		tm.roughness = 0.30
		t.material_override = tm
		var off: Vector2 = fd[0]
		t.position = Vector3(off.x, 0.24, off.y)
		t.rotation = Vector3(0, deg_to_rad(18.0 * (off.x + off.y)), 0)
		parent.add_child(t)
		var n: int = int(fd[1])
		var pip := CylinderMesh.new()
		pip.top_radius = 0.035
		pip.bottom_radius = 0.035
		pip.height = 0.02
		pip.radial_segments = 12
		var lay := [[-0.45, -0.16], [-0.45, 0.16], [-0.15, 0], [0.15, -0.16], [0.15, 0.16], [0.45, 0]]
		for k in mini(n, lay.size()):
			var p := MeshInstance3D.new()
			p.mesh = pip
			var pm2 := StandardMaterial3D.new()
			pm2.albedo_color = Color(0.08, 0.06, 0.05)
			p.material_override = pm2
			p.position = t.position + Vector3(float(lay[k][0]), 0.09, float(lay[k][1]))
			parent.add_child(p)


func _dim(parent: Node3D) -> void:
	for c in parent.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var src := mi.material_override
			if src is StandardMaterial3D:
				var m: StandardMaterial3D = src.duplicate()
				m.albedo_color = m.albedo_color.darkened(0.28)
				mi.material_override = m


func _build_hud() -> void:
	var title := UIKit.label("رمضانكو", 104, UIKit.GOLD, true)
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 8
	title.offset_bottom = 130
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 4)
	add_child(title)

	var sub := UIKit.label("ألعاب رمضان أونلاين مع صحابك", 26, Color(0.95, 0.90, 0.80))
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.offset_top = 120
	sub.offset_bottom = 156
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	sub.add_theme_constant_override("shadow_offset_x", 2)
	sub.add_theme_constant_override("shadow_offset_y", 2)
	add_child(sub)

	for g in GAMES:
		var l := UIKit.label(String(g["name"]), 34, UIKit.GOLD, true)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("shadow_offset_x", 2)
		l.add_theme_constant_override("shadow_offset_y", 3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(260, 46)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not bool(g["ready"]):
			l.modulate = Color(0.75, 0.72, 0.66, 0.85)
		add_child(l)
		labels.append(l)

	toast_label = UIKit.label("", 26, Color(1, 0.9, 0.6), true)
	toast_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	toast_label.offset_top = -64
	toast_label.offset_bottom = -16
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label.modulate.a = 0.0
	add_child(toast_label)


func _process(_dt: float) -> void:
	for i in labels.size():
		var sp := spot_screen_pos(i)
		var l: Label = labels[i]
		l.position = sp + Vector2(-130, 92)


func spot_screen_pos(i: int) -> Vector2:
	var holder: Node3D = spot_nodes[i]
	var sp: Vector2 = cam.unproject_position(holder.position + Vector3(0, 0.25, 0))
	return sp * (size / Vector2(vp.size))


func _input(event: InputEvent) -> void:
	var ev: Vector2
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_last_mouse_ms = Time.get_ticks_msec()
		ev = event.position
	elif event is InputEventScreenTouch and event.pressed:
		if Time.get_ticks_msec() - _last_mouse_ms < 500:
			return
		ev = event.position
	else:
		return
	var now := Time.get_ticks_msec()
	if now - _last_tap_ms < 400:
		return
	var best := -1
	var best_d := 1e9
	for i in spot_nodes.size():
		var sp := spot_screen_pos(i)
		var d := sp.distance_to(ev)
		if d < best_d:
			best_d = d
			best = i
	if best >= 0 and best_d < 150.0:
		_last_tap_ms = now
		_on_spot(best)
		get_viewport().set_input_as_handled()


func _on_spot(i: int) -> void:
	var g: Dictionary = GAMES[i]
	if bool(g["ready"]):
		start_game.emit(String(g["id"]), {"players": 4, "pieces": 4, "mode": "local"})
	else:
		toast("«%s» لسه بتتبني — لودو جاهزة" % String(g["name"]))


func toast(msg: String) -> void:
	if toast_label == null:
		return
	toast_label.text = msg
	var t := toast_label.create_tween()
	t.tween_property(toast_label, "modulate:a", 1.0, 0.15)
	t.tween_interval(2.2)
	t.tween_property(toast_label, "modulate:a", 0.0, 0.4)


func _build_viewport() -> void:
	viewport_container = SubViewportContainer.new()
	viewport_container.stretch = true
	viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(viewport_container)

	vp = SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_2X
	vp.positional_shadow_atlas_size = 1024
	vp.handle_input_locally = false
	var vs: Vector2 = get_viewport_rect().size
	if vs.x < 64.0 or vs.y < 64.0:
		vs = Vector2(1920, 1080)
	vp.size = vs
	viewport_container.add_child(vp)
	viewport_container.resized.connect(func():
		if viewport_container.size.x > 64.0 and viewport_container.size.y > 64.0:
			vp.size = viewport_container.size)

	world = Node3D.new()
	vp.add_child(world)

	cam = Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(0, 25.5, 19.5)
	cam.look_at_from_position(cam.position, Vector3(0, 0.4, 1.2), Vector3.UP)
	cam.h_offset = 3.15
	cam.v_offset = -0.9
	world.add_child(cam)


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.022, 0.014)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.78, 0.55)
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.36
	env.glow_bloom = 0.10
	env.glow_hdr_threshold = 0.92
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.ssao_enabled = false
	env.ssr_enabled = false
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.06
	env.adjustment_contrast = 1.04
	env.adjustment_brightness = 1.0

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-52), deg_to_rad(28), 0)
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 0.85
	sun.shadow_enabled = false
	world.add_child(sun)

	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	# ٣ مصادر ناعمة موزّعة بدل مصدر واحد قوي
	var key := OmniLight3D.new()
	key.position = Vector3(-3.0, 16.0, -5.0)
	key.light_color = Color(1.0, 0.78, 0.55)
	key.light_energy = 2.6
	key.omni_range = 60.0
	key.light_size = 3.0
	key.shadow_enabled = true
	key.shadow_bias = 0.03
	key.shadow_blur = 1.6
	world.add_child(key)

	var fill := OmniLight3D.new()
	fill.position = Vector3(6.0, 9.0, 6.0)
	fill.light_color = Color(0.55, 0.62, 1.0)
	fill.light_energy = 0.7
	fill.omni_range = 40.0
	world.add_child(fill)

	# تعبئة باردة خفيفة من الشمال

	# ضباب خفيف في البعيد للعمق
	env.fog_enabled = false
	env.fog_light_color = Color(0.10, 0.05, 0.03)
	env.fog_light_energy = 0.6
	env.fog_density = 0.012


func _pbr(dir: String, base: String, uv: Vector3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var cpath := "res://assets3d/%s/%s_Color.jpg" % [dir, base]
	var npath := "res://assets3d/%s/%s_NormalGL.jpg" % [dir, base]
	var rpath := "res://assets3d/%s/%s_Roughness.jpg" % [dir, base]
	if ResourceLoader.exists(cpath):
		m.albedo_texture = load(cpath)
	if ResourceLoader.exists(npath):
		m.normal_enabled = true
		m.normal_texture = load(npath)
		m.normal_scale = 0.85
	if ResourceLoader.exists(rpath):
		m.roughness_texture = load(rpath)
	m.uv1_scale = uv
	m.uv1_triplanar = false
	return m


func _build_table() -> void:
	var table := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(64, 1.2, 64)
	table.mesh = bm
	table.position = Vector3(0, -0.6, 0)
	var mat := _pbr("wood_table", "Wood066_1K-JPG", Vector3(3.2, 3.2, 1))
	mat.roughness = 0.62
	mat.roughness = 0.88
	table.material_override = mat
	world.add_child(table)


func _shadow_tex() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.92))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t


func _contact_shadow(center: Vector3, side: float, alpha: float) -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(side, side)
	q.mesh = qm
	q.position = center
	q.rotation = Vector3(-PI * 0.5, 0, 0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _shadow_tex()
	m.albedo_color = Color(1, 1, 1, alpha)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = -1
	q.material_override = m
	world.add_child(q)


func _build_lanterns() -> void:
	var tex := load("res://assets/art/lantern.png") if ResourceLoader.exists("res://assets/art/lantern.png") else null
	var spots: Array = []
	var vs: Vector2 = Vector2(vp.size)
	if vs.x < 64.0:
		vs = Vector2(1600, 748)
	for frac in [Vector2(0.075, 0.50), Vector2(0.175, 0.30)]:
		var o: Vector3 = cam.project_ray_origin(frac * vs)
		var d: Vector3 = cam.project_ray_normal(frac * vs)
		var yy := 2.1 if frac.y > 0.2 else 4.4
		var t: float = (yy - o.y) / d.y if absf(d.y) > 0.001 else 10.0
		spots.append(o + d * t)
	for i in spots.size():
		var sp: Vector3 = spots[i]
		if tex != null:
			var s3 := Sprite3D.new()
			s3.texture = tex
			s3.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s3.shaded = false
			s3.pixel_size = 0.0105
			s3.position = sp
			s3.modulate = Color(0.98, 0.80, 0.58)
			world.add_child(s3)
		var l := OmniLight3D.new()
		l.position = sp + Vector3(0, -0.6, 0.4)
		l.light_color = Color(1.0, 0.66, 0.32)
		l.light_energy = 1.35 if i == 0 else 1.1
		l.omni_range = 15.0
		world.add_child(l)
		lantern_lights.append(l)


func _build_vignette() -> void:
	if not ResourceLoader.exists("res://assets/vignette.png"):
		return
	var v := TextureRect.new()
	v.texture = load("res://assets/vignette.png")
	v.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.stretch_mode = TextureRect.STRETCH_SCALE
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.modulate = Color(1, 1, 1, 0.85)
	add_child(v)


func _np(path: String, m: int) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = load(path)
	n.patch_margin_left = m
	n.patch_margin_right = m
	n.patch_margin_top = m
	n.patch_margin_bottom = m
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return n


func _gold_button(text: String, fs: int, min_size: Vector2) -> Button:
	var b := UIKit.button(text, fs, min_size)
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets3d/ui_btn.png")
	sb.texture_margin_left = 44
	sb.texture_margin_right = 44
	sb.texture_margin_top = 34
	sb.texture_margin_bottom = 34
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxTexture
	sbh.modulate_color = Color(1.12, 1.12, 1.12)
	b.add_theme_stylebox_override("hover", sbh)
	var sbp := sb.duplicate() as StyleBoxTexture
	sbp.modulate_color = Color(0.82, 0.8, 0.76)
	b.add_theme_stylebox_override("pressed", sbp)
	b.add_theme_stylebox_override("disabled", sbp)
	b.add_theme_color_override("font_color", Color(0.22, 0.12, 0.03))
	b.add_theme_color_override("font_hover_color", Color(0.12, 0.06, 0.02))
	b.add_theme_color_override("font_disabled_color", Color(0.32, 0.22, 0.10))
	b.add_theme_color_override("font_pressed_color", Color(0.12, 0.06, 0.02))
	return b


# ------------------------------------------------------------------ HUD


func _lathe(profile: Array, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(profile.size() - 1):
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[i + 1]
		for s in segs:
			var a0 := TAU * float(s) / float(segs)
			var a1 := TAU * float(s + 1) / float(segs)
			var v00 := Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v01 := Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v10 := Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11 := Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			st.add_vertex(v00)
			st.add_vertex(v11)
			st.add_vertex(v10)
			st.add_vertex(v00)
			st.add_vertex(v01)
			st.add_vertex(v11)
	st.index()
	st.generate_normals()
	return st.commit()
