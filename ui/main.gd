extends Control
## Application shell: menu, table, dialogs and the turn loop.

const C := preload("res://core/trix_cards.gd")
const R := preload("res://core/trix_rules.gd")

enum Mode { VS_AI, HOTSEAT }

const SETTINGS_PATH := "user://settings.cfg"

var rules := TrixRules.new()
var session: TrixSession = null
var mode: int = Mode.VS_AI
var human_seats: Array[int] = [0]
var game_token := 0
var ui_busy := false
var doubling_seat := 0

## Delays used by the turn loop (shortened by the headless tests).
var ai_delay := 0.5
var pass_delay := 0.4
var choose_delay := 0.9

var menu_root: Control = null
var table_root: Control = null
var overlay_layer: Control = null
var quit_layer: Control = null

var seat_panels: Array[PanelContainer] = []
var seat_names: Array[Label] = []
var seat_scores: Array[Label] = []
var seat_stacks: Array[HBoxContainer] = []
var seat_penalties: Array[Label] = []

var trick_layer: Control = null
var hand_layer: Control = null
var contract_label: Label = null
var info_label: Label = null
var status_label: Label = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_settings()

	# Ask before the window (or the menu's exit button) closes the game.
	get_tree().auto_accept_quit = false

	var window := get_window()
	if window != null:
		# Below this the table layout starts to overlap.
		window.min_size = Vector2i(1080, 680)
		window.close_requested.connect(_confirm_quit)

	overlay_layer = Control.new()
	overlay_layer.name = "Overlay"
	overlay_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.visible = false
	add_child(overlay_layer)

	_show_menu()
	resized.connect(_on_resized)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if quit_layer != null:
			_close_quit_dialog()
		elif overlay_layer != null and overlay_layer.visible:
			_close_overlay()
		elif table_root != null:
			_confirm_menu()


func _on_resized() -> void:
	if table_root != null:
		_layout_table()
		_refresh_table()


# ---------------------------------------------------------------------------
# Menu
# ---------------------------------------------------------------------------

func _show_menu() -> void:
	game_token += 1
	session = null
	ui_busy = false
	_apply_language()
	_close_overlay()
	if table_root != null:
		table_root.queue_free()
		table_root = null
	if menu_root != null:
		menu_root.queue_free()
		menu_root = null
	_build_menu()


func _build_menu() -> void:
	menu_root = Control.new()
	menu_root.name = "Menu"
	menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu_root)

	var bg := TableBackground.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_root.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(430, 0)
	center.add_child(box)

	box.add_child(UiKit.title(I18n.t("app_name"), 96))
	box.add_child(UiKit.label(I18n.t("subtitle"), 18, UiKit.MUTED))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	box.add_child(spacer)

	var b1 := UiKit.button(I18n.t("new_vs_ai"), true)
	b1.pressed.connect(_start_game.bind(Mode.VS_AI))
	box.add_child(b1)

	var b2 := UiKit.button(I18n.t("new_local"))
	b2.pressed.connect(_start_game.bind(Mode.HOTSEAT))
	box.add_child(b2)

	var b3 := UiKit.button(I18n.t("settings"))
	b3.pressed.connect(_show_settings)
	box.add_child(b3)

	var lang := UiKit.button(I18n.t("language_switch"))
	lang.pressed.connect(_toggle_language)
	box.add_child(lang)

	var b4 := UiKit.button(I18n.t("quit"))
	b4.pressed.connect(_confirm_quit)
	box.add_child(b4)

	var foot := UiKit.label(I18n.t("footer"), 13, Color(UiKit.MUTED, 0.7))
	foot.custom_minimum_size = Vector2(0, 26)
	box.add_child(foot)


# ---------------------------------------------------------------------------
# Game start
# ---------------------------------------------------------------------------

