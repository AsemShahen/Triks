extends SceneTree
## Headless UI smoke test.
##
## 1. Plays a complete one-kingdom game (all five contracts) in hot-seat mode
##    through the same callbacks the mouse uses, then checks the results screen.
## 2. Plays a full deal in VS-AI mode through the real asynchronous turn loop.
##
## Run with:  godot --headless --path . --script res://tests/ui_smoke.gd

var failures := 0


func _initialize() -> void:
	print("== UI smoke test ==")
	var packed: PackedScene = load("res://ui/main.tscn")
	if packed == null:
		_fail("main.tscn did not load")
		quit(1)
		return

	var main: Control = packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	print("- main scene ready")

	if main.overlay_layer == null:
		_fail("main._ready did not initialise the overlay layer")
		quit(1)
		return

	# Closing the game must ask for confirmation first.
	if auto_accept_quit:
		_fail("auto_accept_quit should be disabled so closing asks first")
	main._confirm_quit()
	await process_frame
	if main.quit_layer == null or not main.quit_layer.visible:
		_fail("quit confirmation dialog was not shown")
	else:
		print("- quit confirmation dialog shown")
	main._close_quit_dialog()
	await process_frame
	if main.quit_layer != null:
		_fail("quit confirmation dialog did not close")

	main.rules.kingdoms = 1
	main.ai_delay = 0.0
	main.pass_delay = 0.0
	main.choose_delay = 0.0
	main._start_game(1)  # HOTSEAT
	print("- hot-seat game started")

	var session: TrixSession = main.session
	if session == null:
		_fail("session was not created")
		quit(1)
		return

	# The contract chooser must show the chooser's 13 cards.
	if _overlay_card_count(main.overlay_layer) != 13:
		_fail("contract chooser did not show the hand (%d cards)" % _overlay_card_count(main.overlay_layer))
	else:
		print("- contract chooser shows the hand")

	var saw_trix_hand := false
	var contracts_played := 0

	for deal_index in range(5):
		if session.phase != TrixSession.Phase.CHOOSING:
			_fail("session was not choosing before deal %d" % (deal_index + 1))
			break
		var available := session.available_contracts()
		if available.is_empty():
			_fail("no contracts available")
			break

		main._on_contract_chosen(available[0])
		var deal: TrixDeal = session.current_deal
		if deal == null:
			_fail("deal %d was not created" % (deal_index + 1))
			break
		contracts_played += 1

		# Decline every doubling offer so the deal can start.
		var skip_guard := 0
		while main.overlay_layer.visible and skip_guard < 8:
			skip_guard += 1
			if _overlay_card_count(main.overlay_layer) != 13:
				_fail("doubling dialog did not show the hand")
				break
			main._skip_doubling()

		var budget := 2500
		while not deal.is_finished() and budget > 0:
			budget -= 1
			await process_frame
			if main.session == null or session.current_deal != deal:
				break
			if deal.is_finished() or main.ui_busy:
				continue
			if deal.contract == TrixRules.Contract.TRIX and main.hand_layer != null:
				if main.hand_layer.get_child_count() > 0:
					saw_trix_hand = true
			var legal := deal.legal_moves(deal.turn)
			if not legal.is_empty():
				main._on_card_clicked(legal[0])

		if not deal.is_finished():
			_fail("deal %d did not finish (budget %d)" % [deal_index + 1, budget])
			break

		main._continue_after_deal()

	if contracts_played != 5:
		_fail("expected five deals, played %d" % contracts_played)
	elif not session.is_game_over():
		_fail("game did not end after one kingdom")
	elif main.overlay_layer == null or not main.overlay_layer.visible:
		_fail("results screen was not shown")
	else:
		print("- five deals played, results screen shown")

	if not saw_trix_hand:
		_fail("trix hand was never rendered")
	else:
		print("- trix deal rendered")

	# VS-AI: run a full deal through the real asynchronous turn loop.
	# Disable doubling so the human seat is never blocked by a doubling dialog,
	# and let the kingdom owner (human or bot) choose before driving the deal.
	main.rules.allow_doubling = false
	main._start_game(0)
	await process_frame

	var choose_guard := 0
	while main.session != null and main.session.phase == TrixSession.Phase.CHOOSING and choose_guard < 120:
		choose_guard += 1
		if choose_guard == 1 and main.overlay_layer.visible:
			main._on_contract_chosen(TrixRules.Contract.ELTOOSH)
		await process_frame

	var vs_session: TrixSession = main.session
	if vs_session == null or vs_session.current_deal == null:
		_fail("vs-ai deal was not created")
	else:
		var vs_deal: TrixDeal = vs_session.current_deal
		var budget2 := 20000
		while not vs_deal.is_finished() and budget2 > 0:
			budget2 -= 1
			await process_frame
			if main.session == null or vs_session.current_deal != vs_deal:
				break
			if not vs_deal.is_finished() and vs_deal.turn == 0 and not main.ui_busy:
				var legal := vs_deal.legal_moves(0)
				if not legal.is_empty():
					main._on_card_clicked(legal[0])
		if not vs_deal.is_finished():
			_fail(
				"vs-ai deal did not finish (budget %d, turn=%d, busy=%s, phase=%d, hand=%d)"
				% [budget2, vs_deal.turn, str(main.ui_busy), vs_session.phase, vs_deal.hands[0].size()]
			)
		else:
			print("- full deal played against the computer")

	print("")
	if failures == 0:
		print("UI SMOKE TEST PASSED")
	else:
		print("UI SMOKE TEST FAILED (%d)" % failures)

	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)


func _overlay_card_count(node: Node) -> int:
	var total := 0
	for child in node.get_children():
		if child is CardView:
			total += 1
		total += _overlay_card_count(child)
	return total


func _fail(message: String) -> void:
	failures += 1
	printerr("  FAIL: " + message)
	print("  FAIL: " + message)
