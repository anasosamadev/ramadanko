extends Control
## لودو — ٤ قطع لكل لاعب، ٥٢ خانة، ضرب، وأعمدة البيت.

signal request_menu
signal restart_requested(opts: Dictionary)

const CELL := 60.0
const BOARD := 900.0
const TOKEN_SCALE := 0.22
const HOME_R := 56
const LAST_RING := 50

const PCOLORS := [
	Color(0.80, 0.22, 0.22),
	Color(0.20, 0.56, 0.34),
	Color(0.90, 0.68, 0.18),
	Color(0.22, 0.40, 0.78),
]
const PNAMES := ["أحمر", "أخضر", "أصفر", "أزرق"]
const PTOKENS := ["pawn_red.png", "pawn_green.png", "pawn_yellow.png", "pawn_blue.png"]
const START := [1, 14, 27, 40]
const SAFE := [1, 9, 14, 22, 27, 35, 40, 48]
const BASES := [Vector2i(0, 0), Vector2i(9, 0), Vector2i(9, 9), Vector2i(0, 9)]

var options := {"players": 4, "mode": "ai"}

var ring: Array[Vector2i] = []
var home_cols: Array = []
var n_players := 4
var mode := "ai"
var active_players: Array[int] = []
var positions: Array = []          # positions[player][token] = -1..56
var tokens: Array = []             # tokens[player][token] = Sprite2D
var ai_flags: Array[bool] = []
var pnames: Array[String] = []

var current := 0
var dice_value := 0
var sixes := 0
var busy := false
var finished := false
var awaiting_pick := false
var legal: Array = []              # [[player, token], ...]
var finished_count: Array[int] = []

var board: Node2D
var dice_sprite: Sprite2D
var roll_button: Button
var turn_label: Label
var status_label: Label
var hint_label: Label
var row_labels: Array[Dictionary] = []
var sfx: AudioStreamPlayer
var marker: Node2D


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_geometry()
	n_players = int(options.get("players", 4))
	mode = String(options.get("mode", "ai"))
	if n_players == 2:
		active_players = [0, 2]
	else:
		active_players = [0, 1, 2, 3]
	_build_players()
	_build_topbar()
	_build_board()
	_build_side_panel()
	_build_audio()
	_refresh_tokens(true)
	_update_turn_ui()
	_next_turn_start()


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
	tokens.clear()
	ai_flags.clear()
	pnames.clear()
	finished_count.clear()
	for p in 4:
		positions.append([-1, -1, -1, -1])
		tokens.append([])
		finished_count.append(0)
		var is_active: bool = p in active_players
		ai_flags.append(is_active and mode == "ai" and (p != 0 or bool(options.get("all_ai", false))))
		pnames.append(PNAMES[p] if is_active else "—")


# ---------------------------------------------------------------- board draw
func _build_board() -> void:
	var shadow := ColorRect.new()
	shadow.color = Color(0, 0, 0, 0.45)
	shadow.position = Vector2(62, 158)
	shadow.size = Vector2(920, 920)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shadow)

	var frame := UIKit.make_panel()
	frame.position = Vector2(50, 140)
	frame.size = Vector2(920, 920)
	add_child(frame)

	var clip := Control.new()
	clip.position = Vector2(60, 150)
	clip.size = Vector2(BOARD, BOARD)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)

	board = Node2D.new()
	clip.add_child(board)
	board.draw.connect(_draw_board)

	marker = Node2D.new()
	marker.draw.connect(_draw_marker)
	clip.add_child(marker)

	for p in 4:
		for t in 4:
			var tok := Sprite2D.new()
			tok.texture = UIKit.tex(PTOKENS[p])
			tok.scale = Vector2(TOKEN_SCALE, TOKEN_SCALE)
			tok.offset = Vector2(0, -46)
			tok.position = _base_slot(p, t)
			tok.visible = false
			board.add_child(tok)
			tokens[p].append(tok)

	var light := Sprite2D.new()
	light.texture = UIKit.tex("glow.png")
	light.position = Vector2(BOARD * 0.3, BOARD * 0.2)
	light.scale = Vector2(5.4, 4.6)
	light.modulate = Color(1.0, 0.86, 0.55, 0.14)
	var lmat := CanvasItemMaterial.new()
	lmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = lmat
	board.add_child(light)