func _start_game(p_mode: int) -> void:
	game_token += 1
	mode = p_mode
	if p_mode == Mode.VS_AI:
		human_seats = [0]
	else:
		human_seats = [0, 1, 2, 3]
	ui_busy = false
	_close_overlay()

	if menu_root != null:
		menu_root.queue_free()
		menu_root = null
	if table_root != null:
		table_root.queue_free()
		table_root = null

	session = TrixSession.new(rules.copy(), 0)
	session.start()
	_build_table()
	_layout_table()
	_refresh_table()
	_begin_choose()


func _begin_choose() -> void:
	var token := game_token
	if session == null or session.phase != TrixSession.Phase.CHOOSING:
		return
	if _is_human(session.kingdom_owner):
		_show_contract_chooser()
		return

	status_label.text = I18n.f("choosing_contract", [_seat_name(session.kingdom_owner)])
	await get_tree().create_timer(choose_delay).timeout
	if token != game_token or session == null:
		return
	var contract: int = TrixBot.choose_contract(
		session.pending_hands[session.kingdom_owner],
		session.available_contracts(),
		rules
	)
	_on_contract_chosen(contract)


func _on_contract_chosen(contract: int) -> void:
	_close_overlay()
	if session == null:
		return
	if not session.choose_contract(contract):
		return
	_refresh_table()
	_banner(I18n.contract_name(contract))
	_handle_doubling()


# ---------------------------------------------------------------------------
# Table construction
# ---------------------------------------------------------------------------

func _build_table() -> void:
	table_root = Control.new()
	table_root.name = "Table"
	table_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(table_root)

	var bg := TableBackground.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table_root.add_child(bg)

	trick_layer = Control.new()
	trick_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	trick_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table_root.add_child(trick_layer)

	hand_layer = Control.new()
	hand_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	table_root.add_child(hand_layer)

	# Top bar: the contract title sits at the far end, the menu button at the
	# start of the reading direction.
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_right = -24
	top.offset_top = 12
	top.offset_bottom = 62
	top.add_theme_constant_override("separation", 18)
	table_root.add_child(top)

	var menu_button := UiKit.button(I18n.t("menu"), false, 16)
	menu_button.custom_minimum_size = Vector2(110, 40)
	menu_button.pressed.connect(_confirm_menu)
	top.add_child(menu_button)

	info_label = UiKit.label("", 15, UiKit.MUTED)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info_label)

	contract_label = UiKit.label("—", 24, UiKit.GOLD)
	contract_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	contract_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(contract_label)

	# Seats.
	seat_panels.clear()
	seat_names.clear()
	seat_scores.clear()
	seat_stacks.clear()
	seat_penalties.clear()
	for p in range(4):
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", UiKit.panel_style())
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		table_root.add_child(panel)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 1)
		panel.add_child(vb)

		var row := HBoxContainer.new()
		var name_label := UiKit.label("", 16)
		name_label.horizontal_alignment = _text_start()
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var score_label := UiKit.label("0", 26, UiKit.GOLD)
		score_label.horizontal_alignment = _text_end()
		score_label.custom_minimum_size = Vector2(72, 0)
		row.add_child(name_label)
		row.add_child(score_label)
		vb.add_child(row)

		var stack := HBoxContainer.new()
		stack.alignment = BoxContainer.ALIGNMENT_CENTER
		stack.add_theme_constant_override("separation", -12)
		stack.custom_minimum_size = Vector2(0, 34)
		vb.add_child(stack)

		var penalty := UiKit.label("", 13, UiKit.MUTED)
		penalty.custom_minimum_size = Vector2(0, 18)
		vb.add_child(penalty)

		seat_panels.append(panel)
		seat_names.append(name_label)
		seat_scores.append(score_label)
		seat_stacks.append(stack)
		seat_penalties.append(penalty)

	status_label = UiKit.label("", 18, UiKit.CREAM)
	status_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	status_label.offset_top = -186
	status_label.offset_bottom = -152
	status_label.offset_left = 24
	status_label.offset_right = -24
	table_root.add_child(status_label)


