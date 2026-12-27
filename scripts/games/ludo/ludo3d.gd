extends Control
## لودو ثلاثي الأبعاد — ترابيزة خشب حقيقية، بيادق مجسّمة، زهر بيتقلّب، إضاءة دافية.
## المنطق نفسه بتاع النسخة 2D، اللي اتغيّر هو طبقة العرض بس.

signal request_menu
signal restart_requested(opts: Dictionary)

const CELLW := 1.0
const TOP_Y := 0.94
const HOME_R := 56
const LAST_RING := 50

const PCOLORS := [
	Color(0.72, 0.10, 0.10),
	Color(0.06, 0.42, 0.20),
	Color(0.86, 0.62, 0.10),
	Color(0.10, 0.24, 0.66),
]
const PNAMES := ["أحمر", "أخضر", "أصفر", "أزرق"]
const START := [1, 14, 27, 40]
const SAFE := [1, 9, 14, 22, 27, 35, 40, 48]
const BASES := [Vector2i(0, 0), Vector2i(9, 0), Vector2i(9, 9), Vector2i(0, 9)]
const WELLS := [Vector2(1.95, 1.95), Vector2(4.05, 1.95), Vector2(1.95, 4.05), Vector2(4.05, 4.05)]

var options := {"players": 4, "mode": "ai"}
var pieces := 3

var ring: Array = []
var home_cols: Array = []
var n_players := 4
var mode := "ai"
var active_players: Array[int] = []
var positions: Array = []
var token_nodes: Array = []
var ai_flags: Array[bool] = []
var pnames: Array[String] = []

var current := 0
var dice_value := 0
var sixes := 0
var busy := false
var finished := false
var awaiting_pick := false
var legal: Array = []
var finished_count: Array[int] = []

# --- 3D
var viewport_container: SubViewportContainer
var vp: SubViewport
var world: Node3D
var cam: Camera3D
var dice: Node3D
var dice_home := Vector3(5.4, 0.64, 10.6)
var token_meshes: Array = []
var lantern_lights: Array = []

# --- UI
var panel: NinePatchRect
var turn_label: Label
var status_label: Label
var hint_label: Label
var roll_button: Button
var row_labels: Array = []
var sfx: AudioStreamPlayer
var forced_roll := 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	_build_geometry()
	n_players = int(options.get("players", 4))
	pieces = int(options.get("pieces", 4))
	mode = String(options.get("mode", "ai"))
	active_players.clear()
	for _p in ([0, 2] if n_players == 2 else [0, 1, 2, 3]):
		active_players.append(_p)
	_build_players()
	_build_viewport()
	_build_environment()
	_build_table()
	_build_board()
	_contact_shadow(Vector3(0, 0.012, 0), 25.0, 0.55)
	_contact_shadow(Vector3(0, 0.016, 0), 18.0, 0.45)
	_build_tokens()
	_build_dice()
	_build_vignette()
	_build_hud()
	_build_audio()
	_refresh_tokens(true)
	_update_turn_ui()
	await get_tree().process_frame
	await get_tree().process_frame
	print("DBG self=", size, " cont=", viewport_container.size, " vp=", vp.size, " panel=", panel.size, " kids=", world.get_child_count())
	_next_turn_start()


# ------------------------------------------------------------------ geometry
func _build_geometry() -> void:
	ring.clear()
	for x in range(0, 6):
		ring.append(Vector2i(x, 6))
	for y in range(5, -1, -1):
		ring.append(Vector2i(6, y))
	ring.append(Vector2i(7, 0))
	for y in range(0, 6):
		ring.append(Vector2i(8, y))
	for x in range(9, 15):
		ring.append(Vector2i(x, 6))
	ring.append(Vector2i(14, 7))
	for x in range(14, 8, -1):
		ring.append(Vector2i(x, 8))
	for y in range(9, 15):
		ring.append(Vector2i(8, y))
	ring.append(Vector2i(7, 14))
	for y in range(14, 8, -1):
		ring.append(Vector2i(6, y))
	for x in range(5, -1, -1):
		ring.append(Vector2i(x, 8))
	ring.append(Vector2i(0, 7))
	home_cols = [
		[Vector2i(1, 7), Vector2i(2, 7), Vector2i(3, 7), Vector2i(4, 7), Vector2i(5, 7)],
		[Vector2i(7, 1), Vector2i(7, 2), Vector2i(7, 3), Vector2i(7, 4), Vector2i(7, 5)],
		[Vector2i(13, 7), Vector2i(12, 7), Vector2i(11, 7), Vector2i(10, 7), Vector2i(9, 7)],
		[Vector2i(7, 13), Vector2i(7, 12), Vector2i(7, 11), Vector2i(7, 10), Vector2i(7, 9)],
	]


