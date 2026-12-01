class_name CardView
extends Control
## A playing card drawn entirely in code (no textures needed).

signal clicked(card: int)

const CARD_W := 92.0
const CARD_H := 132.0

const FACE := Color("#fbf8f1")
const FACE_DIM := Color("#d9d4c6")
const INK := Color("#1c1c1c")
const RED := Color("#c0392b")
const BACK_A := Color("#1b3358")
const BACK_B := Color("#12233d")
const BACK_LINE := Color("#c9a227")

var card: int = -1
var face_up: bool = true
var playable: bool = false
var dimmed: bool = false
var selected: bool = false

var home_position := Vector2.ZERO
var _hovered := false


func _ready() -> void:
	# Do not clobber a size that was requested before the node entered the tree.
	if custom_minimum_size.x <= 0.0:
		custom_minimum_size = Vector2(CARD_W, CARD_H)
		size = Vector2(CARD_W, CARD_H)
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))


func setup(p_card: int, p_face_up: bool = true) -> void:
	card = p_card
	face_up = p_face_up
	queue_redraw()


func make_small(width: float) -> void:
	var height := width * 1.42
	custom_minimum_size = Vector2(width, height)
	size = Vector2(width, height)
	queue_redraw()


func set_home(pos: Vector2) -> void:
	home_position = pos
	position = pos


func _on_hover(hover: bool) -> void:
	_hovered = hover
	if not playable or not face_up:
		return
	z_index = 20 if hover else 0
	var target := home_position + Vector2(0, -16 if hover else 0)
	var tween := create_tween()
	tween.tween_property(self, "position", target, 0.08)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if playable and face_up:
			accept_event()
			clicked.emit(card)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if face_up:
		_draw_face(rect)
	else:
		_draw_back(rect)