func _layout_table() -> void:
	if seat_panels.size() < 4:
		return
	var w := size.x
	var h := size.y
	# Bottom seat sits above the left end of the hand; the top seat to the
	# right of the contract title. That keeps the middle of the table clear.
	seat_panels[0].position = Vector2(20.0, h - 285.0)
	seat_panels[1].position = Vector2(w - 264.0, h * 0.5 - 90.0)
	seat_panels[2].position = Vector2(w - 264.0, 74.0)
	seat_panels[3].position = Vector2(20.0, h * 0.5 - 90.0)
	for p in range(4):
		seat_panels[p].size = Vector2(240, 120)


# ---------------------------------------------------------------------------
# Rendering
# ---------------------------------------------------------------------------

func _refresh_table() -> void:
	if session == null:
		return
	var deal := session.current_deal

	contract_label.text = I18n.contract_name(deal.contract) if deal != null else "—"
	info_label.text = I18n.f("round_info", [
		session.deal_number(), session.total_deals, session.kingdom_number(), rules.kingdoms
	])

	for p in range(4):
		seat_names[p].text = _seat_name(p)
		seat_scores[p].text = _fmt_score(_display_score(p))
		seat_penalties[p].text = _penalty_summary(deal, p) if deal != null else ""
		_rebuild_stack(p, deal)
		_style_seat(p, deal != null and deal.turn == p)

	if deal != null:
		if deal.is_trix():
			_rebuild_trix_layout(deal)
		else:
			_rebuild_trick(deal)
		if _is_human(deal.turn) and not deal.is_finished():
			_update_hand(deal.turn)
		else:
			_clear_hand()
	else:
		_clear_trick()
		_clear_hand()


func _style_seat(p: int, active: bool) -> void:
	var sb := UiKit.panel_style()
	if active:
		sb.border_color = UiKit.GOLD
		sb.set_border_width_all(2)
	seat_panels[p].add_theme_stylebox_override("panel", sb)


func _rebuild_stack(p: int, deal: TrixDeal) -> void:
	var box := seat_stacks[p]
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	if deal == null:
		return
	if deal.turn == p and _is_human(p):
		return
	var count: int = deal.hands[p].size()
	if count <= 0:
		return
	var shown: int = mini(count, 5)
	for i in range(shown):
		var view := CardView.new()
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(view)
		view.make_small(24)
		view.setup(0, false)


func _rebuild_trick(deal: TrixDeal) -> void:
	_clear_trick()
	var entries: Array = deal.trick
	var faded := false
	if entries.is_empty() and not deal.last_trick.is_empty():
		entries = deal.last_trick
		faded = true
	if entries.is_empty():
		return

	var card_w := 110.0
	var card_h := card_w * 1.42
	var dx := card_w + 46.0
	var dy := card_h * 0.55
	var offsets := [Vector2(0, dy), Vector2(dx, 0), Vector2(0, -dy), Vector2(-dx, 0)]
	var center := Vector2(size.x * 0.5, (70.0 + size.y - 196.0) * 0.5)
	for entry in entries:
		var p: int = entry[0]
		var card: int = entry[1]
		var view := CardView.new()
		view.setup(card, true)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trick_layer.add_child(view)
		view.make_small(card_w)
		view.set_home(center + offsets[p] - Vector2(card_w * 0.5, card_h * 0.5))
		if faded:
			view.modulate.a = 0.5
			view.dimmed = true


func _clear_trick() -> void:
	if trick_layer == null:
		return
	for child in trick_layer.get_children():
		trick_layer.remove_child(child)
		child.queue_free()