func _build_players() -> void:
	positions.clear()
	ai_flags.clear()
	pnames.clear()
	finished_count.clear()
	for p in 4:
		var row: Array = []
		for _i in pieces:
			row.append(-1)
		positions.append(row)
		finished_count.append(0)
		var is_active: bool = p in active_players
		ai_flags.append(is_active and mode == "ai" and (p != 0 or bool(options.get("all_ai", false))))
		pnames.append(PNAMES[p] if is_active else "—")


func _cell_world(c: Vector2i, y: float = TOP_Y) -> Vector3:
	return Vector3((c.x + 0.5 - 7.5) * CELLW, y, (c.y + 0.5 - 7.5) * CELLW)


func _base_world(p: int, t: int, y: float = TOP_Y) -> Vector3:
	var b: Vector2i = BASES[p]
	var w: Vector2 = WELLS[t % 4]
	return Vector3((b.x + w.x - 7.5) * CELLW, y, (b.y + w.y - 7.5) * CELLW)


func _token_world(p: int, t: int) -> Vector3:
	var r: int = positions[p][t]
	if r < 0:
		return _base_world(p, t)
	if r <= LAST_RING:
		return _stack(p, t, _cell_world(ring[(int(START[p]) + r) % ring.size()]))
	if r < HOME_R:
		return _stack(p, t, _cell_world(home_cols[p][r - 51]))
	return Vector3(0, TOP_Y, 0)


func _stack(p: int, t: int, base: Vector3) -> Vector3:
	var same := 0
	for i in pieces:
		if i == t:
			continue
		if positions[p][i] == positions[p][t]:
			same += 1
	if same == 0:
		return base
	var a := -PI / 2.0 + t * (PI / 2.0)
	return base + Vector3(cos(a), 0, sin(a)) * 0.26


# ------------------------------------------------------------------ 3D world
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
	key.light_energy = 5.2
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


func _build_board() -> void:
	# إطار خشب غامق
	var frame := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(16.6, 0.9, 16.6)
	frame.mesh = fb
	frame.position = Vector3(0, 0.45, 0)
	var fm := _pbr("wood_dark", "Wood051_1K-JPG", Vector3(2.4, 2.4, 1))
	fm.albedo_color = Color(0.52, 0.36, 0.24)
	fm.roughness = 0.42
	frame.material_override = fm
	world.add_child(frame)

	# شريط ذهبي حول البورد
	var inlay := MeshInstance3D.new()
	var ib := BoxMesh.new()
	ib.size = Vector3(15.6, 0.05, 15.6)
	inlay.mesh = ib
	inlay.position = Vector3(0, 0.895, 0)
	var im := StandardMaterial3D.new()
	im.albedo_color = Color(0.88, 0.68, 0.30)
	im.metallic = 0.85
	im.roughness = 0.48
	inlay.material_override = im
	world.add_child(inlay)

	# سطح اللعب — تكستشر مرسوم بدقة 2048
	var surf := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(15.0, 15.0)
	surf.mesh = pm
	surf.position = Vector3(0, 0.935, 0)
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = load("res://assets3d/ludo_board.png")
	if ResourceLoader.exists("res://assets3d/ludo_board_n.png"):
		sm.normal_enabled = true
		sm.normal_texture = load("res://assets3d/ludo_board_n.png")
		sm.normal_scale = 0.45
	sm.roughness = 0.48
	sm.metallic = 0.0
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	surf.material_override = sm
	world.add_child(surf)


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


