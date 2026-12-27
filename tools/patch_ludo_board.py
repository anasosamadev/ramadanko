import re

p = '/workspace/ramadanko/scripts/games/ludo/ludo_game.gd'
s = open(p).read()

s = s.replace('const TOKEN_SCALE := 0.24', 'const TOKEN_SCALE := 0.22')
s = s.replace('const PTOKENS := ["token_red.png", "token_green.png", "token_yellow.png", "token_blue.png"]',
              'const PTOKENS := ["pawn_red.png", "pawn_green.png", "pawn_yellow.png", "pawn_blue.png"]')

# pawns stand on the cell: lift them a little
s = s.replace('''			var tok := Sprite2D.new()
			tok.texture = UIKit.tex(PTOKENS[p])
			tok.scale = Vector2(TOKEN_SCALE, TOKEN_SCALE)
			tok.position = _base_slot(p, t)
			tok.visible = false''', '''			var tok := Sprite2D.new()
			tok.texture = UIKit.tex(PTOKENS[p])
			tok.scale = Vector2(TOKEN_SCALE, TOKEN_SCALE)
			tok.offset = Vector2(0, -46)
			tok.position = _base_slot(p, t)
			tok.visible = false''')

# reference-matched board drawing
start = s.index('func _draw_board() -> void:')
end = s.index('func _draw_marker() -> void:')
new_draw = '''func _draw_board() -> void:
	board.draw_rect(Rect2(0, 0, BOARD, BOARD), Color(0.10, 0.07, 0.05))
	# bases — solid colour with four white wells, like the reference board
	for p in 4:
		var o: Vector2i = BASES[p]
		var r := Rect2(o.x * CELL, o.y * CELL, CELL * 6, CELL * 6)
		var c: Color = PCOLORS[p]
		board.draw_rect(r, c)
		board.draw_rect(r.grow(-6), c.lightened(0.18), false, 4.0)
		board.draw_rect(r.grow(-22), Color(1, 1, 1, 0.92))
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


'''
s = s[:start] + new_draw + s[end:]

# token drawing order: pawns above the board
s = s.replace('			tok.z_index = 0', '			tok.z_index = 0')
open(p, 'w').write(s)
print('ludo board restyled')

# fix domino tile cyan edge
p2 = '/workspace/ramadanko/tools/gen_pawns.py'
s2 = open(p2).read()
s2 = s2.replace("body[yy, :, i] = 250 - (250 - 214) * f + (10 if i == 0 else 0)",
                "body[yy, :, i] = 250 - (250 - 214) * f")
open(p2, 'w').write(s2)
print('domino tile fixed')
