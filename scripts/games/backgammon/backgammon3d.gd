extends Control
## طاولة 3D — نفس ترابيزة وإضاءة وخامات لودو والشطرنج.

signal request_menu
signal restart_requested(opts: Dictionary)

const POINT_W := 0.62
const POINT_L := 2.70
const TOP_Y := 0.95
const CHECK_R := 0.30

var options := {"mode": "local", "players": 2}
var mode := "local"

var viewport_container: SubViewportContainer
var vp: SubViewport
var world: Node3D
var cam: Camera3D
var sfx: AudioStreamPlayer

var board_root: Node3D
var status_label: Label
var dice_nodes: Array = []
var pip_groups: Array = []
var white_mat: StandardMaterial3D
var black_mat: StandardMaterial3D


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	_build_viewport()
	cam.fov = 38.0
	cam.position = Vector3(0, 17.5, 12.4)
	cam.look_at_from_position(cam.position, Vector3(0, 0.9, 0.6), Vector3.UP)
	_build_environment()
	_build_table()
	_build_board()
	_contact_shadow(Vector3(0, 0.012, 0), 18.0, 0.5)
	_build_checkers()
	_build_dice()
	_build_vignette()
	_build_hud()
	_build_audio()
	await get_tree().process_frame
	await get_tree().process_frame
	_roll()
	print("BACKGAMMON ready kids=", world.get_child_count(), " board=", board_root.get_child_count())


func _point_pos(idx: int) -> Vector3:
	# idx 1..24 — نصف شمال (1..12) ونصف يمين (13..24)، كل نصف صف فوق وصف تحت
	var half := 0 if idx <= 12 else 1
	var k := (idx - 1) % 12
	var col := k % 6
	var top := k < 6
	var x := 0.0
	if half == 0:
		x = -0.95 - col * 0.80
	else:
		x = 0.95 + col * 0.80
	var z := -0.80 if top else 0.80
	return Vector3(x, TOP_Y, z)


func _build_board() -> void:
	board_root = Node3D.new()
	world.add_child(board_root)

	var frame := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(11.6, 0.9, 7.8)
	frame.mesh = fb
	frame.position = Vector3(0, 0.45, 0)
	var fm := _pbr("wood_dark", "Wood051_1K-JPG", Vector3(2.0, 2.0, 1))
	fm.albedo_color = Color(0.52, 0.35, 0.22)
	fm.roughness = 0.38
	frame.material_override = fm
	board_root.add_child(frame)

	var felt := MeshInstance3D.new()
	var fb2 := BoxMesh.new()
	fb2.size = Vector3(11.0, 0.10, 7.2)
	felt.mesh = fb2
	felt.position = Vector3(0, 0.90, 0)
	var fm2 := StandardMaterial3D.new()
	fm2.albedo_color = Color(0.09, 0.29, 0.19)
	fm2.roughness = 0.92
	felt.material_override = fm2
	board_root.add_child(felt)

	var bar := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.42, 0.16, 7.2)
	bar.mesh = bb
	bar.position = Vector3(0, 0.98, 0)
	var bm := _pbr("wood_dark", "Wood051_1K-JPG", Vector3(0.5, 0.5, 1))
	bm.albedo_color = Color(0.62, 0.42, 0.26)
	bm.roughness = 0.42
	bar.material_override = bm
	board_root.add_child(bar)

	var pt_l := StandardMaterial3D.new()
	pt_l.albedo_color = Color(0.90, 0.85, 0.74)
	pt_l.roughness = 0.5
	pt_l.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pt_d := StandardMaterial3D.new()
	pt_d.albedo_color = Color(0.58, 0.14, 0.12)
	pt_d.roughness = 0.5
	pt_d.cull_mode = BaseMaterial3D.CULL_DISABLED

	for idx in range(1, 25):
		var p := _point_pos(idx)
		var tri := MeshInstance3D.new()
		tri.mesh = _flat_tri(POINT_W * 0.5, POINT_L)
		tri.material_override = pt_l if ((idx - 1) % 12) % 2 == 0 else pt_d
		tri.position = Vector3(p.x, TOP_Y + 0.01, p.z)
		tri.rotation = Vector3(0, 0.0 if p.z < 0 else PI, 0)
		board_root.add_child(tri)


