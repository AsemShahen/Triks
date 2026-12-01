extends SceneTree
## Headless test suite for the Trix engine.
## Run with:  godot --headless --script res://tests/run_tests.gd

const C := preload("res://core/trix_cards.gd")
const R := preload("res://core/trix_rules.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	print("== Trix engine tests ==")
	test_cards()
	test_deck()
	test_trick_winner()
	test_king_of_hearts()
	test_queens()
	test_diamonds()
	test_eltoosh()
	test_doubling()
	test_hearts_lead_restriction()
	test_follow_suit()
	test_trix_legality()
	test_trix_redeal()
	test_trix_scoring()
	test_session_flow()
	test_bot_returns_legal_cards()
	test_full_game_zero_sum()
	test_i18n()
	print("")
	if failures == 0:
		print("ALL %d CHECKS PASSED" % checks)
		quit(0)
	else:
		print("%d FAILURE(S) OUT OF %d CHECKS" % [failures, checks])
		quit(1)


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("  FAIL: " + message)
		print("  FAIL: " + message)


func check_eq(actual, expected, message: String) -> void:
	checks += 1
	if actual != expected:
		failures += 1
		var line := "  FAIL: %s (expected %s, got %s)" % [message, str(expected), str(actual)]
		printerr(line)
		print(line)


# ---------------------------------------------------------------------------

func test_cards() -> void:
	print("- cards")
	check_eq(C.make(C.HEARTS, C.KING), 24, "K♥ encoding")
	check_eq(C.suit(24), C.HEARTS, "suit of K♥")
	check_eq(C.rank(24), C.KING, "rank of K♥")
	check_eq(C.name_of(24), "K♥", "name of K♥")
	check_eq(C.seven_of_hearts(), C.make(C.HEARTS, 5), "7♥")
	check(C.is_red(C.make(C.DIAMONDS, 3)), "diamonds are red")
	check(not C.is_red(C.make(C.SPADES, 3)), "spades are black")


func test_deck() -> void:
	print("- deck")
	var deck := C.full_deck()
	check_eq(deck.size(), 52, "52 cards")
	var seen := {}
	for card in deck:
		seen[card] = true
	check_eq(seen.size(), 52, "all unique")


func _deal_with(contract: int, hands: Array, dealer: int = 0) -> TrixDeal:
	var rules := TrixRules.new()
	var deal := TrixDeal.new()
	deal.setup(hands, contract, dealer, rules, null)
	return deal


func _play_all(deal: TrixDeal, plays: Array) -> void:
	for entry in plays:
		var ok := deal.play(entry[0], entry[1])
		check(ok, "play %s by p%d" % [C.name_of(entry[1]), entry[0]])


func test_trick_winner() -> void:
	print("- trick winner")
	var hands := [
		[C.make(C.SPADES, C.ACE)],
		[C.make(C.SPADES, 5)],
		[C.make(C.HEARTS, C.ACE)],
		[C.make(C.SPADES, C.KING)],
	]
	var deal := _deal_with(R.Contract.ELTOOSH, hands, 0)
	_play_all(deal, [[0, C.make(C.SPADES, C.ACE)], [1, C.make(C.SPADES, 5)], [2, C.make(C.HEARTS, C.ACE)], [3, C.make(C.SPADES, C.KING)]])
	check_eq(deal.tricks_won[0], 1, "A♠ wins the trick")
	check_eq(deal.scores[0], -15, "winner takes the eltoosh penalty")
	check(deal.is_finished(), "deal finished when hands are empty")


func test_king_of_hearts() -> void:
	print("- king of hearts")
	var kh := C.king_of_hearts()
	var hands := [
		[C.make(C.HEARTS, 0)],
		[kh],
		[C.make(C.HEARTS, 1)],
		[C.make(C.HEARTS, 2)],
	]
	var deal := _deal_with(R.Contract.KING_OF_HEARTS, hands, 0)
	_play_all(deal, [[0, C.make(C.HEARTS, 0)], [1, kh], [2, C.make(C.HEARTS, 1)], [3, C.make(C.HEARTS, 2)]])
	check_eq(deal.scores[1], -75, "taker of K♥ loses 75")
	check_eq(deal.scores[0] + deal.scores[2] + deal.scores[3], 0, "others unaffected")


func test_queens() -> void:
	print("- queens")
	var qs := C.make(C.SPADES, C.QUEEN)
	var hands := [
		[qs],
		[C.make(C.SPADES, 2)],
		[C.make(C.SPADES, 3)],
		[C.make(C.SPADES, 4)],
	]
	var deal := _deal_with(R.Contract.QUEENS, hands, 0)
	_play_all(deal, [[0, qs], [1, C.make(C.SPADES, 2)], [2, C.make(C.SPADES, 3)], [3, C.make(C.SPADES, 4)]])
	check_eq(deal.scores[0], -25, "taker of a queen loses 25")


func test_diamonds() -> void:
	print("- diamonds")
	var hands := [
		[C.make(C.DIAMONDS, C.ACE)],
		[C.make(C.DIAMONDS, C.KING)],
		[C.make(C.DIAMONDS, C.QUEEN)],
		[C.make(C.DIAMONDS, C.JACK)],
	]
	var deal := _deal_with(R.Contract.DIAMONDS, hands, 0)
	_play_all(deal, [
		[0, C.make(C.DIAMONDS, C.ACE)],
		[1, C.make(C.DIAMONDS, C.KING)],
		[2, C.make(C.DIAMONDS, C.QUEEN)],
		[3, C.make(C.DIAMONDS, C.JACK)],
	])
	check_eq(deal.scores[0], -40, "four diamonds cost 40")


func test_eltoosh() -> void:
	print("- eltoosh")
	var hands := [
		[C.make(C.CLUBS, C.ACE)],
		[C.make(C.CLUBS, 2)],
		[C.make(C.CLUBS, 3)],
		[C.make(C.CLUBS, 4)],
	]
	var deal := _deal_with(R.Contract.ELTOOSH, hands, 0)
	_play_all(deal, [
		[0, C.make(C.CLUBS, C.ACE)],
		[1, C.make(C.CLUBS, 2)],
		[2, C.make(C.CLUBS, 3)],
		[3, C.make(C.CLUBS, 4)],
	])
	check_eq(deal.scores[0], -15, "each trick costs 15")


func test_doubling() -> void:
	print("- doubling")
	var kh := C.king_of_hearts()

	# Holder doubles, discards it off-suit, someone else wins: holder +75, winner -150.
	var hands_a := [
		[C.make(C.SPADES, C.ACE)],
		[kh],
		[C.make(C.SPADES, 2)],
		[C.make(C.SPADES, 3)],
	]
	var deal_a := _deal_with(R.Contract.KING_OF_HEARTS, hands_a, 0)
	check(deal_a.double_card(1, kh), "holder can double K♥")
	check(deal_a.is_doubled(kh), "K♥ marked doubled")
	_play_all(deal_a, [
		[0, C.make(C.SPADES, C.ACE)],
		[1, kh],
		[2, C.make(C.SPADES, 2)],
		[3, C.make(C.SPADES, 3)],
	])
	check_eq(deal_a.scores[1], 75, "doubling holder gains 75")
	check_eq(deal_a.scores[0], -150, "taker of doubled K♥ loses 150")
	check_eq(deal_a.scores[0] + deal_a.scores[1] + deal_a.scores[2] + deal_a.scores[3], -75, "doubling keeps the deal total at -75")

	# Holder wins with the doubled card while not leading: -150, leader +75.
	var hands_b := [
		[C.make(C.HEARTS, 0)],
		[kh],
		[C.make(C.HEARTS, 1)],
		[C.make(C.HEARTS, 2)],
	]
	var deal_b := _deal_with(R.Contract.KING_OF_HEARTS, hands_b, 0)
	deal_b.double_card(1, kh)
	_play_all(deal_b, [[0, C.make(C.HEARTS, 0)], [1, kh], [2, C.make(C.HEARTS, 1)], [3, C.make(C.HEARTS, 2)]])
	check_eq(deal_b.scores[1], -150, "holder who wins the doubled card pays 150")
	check_eq(deal_b.scores[0], 75, "leader who fed it gains 75")

	# Holder leads the doubled card and wins: only -75.
	var hands_c := [
		[kh],
		[C.make(C.HEARTS, 0)],
		[C.make(C.HEARTS, 1)],
		[C.make(C.HEARTS, 2)],
	]
	var deal_c := _deal_with(R.Contract.KING_OF_HEARTS, hands_c, 0)
	deal_c.double_card(0, kh)
	_play_all(deal_c, [[0, kh], [1, C.make(C.HEARTS, 0)], [2, C.make(C.HEARTS, 1)], [3, C.make(C.HEARTS, 2)]])
	check_eq(deal_c.scores[0], -75, "leading your own doubled K♥ costs only 75")


func test_hearts_lead_restriction() -> void:
	print("- hearts lead restriction")
	var hands := [
		[C.make(C.HEARTS, 5), C.make(C.SPADES, 5)],
		[C.make(C.CLUBS, 2), C.make(C.CLUBS, 3)],
		[C.make(C.DIAMONDS, 2), C.make(C.DIAMONDS, 3)],
		[C.make(C.SPADES, 2), C.make(C.SPADES, 3)],
	]
	var deal := _deal_with(R.Contract.KING_OF_HEARTS, hands, 0)
	var legal := deal.legal_moves(0)
	check(not legal.has(C.make(C.HEARTS, 5)), "cannot lead a heart while holding another suit")
	check(legal.has(C.make(C.SPADES, 5)), "can lead the other suit")

	# A hand of only hearts may lead hearts.
	var only_hearts := [
		[C.make(C.HEARTS, 5)],
		[C.make(C.CLUBS, 2)],
		[C.make(C.DIAMONDS, 2)],
		[C.make(C.SPADES, 2)],
	]
	var deal2 := _deal_with(R.Contract.KING_OF_HEARTS, only_hearts, 0)
	check(deal2.legal_moves(0).has(C.make(C.HEARTS, 5)), "all-hearts hand may lead hearts")


func test_follow_suit() -> void:
	print("- follow suit")
	var hands := [
		[C.make(C.SPADES, 5), C.make(C.SPADES, 6)],
		[C.make(C.SPADES, 2), C.make(C.HEARTS, 9)],
		[C.make(C.HEARTS, 2), C.make(C.HEARTS, 3)],
		[C.make(C.HEARTS, 4), C.make(C.HEARTS, 5)],
	]
	var deal := _deal_with(R.Contract.ELTOOSH, hands, 0)
	deal.play(0, C.make(C.SPADES, 5))
	var legal := deal.legal_moves(1)
	check_eq(legal.size(), 1, "must follow suit")
	check(legal.has(C.make(C.SPADES, 2)), "the spade is the only legal card")

	deal.play(1, C.make(C.SPADES, 2))
	var legal2 := deal.legal_moves(2)
	check_eq(legal2.size(), 2, "void player may discard anything")


func test_trix_legality() -> void:
	print("- trix legality")
	var js := C.make(C.SPADES, C.JACK)
	var hands := [
		[js, C.make(C.HEARTS, 5), C.make(C.SPADES, 8)],
		[C.make(C.HEARTS, C.JACK)],
		[C.make(C.DIAMONDS, C.JACK)],
		[C.make(C.CLUBS, C.JACK)],
	]
	var deal := _deal_with(R.Contract.TRIX, hands, 0)
	var legal := deal.legal_moves(0)
	check(legal.has(js), "a jack is always legal")
	check_eq(legal.size(), 1, "only the jack is legal on an empty layout")

	deal.play(0, js)
	check_eq(deal.lo[C.SPADES], C.JACK, "layout low set to jack")
	check_eq(deal.hi[C.SPADES], C.JACK, "layout high set to jack")

	var legal2 := deal.legal_moves(1)
	check(legal2.has(C.make(C.HEARTS, C.JACK)), "another jack still legal")

	# Player 0 may now play 10♠ (one below) or Q♠ if held.
	var hands2 := [
		[C.make(C.SPADES, C.QUEEN), C.make(C.SPADES, C.KING), C.make(C.SPADES, 8)],
		[C.make(C.HEARTS, 2)],
		[C.make(C.DIAMONDS, 2)],
		[C.make(C.CLUBS, 2)],
	]
	var deal2 := _deal_with(R.Contract.TRIX, hands2, 0)
	deal2.lo[C.SPADES] = C.JACK
	deal2.hi[C.SPADES] = C.JACK
	var legal3 := deal2.legal_moves(0)
	check(legal3.has(C.make(C.SPADES, C.QUEEN)), "Q♠ legal above J♠")
	check(legal3.has(C.make(C.SPADES, 8)), "10♠ legal below J♠")
	check(not legal3.has(C.make(C.SPADES, C.KING)), "K♠ not legal yet")


func test_trix_redeal() -> void:
	print("- trix redeal")
	var rules := TrixRules.new()
	rules.trix_redeal = true

	var four_twos := TrixDeal.new()
	four_twos.setup([
		[C.make(C.SPADES, C.TWO), C.make(C.HEARTS, C.TWO), C.make(C.DIAMONDS, C.TWO), C.make(C.CLUBS, C.TWO)],
		[C.make(C.SPADES, 5)],
		[C.make(C.HEARTS, 5)],
		[C.make(C.DIAMONDS, 5)],
	], R.Contract.TRIX, 0, rules, null)
	check(four_twos.trix_needs_redeal(), "four twos force a redeal")

	var three_and_three := TrixDeal.new()
	three_and_three.setup([
		[C.make(C.SPADES, C.TWO), C.make(C.HEARTS, C.TWO), C.make(C.DIAMONDS, C.TWO), C.make(C.CLUBS, C.THREE)],
		[C.make(C.SPADES, 5)],
		[C.make(C.HEARTS, 5)],
		[C.make(C.DIAMONDS, 5)],
	], R.Contract.TRIX, 0, rules, null)
	check(three_and_three.trix_needs_redeal(), "three twos plus the 3 of the fourth suit")

	var wrong_three := TrixDeal.new()
	wrong_three.setup([
		[C.make(C.SPADES, C.TWO), C.make(C.HEARTS, C.TWO), C.make(C.DIAMONDS, C.TWO), C.make(C.SPADES, C.THREE)],
		[C.make(C.SPADES, 5)],
		[C.make(C.HEARTS, 5)],
		[C.make(C.DIAMONDS, 5)],
	], R.Contract.TRIX, 0, rules, null)
	check(not wrong_three.trix_needs_redeal(), "the 3 must be of the missing suit")

	rules.trix_redeal = false
	check(not four_twos.trix_needs_redeal(), "redeal is disabled by default")


func test_trix_scoring() -> void:
	print("- trix scoring")
	var hands := [
		[C.make(C.SPADES, C.JACK)],
		[C.make(C.HEARTS, C.JACK)],
		[C.make(C.DIAMONDS, C.JACK)],
		[C.make(C.CLUBS, C.JACK)],
	]
	var deal := _deal_with(R.Contract.TRIX, hands, 0)
	check(deal.play(0, C.make(C.SPADES, C.JACK)), "p0 plays J♠")
	check_eq(deal.scores[0], 200, "first out scores 200")
	check_eq(deal.turn, 1, "turn passes to p1")
	deal.play(1, C.make(C.HEARTS, C.JACK))
	check_eq(deal.scores[1], 150, "second out scores 150")
	deal.play(2, C.make(C.DIAMONDS, C.JACK))
	check_eq(deal.scores[2], 100, "third out scores 100")
	check(deal.is_finished(), "deal ends once three players are out")
	check_eq(deal.scores[3], 50, "last player scores 50")
	check_eq(deal.scores[0] + deal.scores[1] + deal.scores[2] + deal.scores[3], 500, "trix total is +500")


func test_session_flow() -> void:
	print("- session flow")
	var rules := TrixRules.new()
	var session := TrixSession.new(rules, 12345)
	session.start()
	check_eq(session.available_contracts().size(), 5, "five contracts available")
	check_eq(session.phase, TrixSession.Phase.CHOOSING, "starts by choosing a contract")
	check(session.pending_hands[session.kingdom_owner].has(C.seven_of_hearts()), "kingdom owner holds 7♥")

	var owner := session.kingdom_owner
	check(session.choose_contract(R.Contract.ELTOOSH), "choose eltoosh")
	check_eq(session.phase, TrixSession.Phase.PLAYING, "deal started")
	check_eq(session.current_deal.contract, R.Contract.ELTOOSH, "deal contract matches")

	# Play the deal out randomly.
	_play_random(session.current_deal, RandomNumberGenerator.new())
	check(session.current_deal.is_finished(), "deal finished")
	session.finish_deal()
	check_eq(session.deal_number(), 2, "advanced to deal 2")
	check_eq(session.available_contracts().size(), 4, "four contracts left")
	check_eq(session.kingdom_owner, owner, "same owner within a kingdom")


func _play_random(deal: TrixDeal, rng: RandomNumberGenerator) -> void:
	var guard := 0
	while not deal.is_finished() and guard < 1000:
		guard += 1
		var p := deal.turn
		var legal := deal.legal_moves(p)
		if legal.is_empty():
			if not deal.pass_turn(p):
				break
			continue
		if not deal.play(p, legal[rng.randi_range(0, legal.size() - 1)]):
			break
	check(guard < 1000, "random deal terminated")


func test_bot_returns_legal_cards() -> void:
	print("- bot legality")
	var rules := TrixRules.new()
	for contract in R.ALL_CONTRACTS:
		for seed_value in range(5):
			var session := TrixSession.new(rules, 1000 + seed_value)
			session.start()
			session.choose_contract(contract)
			var deal := session.current_deal
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			var guard := 0
			while not deal.is_finished() and guard < 400:
				guard += 1
				var p := deal.turn
				var legal := deal.legal_moves(p)
				if legal.is_empty():
					deal.pass_turn(p)
					continue
				var chosen: int = TrixBot.choose_card(deal, p)
				check(legal.has(chosen), "bot card is legal (contract %d)" % contract)
				deal.play(p, chosen)
			check(deal.is_finished(), "bot deal finished (contract %d)" % contract)


func test_full_game_zero_sum() -> void:
	print("- full game, zero sum")
	for seed_value in [1, 2, 3, 4, 5, 6, 7, 8]:
		var rules := TrixRules.new()
		rules.kingdoms = 4
		var session := TrixSession.new(rules, seed_value * 7919)
		session.start()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value

		var deals := 0
		var guard := 0
		while not session.is_game_over() and guard < 100:
			guard += 1
			var contract := TrixBot.choose_contract(
				session.pending_hands[session.kingdom_owner],
				session.available_contracts(),
				rules
			)
			check(session.choose_contract(contract), "session accepts contract")
			var deal := session.current_deal
			var inner := 0
			while not deal.is_finished() and inner < 600:
				inner += 1
				var p := deal.turn
				var legal := deal.legal_moves(p)
				if legal.is_empty():
					deal.pass_turn(p)
					continue
				var card: int = TrixBot.choose_card(deal, p)
				if not deal.play(p, card):
					break
			check(deal.is_finished(), "deal completed (seed %d)" % seed_value)
			session.finish_deal()
			deals += 1

		check_eq(deals, 20, "twenty deals in a full game")
		check(session.is_game_over(), "game over after four kingdoms")
		var total: int = session.scores[0] + session.scores[1] + session.scores[2] + session.scores[3]
		check_eq(total, 0, "final scores always sum to zero")


func test_i18n() -> void:
	print("- localisation")
	check_eq(I18n.DEFAULT_LANGUAGE, I18n.EN, "English is the default language")

	I18n.set_language(I18n.EN)
	check(not I18n.is_rtl(), "English is left-to-right")
	check_eq(I18n.contract_name(R.Contract.KING_OF_HEARTS), "King of Hearts", "contract name in English")
	check_eq(I18n.contract_description(R.Contract.TRIX), "Get rid of your cards first", "contract description in English")
	check_eq(I18n.card_name(C.king_of_hearts()), "K of Hearts", "card name in English")
	check_eq(I18n.f("round_info", [3, 20, 2, 4]), "Round 3 / 20   •   Kingdom 2 / 4", "formatted English text")

	I18n.set_language(I18n.AR)
	check(I18n.is_rtl(), "Arabic is right-to-left")
	check_eq(I18n.contract_name(R.Contract.KING_OF_HEARTS), "شيخ الكبة", "contract name in Arabic")
	check_eq(I18n.card_name(C.king_of_hearts()), "K كبة", "card name in Arabic")
	check_eq(I18n.t("yes"), "نعم", "Arabic UI text")

	I18n.set_language(I18n.EN)