func _draw_face(rect: Rect2) -> void:
	var bg := FACE_DIM if dimmed else FACE
	var border := Color("#b9b3a4")
	if playable:
		bg = Color("#fffdf7")
		border = Color("#dcb75f")

	var shadow := UiKit.style(Color(0, 0, 0, 0), 9)
	shadow.draw_center = false
	shadow.shadow_color = Color(0, 0, 0, 0.35)
	shadow.shadow_size = 6
	shadow.shadow_offset = Vector2(0, 3)
	draw_style_box(shadow, Rect2(rect.position + Vector2(0, 2), rect.size))

	var face := UiKit.style(bg, 9, border, 2 if playable else 1)
	draw_style_box(face, rect)

	var color := RED if TrixCards.is_red(card) else INK
	var rank_index := TrixCards.rank(card)

	# Centre artwork: traditional pip layouts for number cards, stylised
	# portraits for the court cards, and an ornate single pip for the ace.
	if rank_index >= TrixCards.JACK and rank_index <= TrixCards.KING:
		_draw_court(rank_index, color)
	else:
		_draw_pips(rank_index, color)

	# Corner indices, with a mirrored pair in the bottom-right corner.
	var font := get_theme_default_font()
	var fs := int(size.y * 0.14)
	var pad := size.x * 0.065
	var rank_text: String = TrixCards.RANK_NAMES[rank_index]
	_draw_corner(font, fs, pad, rank_text, color)
	draw_set_transform(Vector2(size.x, size.y), PI, Vector2.ONE)
	_draw_corner(font, fs, pad, rank_text, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if selected:
		var glow := UiKit.style(Color(0, 0, 0, 0), 9, UiKit.GOLD, 3)
		draw_style_box(glow, rect)


func _draw_corner(font: Font, fs: int, pad: float, rank_text: String, color: Color) -> void:
	draw_string(font, Vector2(pad, pad + fs * 0.86), rank_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
	_draw_suit(Vector2(pad + fs * 0.45, pad + fs * 1.45), fs * 0.42, TrixCards.suit(card), color)


## Positions are normalised inside the card. The bottom half is drawn upside
## down, as on a real deck, so the pips point towards the middle.
func _pip_positions(rank_index: int) -> Array:
	var left := 0.36
	var right := 0.64
	match rank_index:
		0:
			return [Vector2(0.5, 0.21), Vector2(0.5, 0.79)]
		1:
			return [Vector2(0.5, 0.18), Vector2(0.5, 0.5), Vector2(0.5, 0.82)]
		2:
			return [
				Vector2(left, 0.20), Vector2(right, 0.20),
				Vector2(left, 0.80), Vector2(right, 0.80),
			]
		3:
			return [
				Vector2(left, 0.20), Vector2(right, 0.20),
				Vector2(0.5, 0.5),
				Vector2(left, 0.80), Vector2(right, 0.80),
			]
		4:
			return [
				Vector2(left, 0.20), Vector2(right, 0.20),
				Vector2(left, 0.5), Vector2(right, 0.5),
				Vector2(left, 0.80), Vector2(right, 0.80),
			]
		5:
			return [
				Vector2(left, 0.20), Vector2(right, 0.20),
				Vector2(left, 0.5), Vector2(right, 0.5),
				Vector2(0.5, 0.35),
				Vector2(left, 0.80), Vector2(right, 0.80),
			]
		6:
			return [
				Vector2(left, 0.20), Vector2(right, 0.20),
				Vector2(left, 0.5), Vector2(right, 0.5),
				Vector2(0.5, 0.35), Vector2(0.5, 0.65),
				Vector2(left, 0.80), Vector2(right, 0.80),
			]
		7:
			return [
				Vector2(left, 0.18), Vector2(right, 0.18),
				Vector2(left, 0.39), Vector2(right, 0.39),
				Vector2(0.5, 0.5),
				Vector2(left, 0.61), Vector2(right, 0.61),
				Vector2(left, 0.82), Vector2(right, 0.82),
			]
		8:
			return [
				Vector2(left, 0.17), Vector2(right, 0.17),
				Vector2(left, 0.39), Vector2(right, 0.39),
				Vector2(0.5, 0.28), Vector2(0.5, 0.72),
				Vector2(left, 0.61), Vector2(right, 0.61),
				Vector2(left, 0.83), Vector2(right, 0.83),
			]
		_:
			return []


func _draw_pips(rank_index: int, color: Color) -> void:
	if rank_index == TrixCards.ACE:
		var centre := Vector2(size.x * 0.5, size.y * 0.55)
		draw_arc(centre, size.x * 0.34, 0.0, TAU, 40, Color(color, 0.22), maxf(1.0, size.x * 0.012), true)
		draw_arc(centre, size.x * 0.27, 0.0, TAU, 40, Color(color, 0.16), maxf(1.0, size.x * 0.008), true)
		_draw_suit(centre, size.x * 0.27, TrixCards.suit(card), color)
		return

	var positions := _pip_positions(rank_index)
	if positions.is_empty():
		return
	var count := positions.size()
	var s := size.x * 0.132
	if count >= 9:
		s = size.x * 0.088
	elif count >= 6:
		s = size.x * 0.102

	for pos in positions:
		var centre := Vector2(size.x * pos.x, size.y * pos.y)
		if pos.y > 0.53:
			draw_set_transform(centre, PI, Vector2.ONE)
			_draw_suit(Vector2.ZERO, s, TrixCards.suit(card), color)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			_draw_suit(centre, s, TrixCards.suit(card), color)


# ---------------------------------------------------------------------------
# Court cards
# ---------------------------------------------------------------------------

func _draw_court(rank_index: int, color: Color) -> void:
	var panel := Rect2(size.x * 0.265, size.y * 0.15, size.x * 0.47, size.y * 0.70)
	var frame := UiKit.style(Color("#fcf9f0"), 4, Color("#c9bda3"), 1)
	draw_style_box(frame, panel)
	var inner := panel.grow(-2.0)
	draw_rect(inner, Color(UiKit.GOLD, 0.55), false, 1.0)

	var ink := Color("#2a2118")
	var skin := Color("#f3d7b6")
	var hair := Color("#3a2a1c")
	var gold := UiKit.GOLD
	var accent := color
	var cloth := accent.darkened(0.35)
	if not TrixCards.is_red(card):
		cloth = Color("#413a33")

	var head := _p(inner, 0.5, 0.43)
	var r := minf(inner.size.x, inner.size.y) * 0.23

	# Soft shadow behind the head, then the long hair of the queen.
	draw_circle(head + Vector2(0, r * 0.25), r * 1.16, Color(0, 0, 0, 0.08))
	if rank_index == TrixCards.QUEEN:
		_court_poly(inner, [
			0.22, 0.30, 0.34, 0.20, 0.40, 0.55, 0.39, 1.0, 0.12, 1.0, 0.10, 0.55,
		], hair)
		_court_poly(inner, [
			0.78, 0.30, 0.66, 0.20, 0.60, 0.55, 0.61, 1.0, 0.88, 1.0, 0.90, 0.55,
		], hair)

	# Robe, then the pale collar with gold trim.
	_court_poly(inner, [
		0.0, 1.0, 1.0, 1.0, 0.86, 0.72, 0.70, 0.64, 0.30, 0.64, 0.14, 0.72,
	], cloth)
	_court_poly(inner, [
		0.30, 0.64, 0.70, 0.64, 0.56, 0.80, 0.44, 0.80,
	], Color("#fbf7ec"))
	draw_line(_p(inner, 0.30, 0.64), _p(inner, 0.44, 0.80), gold, maxf(1.0, r * 0.10), true)
	draw_line(_p(inner, 0.70, 0.64), _p(inner, 0.56, 0.80), gold, maxf(1.0, r * 0.10), true)

	# Neck.
	draw_rect(Rect2(head + Vector2(-r * 0.28, r * 0.55), Vector2(r * 0.56, r * 0.80)), skin)

	# Hair cap first, face on top: the crescent left behind reads as hair.
	draw_circle(head + Vector2(0, -r * 0.14), r * 1.04, hair)
	var face := head + Vector2(0, r * 0.10)
	draw_circle(face, r * 0.96, skin)
	draw_arc(face, r * 0.96, 0.0, TAU, 28, Color(ink, 0.55), maxf(0.8, r * 0.05), true)

	# Beard before the mouth so the chin stays visible.
	if rank_index == TrixCards.KING:
		var beard := PackedVector2Array([
			head + Vector2(-0.60 * r, 0.42 * r),
			head + Vector2(0.60 * r, 0.42 * r),
			head + Vector2(0.48 * r, 0.98 * r),
			head + Vector2(0.0, 1.16 * r),
			head + Vector2(-0.48 * r, 0.98 * r),
		])
		draw_colored_polygon(beard, hair)

	# Brows, eyes, nose and mouth.
	var eye_dx := r * 0.35
	var eye_y := face.y - r * 0.02
	var eye_r := maxf(0.9, r * 0.085)
	draw_line(
		Vector2(face.x - eye_dx - r * 0.15, eye_y - r * 0.32),
		Vector2(face.x - eye_dx + r * 0.15, eye_y - r * 0.36),
		ink, maxf(0.8, r * 0.07), true
	)
	draw_line(
		Vector2(face.x + eye_dx - r * 0.15, eye_y - r * 0.36),
		Vector2(face.x + eye_dx + r * 0.15, eye_y - r * 0.32),
		ink, maxf(0.8, r * 0.07), true
	)
	draw_circle(Vector2(face.x - eye_dx, eye_y), eye_r, ink)
	draw_circle(Vector2(face.x + eye_dx, eye_y), eye_r, ink)
	draw_line(
		Vector2(face.x, eye_y + r * 0.05),
		Vector2(face.x - r * 0.05, eye_y + r * 0.24),
		Color(ink, 0.6), maxf(0.7, r * 0.055), true
	)
	if rank_index == TrixCards.KING:
		draw_line(
			Vector2(face.x - r * 0.34, face.y + r * 0.30),
			Vector2(face.x - r * 0.06, face.y + r * 0.24),
			hair, maxf(1.0, r * 0.12), true
		)
		draw_line(
			Vector2(face.x + r * 0.34, face.y + r * 0.30),
			Vector2(face.x + r * 0.06, face.y + r * 0.24),
			hair, maxf(1.0, r * 0.12), true
		)
	else:
		draw_line(
			Vector2(face.x - r * 0.16, face.y + r * 0.38),
			Vector2(face.x + r * 0.16, face.y + r * 0.38),
			ink, maxf(0.8, r * 0.07), true
		)

	match rank_index:
		TrixCards.JACK:
			_draw_jack_head(head, r, gold, accent)
		TrixCards.QUEEN:
			_draw_queen_head(head, r, gold, accent)
		TrixCards.KING:
			_draw_king_head(head, r, gold, accent)

	# Suit badge on the chest.
	draw_circle(_p(inner, 0.5, 0.90), maxf(2.0, r * 0.36), Color("#fbf7ec"))
	_draw_suit(_p(inner, 0.5, 0.90), maxf(2.6, r * 0.46), TrixCards.suit(card), accent)


func _draw_jack_head(head: Vector2, r: float, gold: Color, accent: Color) -> void:
	# Slanted cap with a feather.
	var cap := PackedVector2Array([
		head + Vector2(-0.92 * r, -0.76 * r),
		head + Vector2(-0.70 * r, -1.30 * r),
		head + Vector2(0.28 * r, -1.44 * r),
		head + Vector2(0.92 * r, -1.04 * r),
		head + Vector2(0.86 * r, -0.72 * r),
	])
	draw_colored_polygon(cap, accent.darkened(0.22))
	draw_line(
		head + Vector2(-0.86 * r, -0.78 * r),
		head + Vector2(0.88 * r, -0.78 * r),
		gold, maxf(1.0, r * 0.12), true
	)
	draw_line(
		head + Vector2(0.52 * r, -1.22 * r),
		head + Vector2(1.02 * r, -1.86 * r),
		Color("#8a6a2f"), maxf(1.2, r * 0.18), true
	)
	draw_circle(head + Vector2(1.02 * r, -1.86 * r), maxf(0.8, r * 0.11), accent)


func _draw_queen_head(head: Vector2, r: float, gold: Color, accent: Color) -> void:
	# Tiara: a band with three points, each topped by a jewel.
	draw_rect(
		Rect2(head + Vector2(-0.66 * r, -1.06 * r), Vector2(1.32 * r, 0.24 * r)),
		gold
	)
	var spikes := [
		Vector2(-0.44, -0.36), Vector2(0.0, -0.58), Vector2(0.44, -0.36),
	]
	for s in spikes:
		var tip: Vector2 = head + Vector2(s.x * r, -0.94 * r + s.y * r)
		var left: Vector2 = head + Vector2((s.x - 0.20) * r, -0.96 * r)
		var right: Vector2 = head + Vector2((s.x + 0.20) * r, -0.96 * r)
		draw_colored_polygon(PackedVector2Array([left, tip, right]), gold)
		draw_circle(tip, maxf(0.8, r * 0.11), accent)
	# Earrings.
	draw_circle(head + Vector2(-r * 0.92, r * 0.44), maxf(0.8, r * 0.10), Color("#fbf7ec"))
	draw_circle(head + Vector2(r * 0.92, r * 0.44), maxf(0.8, r * 0.10), Color("#fbf7ec"))


func _draw_king_head(head: Vector2, r: float, gold: Color, accent: Color) -> void:
	# Broad crown with three points and jewels.
	var crown := PackedVector2Array([
		head + Vector2(-0.86 * r, -0.86 * r),
		head + Vector2(-0.86 * r, -1.54 * r),
		head + Vector2(-0.44 * r, -1.14 * r),
		head + Vector2(0.0, -1.70 * r),
		head + Vector2(0.44 * r, -1.14 * r),
		head + Vector2(0.86 * r, -1.54 * r),
		head + Vector2(0.86 * r, -0.86 * r),
	])
	draw_colored_polygon(crown, gold)
	draw_rect(
		Rect2(head + Vector2(-0.84 * r, -1.04 * r), Vector2(1.68 * r, 0.24 * r)),
		gold.darkened(0.18)
	)
	for dx in [-0.52, 0.0, 0.52]:
		draw_circle(head + Vector2(dx * r, -0.92 * r), maxf(0.8, r * 0.10), accent)



func _p(rect: Rect2, nx: float, ny: float) -> Vector2:
	return rect.position + Vector2(rect.size.x * nx, rect.size.y * ny)


func _court_poly(rect: Rect2, coords: Array, color: Color) -> void:
	var points := PackedVector2Array()
	var i := 0
	while i + 1 < coords.size():
		points.append(_p(rect, coords[i], coords[i + 1]))
		i += 2
	draw_colored_polygon(points, color)


func _draw_back(rect: Rect2) -> void:
	var shadow := UiKit.style(Color(0, 0, 0, 0), 9)
	shadow.draw_center = false
	shadow.shadow_color = Color(0, 0, 0, 0.3)
	shadow.shadow_size = 5
	shadow.shadow_offset = Vector2(0, 2)
	draw_style_box(shadow, Rect2(rect.position + Vector2(0, 2), rect.size))

	var back := UiKit.style(BACK_A, 9, BACK_LINE, 2)
	draw_style_box(back, rect)

	var inner := rect.grow(-7)
	draw_rect(inner, BACK_B, false, 1.0)
	# Diagonal cross-hatch.
	var step := 11.0
	var x := inner.position.x - inner.size.y
	while x < inner.position.x + inner.size.x:
		var from := Vector2(x, inner.position.y)
		var to := Vector2(x + inner.size.y, inner.position.y + inner.size.y)
		draw_line(from, to, Color(BACK_LINE, 0.10), 1.0)
		draw_line(Vector2(from.x, to.y), Vector2(to.x, from.y), Color(BACK_LINE, 0.10), 1.0)
		x += step

	# Centre diamond.
	var c := rect.get_center()
	var d := size.x * 0.20
	var pts := PackedVector2Array([
		c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0),
	])
	draw_colored_polygon(pts, Color(BACK_LINE, 0.85))
	var inner_d := d * 0.55
	var pts2 := PackedVector2Array([
		c + Vector2(0, -inner_d), c + Vector2(inner_d, 0), c + Vector2(0, inner_d), c + Vector2(-inner_d, 0),
	])
	draw_colored_polygon(pts2, BACK_B)


func _draw_suit(center: Vector2, s: float, suit: int, color: Color) -> void:
	match suit:
		TrixCards.SPADES:
			_draw_spade(center, s, color)
		TrixCards.HEARTS:
			_draw_heart(center, s, color)
		TrixCards.DIAMONDS:
			_draw_diamond(center, s, color)
		TrixCards.CLUBS:
			_draw_club(center, s, color)


func _draw_heart(c: Vector2, s: float, col: Color) -> void:
	var r := s * 0.40
	draw_circle(c + Vector2(-s * 0.42, -s * 0.18), r, col)
	draw_circle(c + Vector2(s * 0.42, -s * 0.18), r, col)
	var pts := PackedVector2Array([
		c + Vector2(-s * 0.80, 0.0), c + Vector2(s * 0.80, 0.0), c + Vector2(0, s * 0.95),
	])
	draw_colored_polygon(pts, col)


func _draw_spade(c: Vector2, s: float, col: Color) -> void:
	var r := s * 0.40
	draw_circle(c + Vector2(-s * 0.42, s * 0.18), r, col)
	draw_circle(c + Vector2(s * 0.42, s * 0.18), r, col)
	var pts := PackedVector2Array([
		c + Vector2(0, -s * 0.95), c + Vector2(-s * 0.80, 0.0), c + Vector2(s * 0.80, 0.0),
	])
	draw_colored_polygon(pts, col)
	var stem := PackedVector2Array([
		c + Vector2(-s * 0.16, s * 0.45), c + Vector2(s * 0.16, s * 0.45),
		c + Vector2(s * 0.30, s * 0.95), c + Vector2(-s * 0.30, s * 0.95),
	])
	draw_colored_polygon(stem, col)


func _draw_diamond(c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array([
		c + Vector2(0, -s * 0.92), c + Vector2(s * 0.62, 0),
		c + Vector2(0, s * 0.92), c + Vector2(-s * 0.62, 0),
	])
	draw_colored_polygon(pts, col)


func _draw_club(c: Vector2, s: float, col: Color) -> void:
	var r := s * 0.36
	draw_circle(c + Vector2(0, -s * 0.42), r, col)
	draw_circle(c + Vector2(-s * 0.44, s * 0.16), r, col)
	draw_circle(c + Vector2(s * 0.44, s * 0.16), r, col)
	var stem := PackedVector2Array([
		c + Vector2(-s * 0.15, s * 0.35), c + Vector2(s * 0.15, s * 0.35),
		c + Vector2(s * 0.30, s * 0.95), c + Vector2(-s * 0.30, s * 0.95),
	])
	draw_colored_polygon(stem, col)