func _flat_tri(half_w: float, length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(-half_w, 0, 0), Vector3(half_w, 0, 0), Vector3(0, 0, -length)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	st.index()
	return st.commit()


func _build_checkers() -> void:
	var chk := CylinderMesh.new()
	chk.top_radius = CHECK_R
	chk.bottom_radius = CHECK_R
	chk.height = 0.14
	chk.radial_segments = 26

	white_mat = StandardMaterial3D.new()
	white_mat.albedo_color = Color(0.95, 0.92, 0.85)
	white_mat.roughness = 0.26
	white_mat.clearcoat_enabled = true
	white_mat.clearcoat = 0.45
	black_mat = StandardMaterial3D.new()
	black_mat.albedo_color = Color(0.20, 0.15, 0.13)
	black_mat.roughness = 0.24
	black_mat.clearcoat_enabled = true
	black_mat.clearcoat = 0.55

	var starts := [
		[1, 2, true], [12, 5, true], [17, 3, true], [19, 5, true],
		[24, 2, false], [13, 5, false], [8, 3, false], [6, 5, false],
	]
	for st in starts:
		var idx := int(st[0])
		var n := int(st[1])
		var is_white := bool(st[2])
		var p := _point_pos(idx)
		var dir := -1.0 if p.z < 0 else 1.0
		for k in n:
			var c := MeshInstance3D.new()
			c.mesh = chk
			c.material_override = white_mat if is_white else black_mat
			c.position = Vector3(p.x, TOP_Y + 0.08 + k * 0.145, p.z + dir * 1.05)
			board_root.add_child(c)


func _build_dice() -> void:
	var die := BoxMesh.new()
	die.size = Vector3(0.62, 0.62, 0.62)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.96, 0.94, 0.89)
	dmat.roughness = 0.24
	dmat.clearcoat_enabled = true
	dmat.clearcoat = 0.5

	var pip := CylinderMesh.new()
	pip.top_radius = 0.055
	pip.bottom_radius = 0.055
	pip.height = 0.03
	pip.radial_segments = 14
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.09, 0.08, 0.07)
	pmat.roughness = 0.4

	var layouts := {
		1: [Vector2(0, 0)],
		2: [Vector2(-0.16, -0.16), Vector2(0.16, 0.16)],
		3: [Vector2(-0.16, -0.16), Vector2(0, 0), Vector2(0.16, 0.16)],
		4: [Vector2(-0.16, -0.16), Vector2(-0.16, 0.16), Vector2(0.16, -0.16), Vector2(0.16, 0.16)],
		5: [Vector2(-0.16, -0.16), Vector2(-0.16, 0.16), Vector2(0, 0), Vector2(0.16, -0.16), Vector2(0.16, 0.16)],
		6: [Vector2(-0.16, -0.18), Vector2(-0.16, 0), Vector2(-0.16, 0.18), Vector2(0.16, -0.18), Vector2(0.16, 0), Vector2(0.16, 0.18)],
	}

	for d in 2:
		var holder := Node3D.new()
		holder.position = Vector3(4.35 + d * 0.75, TOP_Y + 0.33, 2.90)
		board_root.add_child(holder)

		var dm := MeshInstance3D.new()
		dm.mesh = die
		dm.material_override = dmat
		holder.add_child(dm)

		var groups := {}
		for face in layouts.keys():
			var g := Node3D.new()
			for off in layouts[face]:
				var pm := MeshInstance3D.new()
				pm.mesh = pip
				pm.material_override = pmat
				pm.position = Vector3(float(off.x), 0.32, float(off.y))
				g.add_child(pm)
			g.visible = false
			holder.add_child(g)
			groups[face] = g
		pip_groups.append(groups)
		dice_nodes.append(holder)


func _roll() -> void:
	for i in dice_nodes.size():
		var v := 1 + (randi() % 6)
		var groups: Dictionary = pip_groups[i]
		for face in groups.keys():
			groups[face].visible = int(face) == v
		var holder: Node3D = dice_nodes[i]
		holder.rotation = Vector3(0, deg_to_rad(-14 + randi() % 28), 0)
	if status_label:
		status_label.text = "دور: أبيض — ارمي الزهر"
	_play("dice")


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

	var t := UIKit.label("طاولة", 50, Color(1.0, 0.91, 0.66), true)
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

	status_label = UIKit.label("دور: أبيض — ارمي الزهر", 24, Color(0.95, 0.90, 0.78))
	status_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	status_label.offset_left = 26
	status_label.offset_top = 24
	status_label.offset_right = 520
	status_label.offset_bottom = 60
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	status_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	status_label.add_theme_constant_override("shadow_offset_x", 1)
	status_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(status_label)

	var roll := UIKit.button("ارمي الزهر", 28, Vector2(250, 64))
	var rb := StyleBoxFlat.new()
	rb.bg_color = Color(0.13, 0.10, 0.24, 0.96)
	rb.set_border_width_all(2)
	rb.border_color = UIKit.GOLD
	rb.set_corner_radius_all(20)
	rb.content_margin_left = 20
	rb.content_margin_right = 20
	rb.content_margin_top = 8
	rb.content_margin_bottom = 8
	var rb2 := rb.duplicate()
	rb2.bg_color = Color(0.20, 0.15, 0.34, 0.98)
	for st in ["normal", "hover", "pressed", "disabled"]:
		roll.add_theme_stylebox_override(st, rb2 if st != "normal" else rb)
	roll.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	roll.offset_left = -272
	roll.offset_right = -22
	roll.offset_top = -86
	roll.offset_bottom = -18
	roll.grow_vertical = Control.GROW_DIRECTION_BEGIN
	roll.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	roll.pressed.connect(_roll)
	add_child(roll)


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