func _pawn_mesh() -> ArrayMesh:
	var prof := [
		Vector2(0.000, 0.000), Vector2(0.330, 0.000), Vector2(0.348, 0.024),
		Vector2(0.330, 0.056), Vector2(0.262, 0.076), Vector2(0.205, 0.094),
		Vector2(0.152, 0.132), Vector2(0.118, 0.192), Vector2(0.100, 0.262),
		Vector2(0.094, 0.330), Vector2(0.100, 0.392), Vector2(0.128, 0.428),
		Vector2(0.162, 0.448), Vector2(0.166, 0.472), Vector2(0.118, 0.502),
		Vector2(0.104, 0.522), Vector2(0.150, 0.562), Vector2(0.192, 0.614),
		Vector2(0.208, 0.668), Vector2(0.196, 0.722), Vector2(0.160, 0.768),
		Vector2(0.098, 0.798), Vector2(0.000, 0.808),
	]
	return _lathe(prof, 40)


func _build_tokens() -> void:
	token_meshes.clear()
	token_nodes.clear()
	var mesh := _pawn_mesh()
	for p in 4:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = PCOLORS[p]
		mat.roughness = 0.34
		mat.metallic = 0.0
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.25
		mat.clearcoat_roughness = 0.22
		token_meshes.append(mat)
		var row: Array = []
		for t in pieces:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = mat
			mi.scale = Vector3(0.95, 0.95, 0.95)
			mi.position = _base_world(p, t)
			world.add_child(mi)
			row.append(mi)
		token_nodes.append(row)


func _se(w: float, e: float) -> float:
	var c := cos(w)
	return signf(c) * pow(absf(c), e)


func _sn(w: float, e: float) -> float:
	var s := sin(w)
	return signf(s) * pow(absf(s), e)


func _rounded_box_mesh(size: Vector3, e: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []
	for iv in range(segs + 1):
		var v := -PI / 2.0 + PI * float(iv) / float(segs)
		var row: Array = []
		for iu in range(segs + 1):
			var u := -PI + TAU * float(iu) / float(segs)
			row.append(Vector3(
				size.x * 0.5 * _se(v, e) * _se(u, e),
				size.y * 0.5 * _sn(v, e),
				size.z * 0.5 * _se(v, e) * _sn(u, e)))
		pts.append(row)
	for iv in segs:
		for iu in segs:
			var a: Vector3 = pts[iv][iu]
			var b: Vector3 = pts[iv][iu + 1]
			var c: Vector3 = pts[iv + 1][iu + 1]
			var d: Vector3 = pts[iv + 1][iu]
			st.add_vertex(a)
			st.add_vertex(c)
			st.add_vertex(b)
			st.add_vertex(a)
			st.add_vertex(d)
			st.add_vertex(c)
	st.index()
	st.generate_normals()
	return st.commit()


const FACE_ROT := {
	1: Vector3(0, 0, 0),
	6: Vector3(PI, 0, 0),
	2: Vector3(-PI / 2, 0, 0),
	5: Vector3(PI / 2, 0, 0),
	3: Vector3(0, 0, PI / 2),
	4: Vector3(0, 0, -PI / 2),
}
const FACE_PIPS := {
	1: [Vector2(0, 0)],
	2: [Vector2(-0.24, -0.24), Vector2(0.24, 0.24)],
	3: [Vector2(-0.26, -0.26), Vector2(0, 0), Vector2(0.26, 0.26)],
	4: [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)],
	5: [Vector2(-0.27, -0.27), Vector2(0.27, -0.27), Vector2(0, 0), Vector2(-0.27, 0.27), Vector2(0.27, 0.27)],
	6: [Vector2(-0.25, -0.28), Vector2(-0.25, 0), Vector2(-0.25, 0.28),
		Vector2(0.25, -0.28), Vector2(0.25, 0), Vector2(0.25, 0.28)],
}
const FACE_NORMAL := {
	1: Vector3(0, 1, 0),
	6: Vector3(0, -1, 0),
	2: Vector3(0, 0, 1),
	5: Vector3(0, 0, -1),
	3: Vector3(1, 0, 0),
	4: Vector3(-1, 0, 0),
}