func _draw_board() -> void:
	board.draw_rect(Rect2(0, 0, BOARD, BOARD), Color(0.10, 0.07, 0.05))
	# bases — solid colour with four white wells, like the reference board
	for p in 4:
		var o: Vector2i = BASES[p]
		var r := Rect2(o.x * CELL, o.y * CELL, CELL * 6, CELL * 6)
		var c: Color = PCOLORS[p]
		board.draw_rect(r, c)
		board.draw_rect(r.grow(-6), c.lightened(0.18), false, 4.0)
		board.draw_rect(r.grow(-34), Color(1, 1, 1, 0.92))
		for t in 4:
			var s2 := _base_slot(p, t)
			board.draw_circle(s2, CELL * 0.40, c.darkened(0.05))
			board.draw_circle(s2, CELL * 0.34, Color(1, 1, 1, 0.96))
	# ring cells
	for i in ring.size():
		var cell: Vector2i = ring[i]
		var rect := Rect2(cell.x * CELL + 2, cell.y * CELL + 2, CELL - 4, CELL - 4)
		var col := Color(0.99, 0.97, 0.92)
		var is_start := false
		for p in 4:
			if i == START[p]:
				col = PCOLORS[p]
				is_start = true
		board.draw_rect(rect, col)
		board.draw_rect(rect, Color(0.55, 0.48, 0.36, 0.55), false, 2.0)
		var centre := Vector2(cell.x * CELL + CELL / 2, cell.y * CELL + CELL / 2)
		if i in SAFE:
			if is_start:
				_draw_star(centre, CELL * 0.30, Color(1, 1, 1, 0.9))
			else:
				_draw_star(centre, CELL * 0.28, Color(0.62, 0.55, 0.42, 0.55))
	# home columns
	for p in 4:
		for k in 5:
			var cell2: Vector2i = home_cols[p][k]
			var rect2 := Rect2(cell2.x * CELL + 2, cell2.y * CELL + 2, CELL - 4, CELL - 4)
			board.draw_rect(rect2, PCOLORS[p])
			board.draw_rect(rect2, Color(0.55, 0.48, 0.36, 0.45), false, 2.0)
	# centre
	var cx := 7.5 * CELL
	var cy := 7.5 * CELL
	var half := CELL * 1.5
	var corners := [Vector2(cx - half, cy - half), Vector2(cx + half, cy - half),
		Vector2(cx + half, cy + half), Vector2(cx - half, cy + half)]
	board.draw_rect(Rect2(cx - half, cy - half, half * 2, half * 2), Color(0.99, 0.97, 0.92))
	for p in 4:
		var a: Vector2 = corners[p]
		var b: Vector2 = corners[(p + 1) % 4]
		board.draw_colored_polygon(PackedVector2Array([Vector2(cx, cy), a, b]), PCOLORS[p])
	board.draw_rect(Rect2(cx - half, cy - half, half * 2, half * 2), Color(0.35, 0.28, 0.18), false, 3.0)


func _draw_star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr: float = r if i % 2 == 0 else r * 0.44
		var a: float = -PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	board.draw_colored_polygon(pts, col)


func _draw_marker() -> void:
	pass
	if not awaiting_pick:
		return
	for m in legal:
		var p: int = m[0]
		var t: int = m[1]
		var pos := _token_pos(p, t)
		marker.draw_arc(pos, CELL * 0.42, 0, TAU, 28, Color(1, 0.92, 0.55, 0.95), 4.0)


# ---------------------------------------------------------------- positions
func _base_slot(p: int, t: int) -> Vector2:
	var o: Vector2i = BASES[p]
	var dx := 1.5 if (t % 2 == 0) else 3.5
	var dy := 1.5 if (t < 2) else 3.5
	return Vector2((o.x + dx) * CELL, (o.y + dy) * CELL)


func _ring_pos(idx: int) -> Vector2:
	var c: Vector2i = ring[idx % ring.size()]
	return Vector2(c.x * CELL + CELL / 2, c.y * CELL + CELL / 2)


