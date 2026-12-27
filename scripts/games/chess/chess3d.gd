extends Control
## شطرنج 3D — نفس ترابيزة وإضاءة وخامات لودو.

signal request_menu
signal restart_requested(opts: Dictionary)

const CELL := 1.0
const TOP_Y := 0.94

var options := {"mode": "local", "ai_level": 1}
var mode := "local"

var viewport_container: SubViewportContainer
var vp: SubViewport
var world: Node3D
var cam: Camera3D
var lantern_lights: Array = []
var sfx: AudioStreamPlayer

var board_root: Node3D
var piece_nodes: Array = []
var white_mat: StandardMaterial3D
var black_mat: StandardMaterial3D
var status_label: Label

const START_BOARD := [
	"rnbqkbnr",
	"pppppppp",
	"........",
	"........",
	"........",
	"........",
	"PPPPPPPP",
	"RNBQKBNR",
]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	_build_viewport()
	cam.fov = 33.0
	cam.position = Vector3(0, 13.2, 10.4)
	cam.look_at_from_position(cam.position, Vector3(0, 0.6, 0.6), Vector3.UP)
	cam.h_offset = 1.25
	cam.v_offset = -0.55
	_build_environment()
	_build_table()
	_build_board()
	_contact_shadow(Vector3(0, 0.012, 0), 15.0, 0.55)
	_build_pieces()
	_build_vignette()
	_build_hud()
	_build_audio()
	await get_tree().process_frame
	await get_tree().process_frame
	print("CHESS ready kids=", world.get_child_count())


func _cell_center(f: int, r: int) -> Vector3:
	return Vector3((f - 3.5) * CELL, TOP_Y + 0.03, (r - 3.5) * CELL)


func _build_board() -> void:
	board_root = Node3D.new()
	world.add_child(board_root)

	var frame := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(9.8, 0.9, 9.8)
	frame.mesh = fb
	frame.position = Vector3(0, 0.45, 0)
	var fm := _pbr("wood_dark", "Wood051_1K-JPG", Vector3(1.6, 1.6, 1))
	fm.albedo_color = Color(0.46, 0.31, 0.20)
	fm.roughness = 0.40
	frame.material_override = fm
	board_root.add_child(frame)

	var inlay := MeshInstance3D.new()
	var ib := BoxMesh.new()
	ib.size = Vector3(8.9, 0.05, 8.9)
	inlay.mesh = ib
	inlay.position = Vector3(0, 0.895, 0)
	var im := StandardMaterial3D.new()
	im.albedo_color = Color(0.86, 0.66, 0.30)
	im.metallic = 0.85
	im.roughness = 0.46
	inlay.material_override = im
	board_root.add_child(inlay)

	var light := _pbr("wood_table", "Wood066_1K-JPG", Vector3(0.9, 0.9, 1))
	light.albedo_color = Color(0.93, 0.87, 0.75)
	light.roughness = 0.74
	var dark := _pbr("wood_dark", "Wood051_1K-JPG", Vector3(0.9, 0.9, 1))
	dark.albedo_color = Color(0.30, 0.17, 0.12)
	dark.roughness = 0.68

	var sq := BoxMesh.new()
	sq.size = Vector3(CELL, 0.06, CELL)
	for r in 8:
		for f in 8:
			var m := MeshInstance3D.new()
			m.mesh = sq
			m.material_override = light if (f + r) % 2 == 0 else dark
			m.position = Vector3((f - 3.5) * CELL, TOP_Y - 0.03, (r - 3.5) * CELL)
			board_root.add_child(m)


func _prof_pawn() -> Array:
	return [
		Vector2(0.000, 0.000), Vector2(0.230, 0.000), Vector2(0.242, 0.018),
		Vector2(0.230, 0.040), Vector2(0.176, 0.058), Vector2(0.132, 0.090),
		Vector2(0.108, 0.140), Vector2(0.096, 0.200), Vector2(0.100, 0.240),
		Vector2(0.118, 0.262), Vector2(0.104, 0.286), Vector2(0.140, 0.330),
		Vector2(0.158, 0.380), Vector2(0.140, 0.428), Vector2(0.086, 0.462),
		Vector2(0.000, 0.478),
	]


func _prof_rook() -> Array:
	return [
		Vector2(0.000, 0.000), Vector2(0.252, 0.000), Vector2(0.264, 0.020),
		Vector2(0.252, 0.044), Vector2(0.196, 0.064), Vector2(0.156, 0.100),
		Vector2(0.140, 0.180), Vector2(0.140, 0.300), Vector2(0.152, 0.352),
		Vector2(0.196, 0.372), Vector2(0.210, 0.400), Vector2(0.210, 0.470),
		Vector2(0.196, 0.486), Vector2(0.000, 0.486),
	]