func _build_dice() -> void:
	dice = Node3D.new()
	dice.position = dice_home
	world.add_child(dice)

	var size := 1.22
	var body := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(size, size, size)
	bmesh.subdivide_width = 0
	bmesh.subdivide_height = 0
	bmesh.subdivide_depth = 0
	body.mesh = bmesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.97, 0.95, 0.90)
	mat.roughness = 0.22
	mat.metallic = 0.0
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.9
	mat.clearcoat_roughness = 0.08
	body.material_override = mat
	dice.add_child(body)

	var pip_mat := StandardMaterial3D.new()
	pip_mat.albedo_color = Color(0.09, 0.07, 0.06)
	pip_mat.roughness = 0.35

	var pip_mesh := CylinderMesh.new()
	pip_mesh.top_radius = 0.080
	pip_mesh.bottom_radius = 0.080
	pip_mesh.height = 0.026
	pip_mesh.radial_segments = 18
	pip_mesh.rings = 1

	var half := size * 0.5 - 0.010
	for f in [1, 2, 3, 4, 5, 6]:
		var nrm: Vector3 = FACE_NORMAL[f]
		var side: Vector3
		if absf(nrm.y) > 0.5:
			side = Vector3.RIGHT
		elif absf(nrm.z) > 0.5:
			side = Vector3.RIGHT
		else:
			side = Vector3(0, 0, -nrm.x)
		var fwd: Vector3 = nrm.cross(side).normalized()
		var rot := Basis(side, nrm, fwd)
		for pv in FACE_PIPS[f]:
			var pip := MeshInstance3D.new()
			pip.mesh = pip_mesh
			pip.material_override = pip_mat
			pip.transform = Transform3D(rot, nrm * half + side * (pv.x * 1.05) + fwd * (pv.y * 1.05))
			dice.add_child(pip)

	var glow := OmniLight3D.new()
	glow.position = Vector3(-0.6, 1.6, -0.8)
	glow.light_color = Color(1.0, 0.88, 0.68)
	glow.light_energy = 1.6
	glow.omni_range = 5.0
	dice.add_child(glow)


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
func _build_hud() -> void:
	# شريط علوي RTL: زر القائمة على أقصى اليمين، والعنوان والحالة على يمينه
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

	var t := UIKit.label("لودو", 50, Color(1.0, 0.91, 0.66), true)
	t.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	t.offset_left = -820
	t.offset_right = -382
	t.offset_top = 22
	t.offset_bottom = 76
	t.grow_vertical = Control.GROW_DIRECTION_END
	t.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	t.add_theme_constant_override("shadow_offset_x", 2)
	t.add_theme_constant_override("shadow_offset_y", 3)
	add_child(t)

	status_label = UIKit.label("", 23, Color(0.95, 0.90, 0.78))
	status_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	status_label.offset_left = -960
	status_label.offset_right = -382
	status_label.offset_top = 72
	status_label.offset_bottom = 104
	status_label.grow_vertical = Control.GROW_DIRECTION_END
	status_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	status_label.add_theme_constant_override("shadow_offset_x", 1)
	status_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(status_label)

	# لوحة جانبية على اليمين
	panel = _np("res://assets3d/ui_frame.png", 44)
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -366.0
	panel.offset_right = -10.0
	panel.offset_top = 88.0
	panel.offset_bottom = -12.0
	add_child(panel)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var legend := UIKit.label("بيت · بورد · خلّص", 19, Color(0.82, 0.75, 0.6))
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(legend)

	var chip := _np("res://assets3d/ui_chip.png", 30)
	chip.custom_minimum_size = Vector2(0, 86)
	box.add_child(chip)
	turn_label = UIKit.label("", 38, Color(1.0, 0.86, 0.5), true)
	turn_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turn_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	turn_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	turn_label.add_theme_constant_override("shadow_offset_x", 2)
	turn_label.add_theme_constant_override("shadow_offset_y", 2)
	chip.add_child(turn_label)

	for p in active_players:
		var row := _np("res://assets3d/ui_card.png", 26)
		row.custom_minimum_size = Vector2(0, 72)
		box.add_child(row)

		var hb := HBoxContainer.new()
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 14
		hb.offset_right = -16
		hb.add_theme_constant_override("separation", 10)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(hb)

		var icon := TextureRect.new()
		icon.texture = UIKit.tex("pawn_%s.png" % ["red", "green", "yellow", "blue"][p])
		icon.custom_minimum_size = Vector2(46, 46)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(icon)

		var cnt := UIKit.label("0/%d" % pieces, 24, UIKit.GOLD)
		cnt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hb.add_child(cnt)

		var nm := UIKit.label(pnames[p], 26, Color(0.96, 0.91, 0.82))
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hb.add_child(nm)

		row_labels.append({"panel": row, "pos": cnt, "player": p})

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)

	hint_label = UIKit.label("", 22, Color(1, 0.9, 0.6))
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint_label)

	roll_button = _gold_button("ارمي الزهر", 36, Vector2(0, 96))
	roll_button.pressed.connect(_on_roll_pressed)
	box.add_child(roll_button)


