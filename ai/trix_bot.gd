class_name TrixBot
extends RefCounted
## Heuristic computer player.
##
## The bot only uses information a human at the table would know:
## its own hand, the cards already played, hand sizes and revealed voids.

const C := preload("res://core/trix_cards.gd")
const R := preload("res://core/trix_rules.gd")


# ---------------------------------------------------------------------------
# Contract selection
# ---------------------------------------------------------------------------

static func choose_contract(hand: Array, available: Array[int], rules: TrixRules) -> int:
	var best := available[0]
	var best_value := -INF
	for contract in available:
		var value := _contract_value(hand, contract, rules)
		if value > best_value:
			best_value = value
			best = contract
	return best


static func _contract_value(hand: Array, contract: int, rules: TrixRules) -> float:
	var value := 0.0
	match contract:
		R.Contract.KING_OF_HEARTS:
			var hearts := 0
			var has_king := false
			for card in hand:
				if C.suit(card) == C.HEARTS:
					hearts += 1
					if C.rank(card) == C.KING:
						has_king = true
			value = hearts * 6.0
			if has_king:
				value -= 55.0
				# A long heart suit lets us shed the king safely.
				value += hearts * 4.0
			value += _low_cards_bonus(hand) * 0.15

		R.Contract.QUEENS:
			var queens := 0
			for card in hand:
				if C.rank(card) == C.QUEEN:
					queens += 1
			value = -queens * 24.0 + _void_potential(hand) * 4.0

		R.Contract.DIAMONDS:
			var diamonds := 0
			for card in hand:
				if C.suit(card) == C.DIAMONDS:
					diamonds += 1
			value = -diamonds * 6.0 + _void_potential(hand) * 3.0

		R.Contract.ELTOOSH:
			value = _low_cards_bonus(hand) * 0.6

		R.Contract.TRIX:
			value = _trix_hand_value(hand)
	return value


static func _low_cards_bonus(hand: Array) -> float:
	var total := 0.0
	for card in hand:
		total += float(C.ACE - C.rank(card))
	return total


static func _void_potential(hand: Array) -> float:
	var counts := [0, 0, 0, 0]
	for card in hand:
		counts[C.suit(card)] += 1
	var score := 0.0
	for s in range(4):
		if counts[s] <= 2:
			score += 1.0
	return score


static func _trix_hand_value(hand: Array) -> float:
	var value := 0.0
	var counts := [0, 0, 0, 0]
	for card in hand:
		counts[C.suit(card)] += 1
		if C.rank(card) == C.JACK:
			value += 10.0
	for s in range(4):
		value += _longest_run(hand, s) * 2.5
	value += _low_cards_bonus(hand) * 0.2
	return value


static func _longest_run(hand: Array, suit: int) -> int:
	var present: Array[bool] = []
	present.resize(13)
	for i in range(13):
		present[i] = false
	for card in hand:
		if C.suit(card) == suit:
			present[C.rank(card)] = true
	var best := 0
	var current := 0
	for r in range(13):
		if present[r]:
			current += 1
			best = maxi(best, current)
		else:
			current = 0
	return best


# ---------------------------------------------------------------------------
# Doubling decision
# ---------------------------------------------------------------------------

static func choose_doubles(deal: TrixDeal, player: int) -> Array[int]:
	var result: Array[int] = []
	var options := deal.doublable_cards(player)
	if options.is_empty():
		return result
	for card in options:
		var suit_count := 0
		for c in deal.hands[player]:
			if C.suit(c) == C.suit(card):
				suit_count += 1
		# Double when the suit is long enough to ditch the card safely,
		# or when holding several queens (harder to avoid).
		if suit_count >= 4:
			result.append(card)
	return result


# ---------------------------------------------------------------------------
# Card selection
# ---------------------------------------------------------------------------

static func choose_card(deal: TrixDeal, player: int) -> int:
	var legal := deal.legal_moves(player)
	if legal.is_empty():
		return -1
	if legal.size() == 1:
		return legal[0]
	if deal.is_trix():
		return _choose_trix_card(deal, player, legal)
	return _choose_trick_card(deal, player, legal)