## The Trix contract plays to a layout of four suit columns, not to tricks.
## Each suit is a vertical pile, the way Trix is usually shown: the columns
## stand side by side and the cards of a suit overlap downwards.
func _rebuild_trix_layout(deal: TrixDeal) -> void:
	_clear_trick()
	var suits: Array[int] = []
	for s in range(4):
		if deal.lo[s] != -1:
			suits.append(s)
	if suits.is_empty():
		return

	# Use the whole clear middle of the table: the layout is kept between the
	# two side seat panels, so it may start right below the top bar.
	var top_limit := 70.0
	var bottom_limit := maxf(size.y - 196.0, top_limit + 180.0)
	var avail_h := bottom_limit - top_limit

	# Keep clear of the two side seat panels.
	var left_limit := 280.0
	var right_limit := maxf(size.x - 280.0, left_limit + 120.0)
	var max_w := right_limit - left_limit

	var cols := maxi(suits.size(), 1)
	var gap := 18.0
	var card_w := clampf((max_w - gap * float(cols - 1)) / float(cols), 54.0, 96.0)
	var card_h := card_w * 1.42

	var total_w := card_w * float(cols) + gap * float(cols - 1)
	var x0 := (left_limit + right_limit) * 0.5 - total_w * 0.5

	for i in range(suits.size()):
		var s: int = suits[i]
		var first: int = deal.lo[s]
		var last: int = deal.hi[s]
		var count := last - first + 1
		# Overlap the cards of a suit; show more of each card when there is
		# room, but always keep the whole column between the limits.
		var step := 0.0
		if count > 1:
			step = minf(card_h * 0.36, maxf((avail_h - card_h) / float(count - 1), 10.0))
		var col_h := card_h + step * float(count - 1)
		var y := top_limit + maxf((avail_h - col_h) * 0.5, 0.0)
		var x := x0 + float(i) * (card_w + gap)
		# High cards on top: A, then K, Q, J and down to 2 at the bottom.
		for r in range(last, first - 1, -1):
			var view := CardView.new()
			view.setup(C.make(s, r), true)
			view.mouse_filter = Control.MOUSE_FILTER_IGNORE
			trick_layer.add_child(view)
			view.make_small(card_w)
			view.set_home(Vector2(x, y))
			y += step


func _clear_hand() -> void:
	if hand_layer == null:
		return
	for child in hand_layer.get_children():
		hand_layer.remove_child(child)
		child.queue_free()


func _update_hand(p: int) -> void:
	_clear_hand()
	if session == null or hand_layer == null:
		return
	var deal := session.current_deal
	if deal == null:
		return
	var cards: Array = deal.hands[p].duplicate()
	cards.sort_custom(_card_sort)
	_add_hand_cards(hand_layer, cards, deal.legal_moves(p), true)


## Lays out a hand at the bottom of `parent`. When `interactive` is false the
## cards are only shown (used above the contract and doubling dialogs).
func _add_hand_cards(parent: Control, cards: Array, legal: Array, interactive: bool) -> void:
	var n := cards.size()
	if n == 0:
		return

	var w := size.x
	var avail := minf(w - 140.0, 1020.0)
	var spacing := 62.0
	if n > 1:
		spacing = minf(62.0, (avail - CardView.CARD_W) / float(n - 1))
	var total := CardView.CARD_W + spacing * float(n - 1)
	var start_x := (w - total) * 0.5
	var y := size.y - CardView.CARD_H - 10.0

	for i in range(n):
		var card: int = cards[i]
		var view := CardView.new()
		view.setup(card, true)
		view.playable = interactive and legal.has(card)
		view.dimmed = interactive and not view.playable
		if interactive:
			view.clicked.connect(_on_card_clicked)
		else:
			view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(view)
		view.set_home(Vector2(start_x + spacing * float(i), y))
		view.z_index = i


func _card_sort(a: int, b: int) -> bool:
	if C.suit(a) != C.suit(b):
		return C.suit(a) < C.suit(b)
	return C.rank(a) > C.rank(b)


func _display_score(p: int) -> int:
	var total: int = session.scores[p]
	if session.current_deal != null and not session.deal_resolved:
		total += session.current_deal.scores[p]
	return total


func _fmt_score(value: int) -> String:
	if value > 0:
		return "+%d" % value
	return str(value)


