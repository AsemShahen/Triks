extends SceneTree
## Geometry regression test: at several window sizes, no card may leave the
## screen or overlap a player panel.
##
## Run with:  godot --headless --path . --script res://tests/layout_check.gd

var failures := 0


func _initialize() -> void:
	print("== Layout test ==")
	var packed: PackedScene = load("res://ui/main.tscn")
	if packed == null:
		_fail("main.tscn did not load")
		quit(1)
		return

	var main: Control = packed.instantiate()
	root.add_child(main)
	await process_frame

	for dims in [Vector2(1080, 680), Vector2(1280, 760), Vector2(1416, 729), Vector2(1920, 1080)]:
		# Trix layout with every suit filled from 2 to A (worst case width).
		main.size = dims
		main._start_game(1)
		main._on_contract_chosen(TrixRules.Contract.TRIX)
		var deal: TrixDeal = main.session.current_deal
		for s in range(4):
			deal.lo[s] = 0
			deal.hi[s] = 12
		main._refresh_table()
		await process_frame
		_check(main, dims, "trix")

		# Four trick cards around the middle.
		main._show_menu()
		main.size = dims
		main._start_game(1)
		main._on_contract_chosen(TrixRules.Contract.ELTOOSH)
		deal = main.session.current_deal
		deal.trick = [
			[0, TrixCards.make(0, 12)], [1, TrixCards.make(1, 11)],
			[2, TrixCards.make(2, 10)], [3, TrixCards.make(3, 9)],
		]
		main._refresh_table()
		await process_frame
		_check(main, dims, "trick")

	print("")
	if failures == 0:
		print("LAYOUT TEST PASSED")
	else:
		print("LAYOUT TEST FAILED (%d)" % failures)
	quit(0 if failures == 0 else 1)


func _check(main: Control, dims: Vector2, label: String) -> void:
	var screen := Rect2(Vector2.ZERO, dims)
	var panels: Array[Rect2] = []
	for panel in main.seat_panels:
		panels.append(Rect2(panel.position, panel.size))

	var cards := 0
	for layer in [main.trick_layer, main.hand_layer]:
		for child in layer.get_children():
			if not (child is CardView):
				continue
			cards += 1
			var rect := Rect2(child.position, child.size)
			if not screen.encloses(rect):
				_fail("%s %s: card %s outside screen %s" % [label, dims, rect, screen])
			for i in range(panels.size()):
				if panels[i].intersects(rect):
					_fail("%s %s: card %s overlaps seat %d %s" % [label, dims, rect, i, panels[i]])
	print("- %s at %s: %d cards checked" % [label, dims, cards])


func _fail(message: String) -> void:
	failures += 1
	printerr("  FAIL: " + message)
	print("  FAIL: " + message)