func _build_audio() -> void:
	sfx = AudioStreamPlayer.new()
	add_child(sfx)


func _play(name: String) -> void:
	var path := "res://assets/audio/%s.wav" % name
	if ResourceLoader.exists(path):
		sfx.stream = load(path)
		sfx.play()


# ------------------------------------------------------------------ tokens
func _refresh_tokens(instant: bool = false) -> void:
	for p in 4:
		for t in pieces:
			var mi: MeshInstance3D = token_nodes[p][t]
			mi.visible = p in active_players
			if not mi.visible:
				continue
			var target := _token_world(p, t)
			if instant:
				mi.position = target
			else:
				var tw := create_tween()
				tw.tween_property(mi, "position", target, 0.16)
	_update_rows()


func _update_rows() -> void:
	for i in row_labels.size():
		var p: int = row_labels[i]["player"]
		var done := 0
		var on_board := 0
		var in_base := 0
		for t in pieces:
			var r: int = positions[p][t]
			if r == HOME_R:
				done += 1
			elif r < 0:
				in_base += 1
			else:
				on_board += 1
		row_labels[i]["pos"].text = "%d · %d · %d" % [in_base, on_board, done]


# ------------------------------------------------------------------ rules
func _legal_moves(p: int, d: int) -> Array:
	var out: Array = []
	for t in pieces:
		var r: int = positions[p][t]
		if r == HOME_R:
			continue
		if r < 0:
			if d == 6 and not _own_blocked_start(p):
				out.append([p, t])
			continue
		var nr := r + d
		if nr > HOME_R:
			continue
		out.append([p, t])
	return out


func _own_blocked_start(p: int) -> bool:
	for t in pieces:
		if positions[p][t] == 0:
			return true
	return false