func _penalty_summary(deal: TrixDeal, p: int) -> String:
	var text := ""
	match deal.contract:
		R.Contract.KING_OF_HEARTS:
			text = I18n.t("took_king") if deal.collected[p].has(C.king_of_hearts()) else ""
		R.Contract.QUEENS:
			var queens: int = deal.collected[p].size()
			text = I18n.f("queens_n", [queens]) if queens > 0 else ""
		R.Contract.DIAMONDS:
			var diamonds: int = deal.collected[p].size()
			text = I18n.f("diamonds_n", [diamonds]) if diamonds > 0 else ""
		R.Contract.ELTOOSH:
			text = I18n.f("tricks_n", [deal.tricks_won[p]])
		R.Contract.TRIX:
			text = I18n.f("cards_n", [deal.hands[p].size()])

	for card in deal.doubled_by:
		if deal.doubled_by[card] == p and deal.hands[p].has(card):
			text = I18n.f("doubled_prefix", [text]) if text != "" else I18n.t("doubled")
			break
	return text


# ---------------------------------------------------------------------------
# Turn loop
# ---------------------------------------------------------------------------

func _on_card_clicked(card: int) -> void:
	if ui_busy or session == null:
		return
	var deal := session.current_deal
	if deal == null or deal.is_finished():
		return
	var p := deal.turn
	if not _is_human(p):
		return
	if not deal.legal_moves(p).has(card):
		return
	deal.play(p, card)
	_refresh_table()
	_run_turns()


func _run_turns() -> void:
	if ui_busy or session == null:
		return
	ui_busy = true
	var token := game_token

	while true:
		if token != game_token or session == null:
			ui_busy = false
			return
		if session.phase != TrixSession.Phase.PLAYING:
			break
		var deal := session.current_deal
		if deal == null or deal.is_finished():
			break
		var p := deal.turn

		if deal.can_pass(p):
			status_label.text = I18n.f("no_card", [_seat_name(p)])
			await get_tree().create_timer(pass_delay).timeout
			if token != game_token:
				ui_busy = false
				return
			deal.pass_turn(p)
			_refresh_table()
			continue

		if _is_human(p):
			if mode == Mode.VS_AI:
				status_label.text = I18n.t("your_turn")
			else:
				status_label.text = I18n.f("player_turn", [_seat_name(p)])
			ui_busy = false
			_refresh_table()
			return

		status_label.text = I18n.f("thinking", [_seat_name(p)])
		await get_tree().create_timer(ai_delay).timeout
		if token != game_token:
			ui_busy = false
			return
		var card: int = TrixBot.choose_card(deal, p)
		if card >= 0:
			deal.play(p, card)
		else:
			deal.pass_turn(p)
		_refresh_table()

	ui_busy = false
	if token == game_token and session != null and session.current_deal != null and session.current_deal.is_finished():
		_show_deal_summary()


# ---------------------------------------------------------------------------
# Dialogs
# ---------------------------------------------------------------------------

func _show_contract_chooser() -> void:
	var layer := UiKit.overlay(size)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := UiKit.card_panel(470)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	panel.add_child(vb)

	vb.add_child(UiKit.label(I18n.t("choose_contract"), 30, UiKit.GOLD))
	vb.add_child(UiKit.label(I18n.f("kingdom_n", [_seat_name(session.kingdom_owner), session.kingdom_number()]), 15, UiKit.MUTED))

	for contract in session.available_contracts():
		var b := UiKit.button(
			"%s — %s" % [I18n.contract_name(contract), I18n.contract_description(contract)],
			false,
			17
		)
		b.pressed.connect(_on_contract_chosen.bind(contract))
		vb.add_child(b)

	_open_overlay(layer)

	# Show the chooser's hand above the dialog so the choice can be informed.
	var cards: Array = session.pending_hands[session.kingdom_owner].duplicate()
	cards.sort_custom(_card_sort)
	_add_hand_cards(layer, cards, [], false)


func _handle_doubling() -> void:
	var deal := session.current_deal
	if deal == null:
		return
	if rules.allow_doubling:
		for p in range(4):
			if not _is_human(p):
				for card in TrixBot.choose_doubles(deal, p):
					deal.double_card(p, card)

	doubling_seat = 0
	_next_doubling_dialog()


## Walks the human seats one at a time, so a hot-seat player is never shown
## another player's doublable cards.
func _next_doubling_dialog() -> void:
	var deal := session.current_deal
	if deal == null:
		return
	while doubling_seat < human_seats.size():
		var seat: int = human_seats[doubling_seat]
		var options := deal.doublable_cards(seat)
		if not options.is_empty():
			_show_doubling_dialog(seat, options)
			return
		doubling_seat += 1
	_start_play()


