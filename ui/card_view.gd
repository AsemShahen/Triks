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
	var font := get_theme_default_font()
	var fs := int(size.y * 0.175)
	var pad := size.x * 0.085

	var rank_text: String = TrixCards.RANK_NAMES[TrixCards.rank(card)]
	draw_string(font, Vector2(pad, pad + fs * 0.86), rank_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
	_draw_suit(Vector2(pad + fs * 0.45, pad + fs * 1.45), fs * 0.42, TrixCards.suit(card), color)

	# Mirrored corner, drawn upside down in the bottom-right.
	draw_set_transform(Vector2(size.x, size.y), PI, Vector2.ONE)
	draw_string(font, Vector2(pad, pad + fs * 0.86), rank_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
	_draw_suit(Vector2(pad + fs * 0.45, pad + fs * 1.45), fs * 0.42, TrixCards.suit(card), color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Large centre pip.
	_draw_suit(Vector2(size.x * 0.5, size.y * 0.58), size.x * 0.26, TrixCards.suit(card), color)

	if selected:
		var glow := UiKit.style(Color(0, 0, 0, 0), 9, UiKit.GOLD, 3)
		draw_style_box(glow, rect)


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