func _apply_move(p: int, t: int, d: int) -> void:
	var r: int = positions[p][t]
	var node: MeshInstance3D = token_nodes[p][t]
	if r < 0:
		positions[p][t] = 0
		var target := _token_world(p, t)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(node, "position", target, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await tw.finished
		_refresh_tokens()
		return
	var target_r := r + d
	var from := r
	while from < target_r:
		from += 1
		var prev := node.position
		positions[p][t] = from
		var next := _token_world(p, t)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_method(func(k: float):
			node.position = prev.lerp(next, k) + Vector3(0, sin(k * PI) * 0.34, 0)
		, 0.0, 1.0, 0.095)
		await tw.finished
		node.position = next
		_play("hop")
	positions[p][t] = target_r
	_refresh_tokens()


func _capture_at(p: int, mover: int = -1) -> bool:
	var r := -1
	var abs_idx := -1
	var captured := false
	if mover >= 0 and positions[p][mover] >= 0 and positions[p][mover] <= LAST_RING:
		abs_idx = (int(START[p]) + positions[p][mover]) % ring.size()
	for t in pieces:
		if abs_idx >= 0:
			break
		if positions[p][t] == HOME_R or positions[p][t] < 0:
			continue
		r = positions[p][t]
		if r <= LAST_RING:
			abs_idx = (int(START[p]) + r) % ring.size()
			break
	if abs_idx < 0 or abs_idx in SAFE:
		return false
	for q in 4:
		if q == p or not (q in active_players):
			continue
		for t in pieces:
			var rr: int = positions[q][t]
			if rr < 0 or rr > LAST_RING:
				continue
			if (int(START[q]) + rr) % ring.size() == abs_idx:
				positions[q][t] = -1
				captured = true
				_play("snake")
	if captured:
		_refresh_tokens()
		status_label.text = "ضرب! قطعة %s رجعت للبيت" % PNAMES[p]
	return captured


# ------------------------------------------------------------------ turn flow
func _on_roll_pressed() -> void:
	if busy or finished or awaiting_pick:
		return
	_do_roll()


func _do_roll() -> void:
	busy = true
	roll_button.disabled = true
	dice_value = forced_roll if forced_roll > 0 else randi_range(1, 6)
	forced_roll = 0
	await _animate_dice(dice_value)
	_play("dice")
	status_label.text = "%s رمى %d" % [pnames[current], dice_value]
	if bool(options.get("verbose", false)):
		print("ROLL p%d d%d pos=%s" % [current, dice_value, str(positions[current])])

	legal = _legal_moves(current, dice_value)
	if legal.is_empty():
		status_label.text = "%s مفيش حركة بـ %d" % [pnames[current], dice_value]
		await get_tree().create_timer(0.6).timeout
		await _end_turn(dice_value == 6)
		return

	if legal.size() == 1:
		await _play_move(legal[0][0], legal[0][1])
		return

	# لو كل الحركات المتاحة هي خروج قطعة من البيت، مفيش اختيار أصلاً — نلعبها فورًا
	var all_base := true
	for m in legal:
		if positions[m[0]][m[1]] >= 0:
			all_base = false
			break
	if all_base:
		await _play_move(legal[0][0], legal[0][1])
		return

	if ai_flags[current]:
		var idx := _ai_choice(legal)
		await _play_move(legal[idx][0], legal[idx][1])
		return

	awaiting_pick = true
	hint_label.text = "دوس على القطعة اللي تتحرك"
	roll_button.disabled = true


func _play_move(p: int, t: int) -> void:
	awaiting_pick = false
	hint_label.text = ""
	var d := dice_value
	var was_base: bool = positions[p][t] < 0
	await _apply_move(p, t, d)
	if not was_base:
		_capture_at(p, t)
	_refresh_tokens()

	if positions[p][t] == HOME_R:
		finished_count[p] += 1
		_play("ladder")
		status_label.text = "%s وصل قطعة للبيت (%d/4)" % [pnames[p], finished_count[p]]
		_refresh_tokens()
		if finished_count[p] == pieces:
			await _win(p)
			return

	await _end_turn(d == 6)


func _end_turn(again: bool) -> void:
	busy = false
	if again:
		sixes += 1
		if sixes >= 3:
			sixes = 0
			status_label.text = "٣ ستات ورا بعض — الدور يعدي"
			await get_tree().create_timer(0.6).timeout
			_advance()
		else:
			status_label.text = "ستة! %s يرمي تاني" % pnames[current]
	else:
		sixes = 0
		_advance()
	_update_turn_ui()
	_next_turn_start()


func _advance() -> void:
	var i := active_players.find(current)
	i = (i + 1) % active_players.size()
	current = active_players[i]


func _next_turn_start() -> void:
	if finished:
		return
	if ai_flags[current]:
		roll_button.disabled = true
		await get_tree().create_timer(0.65).timeout
		if not finished and ai_flags[current] and not busy and not awaiting_pick:
			_do_roll()
	else:
		roll_button.disabled = false


func _ai_choice(moves: Array) -> int:
	var best := 0
	var best_score := -999
	for i in moves.size():
		var p: int = moves[i][0]
		var t: int = moves[i][1]
		var score := 0
		var r: int = positions[p][t]
		if r < 0:
			score = 40
		else:
			var nr := r + dice_value
			if nr == HOME_R:
				score = 100
			elif nr > LAST_RING:
				score = 60
			else:
				score = int(nr / 4)
				var abs_idx: int = (int(START[p]) + nr) % ring.size()
				for q in active_players:
					if q == p:
						continue
					for k in 4:
						var rr: int = positions[q][k]
						if rr >= 0 and rr <= LAST_RING and (int(START[q]) + rr) % ring.size() == abs_idx and not (abs_idx in SAFE):
							score += 80
		if score > best_score:
			best_score = score
			best = i
	return best


func _update_turn_ui() -> void:
	if turn_label == null:
		return
	turn_label.text = "دور: %s" % pnames[current]
	turn_label.add_theme_color_override("font_color", PCOLORS[current].lightened(0.55))
	for i in row_labels.size():
		var p: int = row_labels[i]["player"]
		var row: NinePatchRect = row_labels[i]["panel"]
		row.modulate = Color(1.18, 1.12, 1.0) if p == current else Color(0.72, 0.70, 0.68)


# ------------------------------------------------------------------ dice anim
func _animate_dice(value: int) -> void:
	var q_from := dice.quaternion
	var q_target := Quaternion(Basis.from_euler(FACE_ROT[value]))
	var rest := dice_home
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(dice, "position:y", rest.y + 2.3, 0.26).set_ease(Tween.EASE_OUT)
	var q_mid := q_from * Quaternion(Vector3(1, 0.4, 0.2).normalized(), deg_to_rad(320))
	tw.tween_property(dice, "quaternion", q_mid, 0.26)
	tw.chain()
	tw.set_parallel(true)
	tw.tween_property(dice, "position:y", rest.y, 0.30).set_ease(Tween.EASE_IN)
	tw.tween_property(dice, "quaternion", q_target, 0.30).set_ease(Tween.EASE_OUT)
	tw.chain()
	tw.tween_property(dice, "position:y", rest.y + 0.28, 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_property(dice, "position:y", rest.y, 0.12).set_ease(Tween.EASE_IN)
	await tw.finished
	dice.quaternion = q_target


# ------------------------------------------------------------------ input
func _input(event: InputEvent) -> void:
	if not awaiting_pick or busy:
		return
	var pos := Vector2.ZERO
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pos = event.position
	else:
		return
	if _pick_token(pos):
		get_viewport().set_input_as_handled()


func _to_vp(p: Vector2) -> Vector2:
	if viewport_container == null or vp == null or viewport_container.size.x < 1.0:
		return p
	var local: Vector2 = viewport_container.get_global_transform_with_canvas().affine_inverse() * p
	return local * (Vector2(vp.size) / viewport_container.size)


func _pick_token(window_pos: Vector2) -> bool:
	var pos := _to_vp(window_pos)
	var best := -1
	var best_d := 1e9
	for i in legal.size():
		var mi: MeshInstance3D = token_nodes[legal[i][0]][legal[i][1]]
		var sp: Vector2 = cam.unproject_position(mi.position + Vector3(0, 0.55, 0))
		var d := sp.distance_to(pos)
		if d < best_d:
			best_d = d
			best = i
	if best >= 0 and best_d < 110.0:
		var m: Array = legal[best]
		awaiting_pick = false
		hint_label.text = ""
		_play_move(m[0], m[1])
		return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if not awaiting_pick:
		return
	var pos := Vector2.ZERO
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pos = event.position
	else:
		return
	_pick_token(pos)


func demo_pose() -> void:
	positions = [
		[3, 12, -1, -1],
		[8, 20, 25, -1],
		[30, 44, 51, 54],
		[17, 40, -1, -1],
	]
	finished_count = [0, 0, 0, 0]
	dice_value = 5
	dice.quaternion = Quaternion(Basis.from_euler(FACE_ROT[5]))
	status_label.text = "أحمر رمى 5"
	_refresh_tokens(true)
	_update_rows()


# ------------------------------------------------------------------ win
func _win(p: int) -> void:
	finished = true
	_play("win")
	status_label.text = "%s كسب اللعبة!" % pnames[p]
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)

	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.01, 0.03, 0.72)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var card := UIKit.make_panel()
	card.custom_minimum_size = Vector2(560, 380)
	center.add_child(card)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 30
	box.offset_right = -30
	box.offset_top = 34
	box.offset_bottom = -30
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	card.add_child(box)

	var t := UIKit.label("%s كسب!" % pnames[p], 52, UIKit.GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)

	var again := UIKit.button("العب تاني", 34, Vector2(0, 84))
	again.pressed.connect(func():
		layer.queue_free()
		restart_requested.emit(options))
	box.add_child(again)

	var back := UIKit.button("القائمة", 28, Vector2(0, 64))
	back.pressed.connect(func(): request_menu.emit())
	box.add_child(back)