func _show_doubling_dialog(seat: int, options: Array[int]) -> void:
	var layer := UiKit.overlay(size)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := UiKit.card_panel(470)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	panel.add_child(vb)

	vb.add_child(UiKit.label(I18n.f("doubling_title", [_seat_name(seat)]), 30, UiKit.GOLD))
	vb.add_child(UiKit.label(I18n.t("doubling_help"), 15, UiKit.MUTED))

	for card in options:
		var b := UiKit.button(I18n.f("double_card", [I18n.card_name(card)]), false, 17)
		b.pressed.connect(_on_double_pressed.bind(seat, card))
		vb.add_child(b)

	var skip := UiKit.button(I18n.t("no_doubling"), true)
	skip.pressed.connect(_skip_doubling)
	vb.add_child(skip)

	_open_overlay(layer)

	# Show the player's hand above the dialog so the decision is informed.
	var deal := session.current_deal
	if deal != null:
		var cards: Array = deal.hands[seat].duplicate()
		cards.sort_custom(_card_sort)
		_add_hand_cards(layer, cards, [], false)


func _on_double_pressed(seat: int, card: int) -> void:
	var deal := session.current_deal
	if deal == null:
		return
	deal.double_card(seat, card)
	_refresh_table()
	doubling_seat += 1
	_next_doubling_dialog()


func _skip_doubling() -> void:
	doubling_seat += 1
	_next_doubling_dialog()


func _start_play() -> void:
	_close_overlay()
	_run_turns()


func _show_deal_summary() -> void:
	if session == null or session.current_deal == null:
		return
	var deal := session.current_deal

	var layer := UiKit.overlay(size)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := UiKit.card_panel(520)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	panel.add_child(vb)

	vb.add_child(UiKit.label(I18n.f("round_finished", [I18n.contract_name(deal.contract)]), 28, UiKit.GOLD))

	var header := HBoxContainer.new()
	var h1 := UiKit.label(I18n.t("header_player"), 14, UiKit.MUTED)
	h1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h1.horizontal_alignment = _text_start()
	var h2 := UiKit.label(I18n.t("header_round"), 14, UiKit.MUTED)
	h2.custom_minimum_size = Vector2(90, 0)
	var h3 := UiKit.label(I18n.t("header_total"), 14, UiKit.MUTED)
	h3.custom_minimum_size = Vector2(90, 0)
	header.add_child(h1)
	header.add_child(h2)
	header.add_child(h3)
	vb.add_child(header)

	for p in range(4):
		var delta: int = deal.scores[p]
		var total: int = session.scores[p] + delta
		var row := HBoxContainer.new()
		var name_label := UiKit.label(_seat_name(p), 18)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.horizontal_alignment = _text_start()
		var delta_color := UiKit.MUTED
		if delta > 0:
			delta_color = UiKit.GOLD
		elif delta < 0:
			delta_color = UiKit.DANGER
		var delta_label := UiKit.label(_fmt_score(delta), 19, delta_color)
		delta_label.custom_minimum_size = Vector2(90, 0)
		var total_label := UiKit.label(_fmt_score(total), 19)
		total_label.custom_minimum_size = Vector2(90, 0)
		row.add_child(name_label)
		row.add_child(delta_label)
		row.add_child(total_label)
		vb.add_child(row)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	vb.add_child(gap)

	var btn := UiKit.button(I18n.t("continue"), true)
	btn.pressed.connect(_continue_after_deal)
	vb.add_child(btn)

	_open_overlay(layer)


func _continue_after_deal() -> void:
	_close_overlay()
	if session == null:
		return
	var over := session.finish_deal()
	if over:
		_show_results()
	else:
		_refresh_table()
		_begin_choose()