static func _choose_trick_card(deal: TrixDeal, player: int, legal: Array[int]) -> int:
	var contract := deal.contract
	var led: int = deal.trick_led_suit()
	var best_rank: int = deal.trick_best_rank()
	var trick_penalty := 0
	for entry in deal.trick:
		trick_penalty += R.penalty_value(contract, entry[1])
	var trick_is_empty := deal.trick.is_empty()

	var best_card: int = legal[0]
	var best_cost := INF

	for card in legal:
		var win_prob := 0.0
		var follows := led == -1 or C.suit(card) == led

		if trick_is_empty:
			win_prob = _lead_win_prob(deal, player, card)
		elif not follows:
			win_prob = 0.0
		elif C.rank(card) <= best_rank:
			win_prob = 0.0
		else:
			win_prob = _hold_prob(deal, player, led, C.rank(card))

		var my_penalty: int = R.penalty_value(contract, card)
		var win_cost := float(trick_penalty + my_penalty)
		if contract == R.Contract.ELTOOSH:
			win_cost += 15.0

		var cost := win_prob * win_cost

		# Winning also means leading the next trick: a small extra risk.
		if contract != R.Contract.ELTOOSH:
			cost += win_prob * 1.5

		# Dumping a penalty card off-suit is a gift: it costs us nothing.
		if win_prob < 0.02 and my_penalty > 0:
			cost -= my_penalty * 0.6

		# Prefer low cards, all else equal.
		cost += C.rank(card) * 0.02

		if cost < best_cost:
			best_cost = cost
			best_card = card

	return best_card


## Probability that a led card ends up winning the trick.
static func _lead_win_prob(deal: TrixDeal, player: int, card: int) -> float:
	var suit: int = C.suit(card)
	var rank: int = C.rank(card)
	var prob := 1.0
	for q in range(4):
		if q == player or deal.player_done(q):
			continue
		if deal.void_suits[q][suit]:
			continue
		prob *= 1.0 - _prob_player_beats(deal, player, q, suit, rank)
	return prob


## Probability that none of the players after `player` beats `rank` in `suit`.
static func _hold_prob(deal: TrixDeal, player: int, suit: int, rank: int) -> float:
	var prob := 1.0
	var remaining := 3 - deal.trick.size()
	var seat := player
	for i in range(remaining):
		seat = (seat + 1) % 4
		if deal.player_done(seat):
			continue
		if deal.void_suits[seat][suit]:
			continue
		prob *= 1.0 - _prob_player_beats(deal, player, seat, suit, rank)
	return prob


static func _prob_player_beats(deal: TrixDeal, me: int, q: int, suit: int, rank: int) -> float:
	var higher := 0
	for r in range(rank + 1, 13):
		var card: int = C.make(suit, r)
		if deal.played_cards.has(card):
			continue
		if deal.hands[me].has(card):
			continue
		higher += 1
	if higher == 0:
		return 0.0

	var unknown_total := 0
	for p in range(4):
		if p != me and not deal.player_done(p):
			unknown_total += deal.hand_sizes[p]
	if unknown_total <= 0:
		return 0.0

	var share := float(deal.hand_sizes[q]) / float(unknown_total)
	return clampf(higher * share, 0.0, 0.95)


# ---------------------------------------------------------------------------
# Trix contract
# ---------------------------------------------------------------------------

static func _choose_trix_card(deal: TrixDeal, player: int, legal: Array[int]) -> int:
	var best_card: int = legal[0]
	var best_score := -INF
	for card in legal:
		var score := _trix_card_score(deal, player, card)
		if score > best_score:
			best_score = score
			best_card = card
	return best_card


static func _trix_card_score(deal: TrixDeal, player: int, card: int) -> float:
	var s: int = C.suit(card)
	var r: int = C.rank(card)

	var new_lo := deal.lo.duplicate()
	var new_hi := deal.hi.duplicate()
	var opens_suit: bool = new_lo[s] == -1
	if opens_suit:
		new_lo[s] = r
		new_hi[s] = r
	else:
		new_lo[s] = mini(int(new_lo[s]), r)
		new_hi[s] = maxi(int(new_hi[s]), r)

	var mobility := 0
	for other in deal.hands[player]:
		if other == card:
			continue
		var os: int = C.suit(other)
		var orank: int = C.rank(other)
		if orank == C.JACK:
			mobility += 1
		elif new_lo[os] != -1 and (orank == new_lo[os] - 1 or orank == new_hi[os] + 1):
			mobility += 1

	var score := float(mobility) * 10.0
	score += float(_run_length(deal.hands[player], s, r)) * 3.0

	if opens_suit and r == C.JACK:
		# Opening a suit is only good when we actually hold cards in it.
		var count := 0
		for other in deal.hands[player]:
			if C.suit(other) == s and other != card:
				count += 1
		score += float(count) * 4.0

	# Slightly prefer getting rid of extreme low cards.
	if r <= 3:
		score += float(4 - r) * 0.2
	return score


static func _run_length(hand: Array, suit: int, rank: int) -> int:
	var present: Array[bool] = []
	present.resize(13)
	for i in range(13):
		present[i] = false
	for card in hand:
		if C.suit(card) == suit:
			present[C.rank(card)] = true
	var length := 0
	var r := rank - 1
	while r >= 0 and present[r]:
		length += 1
		r -= 1
	r = rank + 1
	while r < 13 and present[r]:
		length += 1
		r += 1
	return length