func _prof_bishop() -> Array:
	return [
		Vector2(0.000, 0.000), Vector2(0.244, 0.000), Vector2(0.256, 0.020),
		Vector2(0.244, 0.044), Vector2(0.188, 0.064), Vector2(0.140, 0.104),
		Vector2(0.116, 0.180), Vector2(0.108, 0.280), Vector2(0.126, 0.330),
		Vector2(0.160, 0.352), Vector2(0.160, 0.376), Vector2(0.112, 0.398),
		Vector2(0.096, 0.440), Vector2(0.130, 0.500), Vector2(0.150, 0.560),
		Vector2(0.130, 0.616), Vector2(0.074, 0.652), Vector2(0.040, 0.672),
		Vector2(0.000, 0.680),
	]


func _prof_queen() -> Array:
	return [
		Vector2(0.000, 0.000), Vector2(0.268, 0.000), Vector2(0.280, 0.022),
		Vector2(0.268, 0.048), Vector2(0.204, 0.070), Vector2(0.150, 0.112),
		Vector2(0.122, 0.200), Vector2(0.112, 0.310), Vector2(0.128, 0.362),
		Vector2(0.168, 0.386), Vector2(0.168, 0.412), Vector2(0.118, 0.436),
		Vector2(0.104, 0.490), Vector2(0.140, 0.552), Vector2(0.166, 0.616),
		Vector2(0.186, 0.664), Vector2(0.186, 0.700), Vector2(0.150, 0.722),
		Vector2(0.084, 0.740), Vector2(0.052, 0.760), Vector2(0.000, 0.770),
	]


func _prof_king() -> Array:
	return [
		Vector2(0.000, 0.000), Vector2(0.276, 0.000), Vector2(0.288, 0.022),
		Vector2(0.276, 0.050), Vector2(0.208, 0.072), Vector2(0.152, 0.116),
		Vector2(0.124, 0.210), Vector2(0.114, 0.330), Vector2(0.130, 0.384),
		Vector2(0.172, 0.408), Vector2(0.172, 0.434), Vector2(0.120, 0.458),
		Vector2(0.106, 0.516), Vector2(0.144, 0.582), Vector2(0.172, 0.650),
		Vector2(0.192, 0.700), Vector2(0.192, 0.738), Vector2(0.156, 0.760),
		Vector2(0.090, 0.778), Vector2(0.000, 0.786),
	]


func _build_pieces() -> void:
	white_mat = StandardMaterial3D.new()
	white_mat.albedo_color = Color(0.97, 0.93, 0.84)
	white_mat.roughness = 0.24
	white_mat.metallic = 0.0
	white_mat.clearcoat_enabled = true
	white_mat.clearcoat = 0.7
	white_mat.clearcoat_roughness = 0.15

	black_mat = StandardMaterial3D.new()
	black_mat.albedo_color = Color(0.13, 0.11, 0.10)
	black_mat.roughness = 0.20
	black_mat.metallic = 0.05
	black_mat.clearcoat_enabled = true
	black_mat.clearcoat = 0.9
	black_mat.clearcoat_roughness = 0.10

	var meshes := {
		"p": _lathe(_prof_pawn(), 34),
		"r": _lathe(_prof_rook(), 34),
		"b": _lathe(_prof_bishop(), 34),
		"q": _lathe(_prof_queen(), 34),
		"k": _lathe(_prof_king(), 34),
		"n": _lathe(_prof_bishop(), 34),
	}

	piece_nodes.clear()
	for r in 8:
		for f in 8:
			var ch: String = START_BOARD[r][f]
			if ch == ".":
				continue
			var is_white: bool = ch == ch.to_upper()
			var key := ch.to_lower()
			var node := Node3D.new()
			node.position = _cell_center(f, r)
			node.scale = Vector3(1.32, 1.32, 1.32)
			var mi := MeshInstance3D.new()
			mi.mesh = meshes[key]
			mi.material_override = white_mat if is_white else black_mat
			node.add_child(mi)
			if key == "n":
				var head := MeshInstance3D.new()
				var hb := BoxMesh.new()
				hb.size = Vector3(0.11, 0.30, 0.19)
				head.mesh = hb
				head.material_override = white_mat if is_white else black_mat
				head.position = Vector3(0, 0.72, 0.03)
				head.rotation = Vector3(deg_to_rad(-14), 0, 0)
				node.add_child(head)
			if key == "r":
				for i in 4:
					var bt := MeshInstance3D.new()
					var bb := BoxMesh.new()
					bb.size = Vector3(0.09, 0.10, 0.09)
					bt.mesh = bb
					bt.material_override = white_mat if is_white else black_mat
					var a := PI / 4.0 + i * PI / 2.0
					bt.position = Vector3(cos(a) * 0.15, 0.52, sin(a) * 0.15)
					node.add_child(bt)
			if key == "k":
				var v1 := MeshInstance3D.new()
				var b1 := BoxMesh.new()
				b1.size = Vector3(0.05, 0.20, 0.05)
				v1.mesh = b1
				v1.material_override = white_mat if is_white else black_mat
				v1.position = Vector3(0, 0.86, 0)
				node.add_child(v1)
				var v2 := MeshInstance3D.new()
				var b2 := BoxMesh.new()
				b2.size = Vector3(0.16, 0.05, 0.05)
				v2.mesh = b2
				v2.material_override = white_mat if is_white else black_mat
				v2.position = Vector3(0, 0.89, 0)
				node.add_child(v2)
			board_root.add_child(node)
			piece_nodes.append({"node": node, "piece": ch, "file": f, "rank": r})