func _show_results() -> void:
	var layer := UiKit.overlay(size)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := UiKit.card_panel(520)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	vb.add_child(UiKit.title(I18n.t("final_results"), 40))

	var ranking := session.ranking()
	for i in range(4):
		var p: int = ranking[i]
		var row := HBoxContainer.new()
		var rank_label := UiKit.label(str(i + 1) + ".", 18, UiKit.MUTED)
		rank_label.custom_minimum_size = Vector2(34, 0)
		var name_label := UiKit.label(_seat_name(p), 20)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.horizontal_alignment = _text_start()
		var color := UiKit.GOLD if i == 0 else UiKit.CREAM
		var score_label := UiKit.label(_fmt_score(session.scores[p]), 22, color)
		score_label.custom_minimum_size = Vector2(100, 0)
		row.add_child(rank_label)
		row.add_child(name_label)
		row.add_child(score_label)
		vb.add_child(row)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	vb.add_child(gap)

	var again := UiKit.button(I18n.t("new_game"), true)
	again.pressed.connect(_start_game.bind(mode))
	vb.add_child(again)

	var menu := UiKit.button(I18n.t("main_menu"))
	menu.pressed.connect(_show_menu)
	vb.add_child(menu)

	_open_overlay(layer)


func _confirm_menu() -> void:
	var layer := UiKit.overlay(size)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := UiKit.card_panel(420)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	vb.add_child(UiKit.label(I18n.t("back_to_menu_q"), 24, UiKit.GOLD))
	vb.add_child(UiKit.label(I18n.t("lose_progress"), 15, UiKit.MUTED))

	var yes := UiKit.button(I18n.t("yes_back"), true)
	yes.pressed.connect(_show_menu)
	vb.add_child(yes)

	var no := UiKit.button(I18n.t("keep_playing"))
	no.pressed.connect(_close_overlay)
	vb.add_child(no)

	_open_overlay(layer)


## Asks for confirmation before the window closes. Kept in its own layer so
## declining does not disturb a dialog that is already open (chooser, results).
func _confirm_quit() -> void:
	if quit_layer != null:
		return

	var layer := UiKit.overlay(size)
	quit_layer = layer

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := UiKit.card_panel(430)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	vb.add_child(UiKit.label(I18n.t("close_game"), 28, UiKit.GOLD))
	vb.add_child(UiKit.label(I18n.t("quit_question"), 18))
	if table_root != null:
		vb.add_child(UiKit.label(I18n.t("lose_progress"), 15, UiKit.MUTED))

	var yes := UiKit.button(I18n.t("yes"), true)
	yes.pressed.connect(func() -> void: get_tree().quit())
	vb.add_child(yes)

	var no := UiKit.button(I18n.t("no"))
	no.pressed.connect(_close_quit_dialog)
	vb.add_child(no)

	add_child(layer)
	layer.move_to_front()


func _close_quit_dialog() -> void:
	if quit_layer == null:
		return
	quit_layer.queue_free()
	quit_layer = null


func _show_settings() -> void:
	var layer := UiKit.overlay(size)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := UiKit.card_panel(460)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	vb.add_child(UiKit.label(I18n.t("settings_title"), 30, UiKit.GOLD))

	var lang_row := HBoxContainer.new()
	var lang_label := UiKit.label(I18n.t("language"), 18)
	lang_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lang_label.horizontal_alignment = _text_start()
	var lang_option := OptionButton.new()
	lang_option.text_direction = Control.TEXT_DIRECTION_AUTO
	lang_option.add_item("English", 0)
	lang_option.add_item("العربية", 1)
	lang_option.select(0 if I18n.language == I18n.EN else 1)
	lang_row.add_child(lang_label)
	lang_row.add_child(lang_option)
	vb.add_child(lang_row)

	var row := HBoxContainer.new()
	var label := UiKit.label(I18n.t("kingdoms"), 18)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = _text_start()
	var option := OptionButton.new()
	for i in range(4):
		option.add_item(I18n.t("kingdoms_%d" % (i + 1)), i + 1)
	option.select(clampi(rules.kingdoms - 1, 0, 3))
	row.add_child(label)
	row.add_child(option)
	vb.add_child(row)

	var doubling := CheckBox.new()
	doubling.text = I18n.t("allow_doubling")
	doubling.text_direction = Control.TEXT_DIRECTION_AUTO
	doubling.button_pressed = rules.allow_doubling
	vb.add_child(doubling)

	var hearts := CheckBox.new()
	hearts.text = I18n.t("hearts_restriction")
	hearts.text_direction = Control.TEXT_DIRECTION_AUTO
	hearts.button_pressed = rules.hearts_lead_restricted
	vb.add_child(hearts)

	var save := UiKit.button(I18n.t("save"), true)
	save.pressed.connect(func() -> void:
		I18n.set_language(I18n.LANGUAGES[lang_option.get_selected()])
		rules.kingdoms = option.get_selected_id()
		rules.allow_doubling = doubling.button_pressed
		rules.hearts_lead_restricted = hearts.button_pressed
		_save_settings()
		_show_menu()
	)
	vb.add_child(save)

	var back := UiKit.button(I18n.t("back"))
	back.pressed.connect(_close_overlay)
	vb.add_child(back)

	_open_overlay(layer)