func _token_pos(p: int, t: int) -> Vector2:
	var r: int = positions[p][t]
	if r < 0:
		return _base_slot(p, t)
	if r <= LAST_RING:
		var base := _ring_pos((int(START[p]) + r) % ring.size())
		return _stack_offset(p, t, base)
	if r < HOME_R:
		var c: Vector2i = home_cols[p][r - 51]
		return _stack_offset(p, t, Vector2(c.x * CELL + CELL / 2, c.y * CELL + CELL / 2))
	return Vector2(7.5 * CELL, 7.5 * CELL)


func _stack_offset(p: int, t: int, base: Vector2) -> Vector2:
	var same := 0
	for i in 4:
		if i == t:
			continue
		if positions[p][i] == positions[p][t]:
			same += 1
	if same == 0:
		return base
	var ang := -PI / 2.0 + t * (PI / 2.0)
	return base + Vector2(cos(ang), sin(ang)) * CELL * 0.18


func _refresh_tokens(instant: bool = false) -> void:
	for p in 4:
		for t in 4:
			var tok: Sprite2D = tokens[p][t]
			tok.visible = p in active_players
			if not tok.visible:
				continue
			var target := _token_pos(p, t)
			if instant:
				tok.position = target
			else:
				var tw := tok.create_tween()
				tw.tween_property(tok, "position", target, 0.15)
	marker.queue_redraw()
	_update_rows()


func _update_rows() -> void:
	for i in row_labels.size():
		var p: int = row_labels[i]["player"]
		var done := 0
		for t in 4:
			if positions[p][t] == HOME_R:
				done += 1
		row_labels[i]["pos"].text = "%d/4" % done


# ---------------------------------------------------------------- rules
func _legal_moves(p: int, d: int) -> Array:
	var out: Array = []
	for t in 4:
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
	for t in 4:
		if positions[p][t] == 0:
			return true
	return false


func _apply_move(p: int, t: int, d: int) -> void:
	var r: int = positions[p][t]
	if r < 0:
		positions[p][t] = 0
		_refresh_tokens()
		await get_tree().create_timer(0.12).timeout
		return
	var target := r + d
	var from := r
	while from < target:
		from += 1
		var tok: Sprite2D = tokens[p][t]
		var prev := _token_pos(p, t)
		positions[p][t] = from
		var next := _token_pos(p, t)
		var tw := tok.create_tween()
		tw.set_parallel(true)
		tw.tween_method(func(k: float):
			tok.position = prev.lerp(next, k) + Vector2(0, -sin(k * PI) * 16.0)
			tok.scale = Vector2(TOKEN_SCALE, TOKEN_SCALE) * (1.0 + 0.1 * sin(k * PI))
		, 0.0, 1.0, 0.085)
		await tw.finished
		tok.scale = Vector2(TOKEN_SCALE, TOKEN_SCALE)
		_play("hop")
	positions[p][t] = target
	_refresh_tokens()


func _capture_at(p: int) -> bool:
	var r: int = -1
	var abs_idx := -1
	var captured := false
	for t in 4:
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
		for t in 4:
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


# ---------------------------------------------------------------- turn flow
func _on_roll_pressed() -> void:
	if busy or finished or awaiting_pick:
		return
	_do_roll()


func _do_roll() -> void:
	busy = true
	roll_button.disabled = true
	dice_value = randi_range(1, 6)
	await _animate_dice(dice_value)
	_play("dice")
	status_label.text = "%s رمى %d" % [pnames[current], dice_value]
	if bool(options.get("verbose", false)):
		print("ROLL p%d d%d pos=%s" % [current, dice_value, str(positions[current])])

	legal = _legal_moves(current, dice_value)
	if legal.is_empty():
		status_label.text = "%s مفيش حركة بـ %d" % [pnames[current], dice_value]
		await get_tree().create_timer(0.7).timeout
		await _end_turn(dice_value == 6)
		return

	if legal.size() == 1:
		await _play_move(legal[0][0], legal[0][1])
		return

	if ai_flags[current]:
		await _play_move(legal[_ai_choice(legal)][0], legal[_ai_choice(legal)][1])
		return

	awaiting_pick = true
	hint_label.text = "اختار القطعة اللي تتحرك"
	marker.queue_redraw()
	roll_button.disabled = true