func _build_hud() -> void:
	var back := UIKit.button("القائمة", 26, Vector2(170, 58))
	var sbf := StyleBoxFlat.new()
	sbf.bg_color = Color(0.10, 0.08, 0.20, 0.96)
	sbf.set_border_width_all(2)
	sbf.border_color = UIKit.GOLD
	sbf.set_corner_radius_all(18)
	sbf.content_margin_left = 18
	sbf.content_margin_right = 18
	sbf.content_margin_top = 8
	sbf.content_margin_bottom = 8
	var sbf2 := sbf.duplicate()
	sbf2.bg_color = Color(0.16, 0.12, 0.30, 0.98)
	for st in ["normal", "hover", "pressed", "disabled"]:
		back.add_theme_stylebox_override(st, sbf2 if st != "normal" else sbf)
	back.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -192
	back.offset_right = -22
	back.offset_top = 16
	back.offset_bottom = 76
	back.grow_vertical = Control.GROW_DIRECTION_END
	back.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	back.pressed.connect(func(): request_menu.emit())
	add_child(back)

	var t := UIKit.label("شطرنج", 50, Color(1.0, 0.91, 0.66), true)
	t.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	t.offset_left = -820
	t.offset_right = -206
	t.offset_top = 20
	t.offset_bottom = 74
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	t.grow_vertical = Control.GROW_DIRECTION_END
	t.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	t.add_theme_constant_override("shadow_offset_x", 2)
	t.add_theme_constant_override("shadow_offset_y", 3)
	add_child(t)

	status_label = UIKit.label("الدور: أبيض", 24, Color(0.95, 0.90, 0.78))
	status_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	status_label.offset_left = 26
	status_label.offset_top = 24
	status_label.offset_right = 480
	status_label.offset_bottom = 60
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	status_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	status_label.add_theme_constant_override("shadow_offset_x", 1)
	status_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(status_label)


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
	env.ambient_light_energy = 0.22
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

	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	# مفتاح دافي من فوق
	var key := OmniLight3D.new()
	key.position = Vector3(-3.5, 13.0, -3.5)
	key.light_color = Color(1.0, 0.73, 0.45)
	key.light_energy = 3.0
	key.omni_range = 34.0
	key.omni_attenuation = 1.0
	key.light_size = 2.4
	key.shadow_enabled = true
	key.shadow_bias = 0.02
	key.shadow_blur = 1.4
	world.add_child(key)

	# تعبئة باردة خفيفة من الشمال
	var fill := OmniLight3D.new()
	fill.position = Vector3(-9.0, 5.5, -5.0)
	fill.light_color = Color(0.42, 0.58, 1.0)
	fill.light_energy = 1.5
	fill.omni_range = 30.0
	world.add_child(fill)

	# ضوء خلفي يعمل حافة على القطع
	var rim := SpotLight3D.new()
	rim.position = Vector3(4.0, 6.0, -10.0)
	rim.rotation = Vector3(deg_to_rad(-32), deg_to_rad(190), 0)
	rim.light_color = Color(1.0, 0.72, 0.42)
	rim.light_energy = 6.0
	rim.spot_range = 40.0
	rim.spot_angle = 46.0
	world.add_child(rim)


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
	var mat := _pbr("wood_table", "Wood066_1K-JPG", Vector3(7, 7, 1))
	mat.roughness = 0.62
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


func _build_audio() -> void:
	sfx = AudioStreamPlayer.new()
	add_child(sfx)


func _play(name: String) -> void:
	var path := "res://assets/audio/%s.wav" % name
	if ResourceLoader.exists(path):
		sfx.stream = load(path)
		sfx.play()


# ------------------------------------------------------------------ tokens