# ---------------------------------------------------------------------------
# Overlays and effects
# ---------------------------------------------------------------------------

func _open_overlay(layer: Control) -> void:
	_close_overlay()
	overlay_layer.add_child(layer)
	overlay_layer.visible = true
	overlay_layer.move_to_front()


func _close_overlay() -> void:
	if overlay_layer == null:
		return
	for child in overlay_layer.get_children():
		overlay_layer.remove_child(child)
		child.queue_free()
	overlay_layer.visible = false


func _banner(text: String) -> void:
	var banner := UiKit.title(text, 54)
	banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.modulate.a = 0.0
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(banner)
	banner.move_to_front()

	var tween := create_tween()
	tween.tween_property(banner, "modulate:a", 1.0, 0.18)
	tween.tween_interval(0.7)
	tween.tween_property(banner, "modulate:a", 0.0, 0.45)
	tween.tween_callback(banner.queue_free)


# ---------------------------------------------------------------------------
# Helpers and settings
# ---------------------------------------------------------------------------

func _is_human(p: int) -> bool:
	return human_seats.has(p)


func _seat_name(p: int) -> String:
	if mode == Mode.HOTSEAT:
		return I18n.f("seat_player", [p + 1])
	if p == 0:
		return I18n.t("seat_you")
	return I18n.f("seat_computer", [p])


## Alignment at the start of the reading direction (right in Arabic, left in
## English). Used for names and other leading text.
func _text_start() -> int:
	return HORIZONTAL_ALIGNMENT_RIGHT if I18n.is_rtl() else HORIZONTAL_ALIGNMENT_LEFT


## Alignment at the end of the reading direction, for scores and totals.
func _text_end() -> int:
	return HORIZONTAL_ALIGNMENT_LEFT if I18n.is_rtl() else HORIZONTAL_ALIGNMENT_RIGHT


func _apply_language() -> void:
	var window := get_window()
	if window != null:
		window.title = I18n.t("app_name")


func _toggle_language() -> void:
	I18n.set_language(I18n.AR if I18n.language == I18n.EN else I18n.EN)
	_save_settings()
	_show_menu()


func _load_settings() -> void:
	I18n.set_language(I18n.DEFAULT_LANGUAGE)
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		rules.kingdoms = clampi(int(config.get_value("game", "kingdoms", 4)), 1, 4)
		rules.allow_doubling = bool(config.get_value("game", "doubling", true))
		rules.hearts_lead_restricted = bool(config.get_value("game", "hearts_restricted", true))
		I18n.set_language(str(config.get_value("ui", "language", I18n.DEFAULT_LANGUAGE)))


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("game", "kingdoms", rules.kingdoms)
	config.set_value("game", "doubling", rules.allow_doubling)
	config.set_value("game", "hearts_restricted", rules.hearts_lead_restricted)
	config.set_value("ui", "language", I18n.language)
	config.save(SETTINGS_PATH)