func _play_move(p: int, t: int) -> void:
	awaiting_pick = false
	hint_label.text = ""
	marker.queue_redraw()
	var d := dice_value
	var was_base: bool = positions[p][t] < 0
	await _apply_move(p, t, d)
	if not was_base:
		_capture_at(p)
	_refresh_tokens()

	if positions[p][t] == HOME_R:
		finished_count[p] += 1
		_play("ladder")
		status_label.text = "%s وصل قطعة للبيت (%d/4)" % [pnames[p], finished_count[p]]
		_refresh_tokens()
		if finished_count[p] == 4:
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
			await get_tree().create_timer(0.7).timeout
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
		await get_tree().create_timer(0.7).timeout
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
	var best := -1
	var best_d := 1e9
	for i in legal.size():
		var tp := _token_pos(legal[i][0], legal[i][1])
		var d := tp.distance_to(pos)
		if d < best_d:
			best_d = d
			best = i
	if best >= 0 and best_d < CELL * 0.7:
		var m: Array = legal[best]
		awaiting_pick = false
		marker.queue_redraw()
		hint_label.text = ""
		await _play_move(m[0], m[1])


# ---------------------------------------------------------------- ui
func _build_topbar() -> void:
	var back := UIKit.button("القائمة", 28, Vector2(190, 74))
	back.position = Vector2(1650, 34)
	back.pressed.connect(func(): request_menu.emit())
	add_child(back)

	var t := UIKit.label("لودو", 62, Color(1.0, 0.91, 0.66), true)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	t.add_theme_constant_override("shadow_offset_x", 2)
	t.add_theme_constant_override("shadow_offset_y", 3)
	t.add_theme_constant_override("shadow_outline_size", 3)
	t.position = Vector2(80, 6)
	t.size = Vector2(900, 70)
	add_child(t)

	status_label = UIKit.label("", 30, Color(0.9, 0.84, 0.7))
	status_label.position = Vector2(80, 92)
	status_label.size = Vector2(900, 46)
	add_child(status_label)


func _build_side_panel() -> void:
	var panel := UIKit.make_panel()
	panel.position = Vector2(1040, 140)
	panel.size = Vector2(820, 920)
	add_child(panel)

	turn_label = UIKit.label("", 56, UIKit.GOLD, true)
	turn_label.position = Vector2(40, 34)
	turn_label.size = Vector2(740, 76)
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(turn_label)

	var rows := VBoxContainer.new()
	rows.position = Vector2(50, 130)
	rows.size = Vector2(720, 300)
	rows.add_theme_constant_override("separation", 12)
	panel.add_child(rows)

	for p in active_players:
		var row := Panel.new()
		row.custom_minimum_size = Vector2(720, 72)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.06, 0.16, 0.55)
		sb.set_corner_radius_all(16)
		sb.set_border_width_all(2)
		sb.border_color = Color(0.72, 0.56, 0.26, 0.5)
		row.add_theme_stylebox_override("panel", sb)
		rows.add_child(row)

		var tok := TextureRect.new()
		tok.texture = UIKit.tex(PTOKENS[p])
		tok.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tok.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tok.position = Vector2(640, 6)
		tok.size = Vector2(60, 60)
		row.add_child(tok)

		var nm := UIKit.label(pnames[p], 32, Color(0.95, 0.9, 0.8))
		nm.position = Vector2(300, 14)
		nm.size = Vector2(320, 44)
		row.add_child(nm)

		var pos := UIKit.label("0/4", 30, UIKit.GOLD)
		pos.position = Vector2(90, 14)
		pos.size = Vector2(180, 44)
		pos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(pos)

		row_labels.append({"panel": row, "pos": pos, "player": p})

	var dice_glow := UIKit.glow(360, Color(1, 0.7, 0.32, 0.45))
	dice_glow.position = Vector2(230, 415)
	panel.add_child(dice_glow)

	dice_sprite = Sprite2D.new()
	dice_sprite.texture = UIKit.tex("dice_6.png")
	dice_sprite.position = Vector2(410, 615)
	dice_sprite.scale = Vector2(0.86, 0.86)
	panel.add_child(dice_sprite)

	hint_label = UIKit.label("", 30, Color(1, 0.9, 0.6))
	hint_label.position = Vector2(40, 690)
	hint_label.size = Vector2(740, 40)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(hint_label)

	roll_button = UIKit.button("ارمي الزهر", 52, Vector2(560, 140))
	roll_button.position = Vector2(130, 750)
	roll_button.pressed.connect(_on_roll_pressed)
	panel.add_child(roll_button)


func _build_audio() -> void:
	sfx = AudioStreamPlayer.new()
	add_child(sfx)


func _play(name: String) -> void:
	var path := "res://assets/audio/%s.wav" % name
	if ResourceLoader.exists(path):
		sfx.stream = load(path)
		sfx.play()


func _update_turn_ui() -> void:
	turn_label.text = "دور: %s" % pnames[current]
	turn_label.add_theme_color_override("font_color", PCOLORS[current].lightened(0.35))
	for i in row_labels.size():
		var p: int = row_labels[i]["player"]
		var sb: StyleBoxFlat = row_labels[i]["panel"].get_theme_stylebox("panel")
		sb.border_color = Color(1, 0.86, 0.45, 1.0) if p == current else Color(0.72, 0.56, 0.26, 0.45)
		sb.bg_color = Color(0.16, 0.11, 0.26, 0.75) if p == current else Color(0.09, 0.06, 0.16, 0.55)


func _animate_dice(value: int) -> void:
	var start := dice_sprite.position
	for i in 9:
		dice_sprite.texture = UIKit.tex("dice_%d.png" % randi_range(1, 6))
		dice_sprite.rotation = randf_range(-0.35, 0.35)
		dice_sprite.scale = Vector2.ONE * randf_range(0.78, 0.94)
		dice_sprite.position = start + Vector2(randf_range(-14, 14), randf_range(-16, 6))
		await get_tree().create_timer(0.055).timeout
	dice_sprite.texture = UIKit.tex("dice_%d.png" % value)
	var t := dice_sprite.create_tween()
	t.set_parallel(true)
	t.tween_property(dice_sprite, "rotation", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(dice_sprite, "position", start, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(dice_sprite, "scale", Vector2(0.86, 0.86), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t.finished


func _win(p: int) -> void:
	finished = true
	_play("win")
	status_label.text = "%s كسب اللعبة!" % pnames[p]
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)

	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.01, 0.05, 0.72)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(scrim)

	var panel := UIKit.make_panel()
	panel.position = Vector2(560, 330)
	panel.size = Vector2(800, 420)
	panel.pivot_offset = Vector2(400, 210)
	panel.scale = Vector2(0.7, 0.7)
	layer.add_child(panel)
	var pt := panel.create_tween()
	pt.tween_property(panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_top = 40
	box.offset_bottom = -40
	box.add_theme_constant_override("separation", 18)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)

	var t1 := UIKit.title("مبروك!", 100)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t1)
	var t2 := UIKit.label("%s كسب اللعبة" % pnames[p], 44, Color(0.95, 0.9, 0.78))
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t2)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var again := UIKit.button("العب تاني", 38, Vector2(300, 104))
	again.pressed.connect(func(): restart_requested.emit(options))
	row.add_child(again)
	var menu := UIKit.button("القائمة", 38, Vector2(300, 104))
	menu.pressed.connect(func(): request_menu.emit())
	row.add_child(menu)

	var parts := CPUParticles2D.new()
	parts.texture = UIKit.tex("star4.png")
	parts.amount = 90
	parts.lifetime = 2.6
	parts.position = Vector2(960, 360)
	parts.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	parts.emission_rect_extents = Vector2(900, 40)
	parts.direction = Vector2(0, 1)
	parts.spread = 35.0
	parts.gravity = Vector2(0, 220)
	parts.initial_velocity_min = 120.0
	parts.initial_velocity_max = 420.0
	parts.scale_amount_min = 0.4
	parts.scale_amount_max = 1.1
	parts.color = Color(1, 0.85, 0.45)
	layer.add_child(parts)


# ---------------------------------------------------------------- demo hooks
func demo_pose() -> void:
	positions[0] = [12, 30, 51, -1]
	positions[1] = [4, 20, -1, -1]
	positions[2] = [40, 44, 3, -1]
	positions[3] = [17, -1, -1, -1]
	current = 0
	_refresh_tokens(true)
	_update_turn_ui()
	dice_sprite.texture = UIKit.tex("dice_5.png")
	status_label.text = "أحمر رمى 5"


func demo_win() -> void:
	positions[0] = [HOME_R, HOME_R, HOME_R, HOME_R]
	positions[2] = [40, 44, 3, -1]
	_refresh_tokens(true)
	_update_turn_ui()
	_win(0)
