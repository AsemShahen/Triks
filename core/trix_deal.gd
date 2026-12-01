class_name TrixDeal
extends RefCounted
## A single deal (one contract) with its full rules engine.
##
## Handles both families of contracts:
##   * trick contracts (King of Hearts, Queens, Diamonds, Eltoosh)
##   * the Trix layout contract
##
## All state lives here; the UI and the bots only read it.

const C := preload("res://core/trix_cards.gd")
const R := preload("res://core/trix_rules.gd")

var contract: int = 0
var rules: TrixRules
var rng: RandomNumberGenerator

## hands[p] is the list of cards still held by player p.
var hands: Array = [[], [], [], []]
## Public knowledge: how many cards each player still holds.
var hand_sizes: Array[int] = [0, 0, 0, 0]
## Whose turn it is.
var turn: int = 0
## Who led the current trick.
var leader: int = 0
## Current trick: array of [player, card] pairs.
var trick: Array = []
var tricks_won: Array[int] = [0, 0, 0, 0]
## Penalty cards collected by each player (for display).
var collected: Array = [[], [], [], []]
## Score delta produced by this deal.
var scores: Array[int] = [0, 0, 0, 0]
## Every card already played, in order.
var played_cards: Array[int] = []
## void_suits[p][s] is true once player p failed to follow suit s.
var void_suits: Array = []

## Doubling: card -> player who exposed it.
var doubled_by: Dictionary = {}

## Trix layout: lowest / highest rank present per suit (-1 = empty).
var lo: Array[int] = [-1, -1, -1, -1]
var hi: Array[int] = [-1, -1, -1, -1]
## Order in which players emptied their hands (Trix only).
var finish_order: Array[int] = []

## The last completed trick (kept for display).
var last_trick: Array = []
var last_winner: int = -1

var finished: bool = false


func setup(p_hands: Array, p_contract: int, dealer: int, p_rules: TrixRules, p_rng: RandomNumberGenerator = null) -> void:
	hands = p_hands
	contract = p_contract
	rules = p_rules
	rng = p_rng
	turn = dealer
	leader = dealer
	void_suits = [
		[false, false, false, false],
		[false, false, false, false],
		[false, false, false, false],
		[false, false, false, false],
	]
	for p in range(4):
		hand_sizes[p] = hands[p].size()


# ---------------------------------------------------------------------------
# Queries
# ---------------------------------------------------------------------------

func is_trix() -> bool:
	return contract == R.Contract.TRIX


func is_finished() -> bool:
	return finished


func current_player() -> int:
	return turn


func hand_of(player: int) -> Array:
	return hands[player]


func player_done(player: int) -> bool:
	if is_trix():
		return finish_order.has(player)
	return hands[player].is_empty()


func cards_left() -> int:
	var total := 0
	for p in range(4):
		total += hands[p].size()
	return total


## Cards of the trick that are worth points.
func trick_penalty_cards() -> Array[int]:
	var result: Array[int] = []
	for entry in trick:
		var card: int = entry[1]
		if R.penalty_value(contract, card) > 0:
			result.append(card)
	return result


## Highest rank of the led suit currently in the trick (-1 when empty).
func trick_best_rank() -> int:
	if trick.is_empty():
		return -1
	var led: int = C.suit(trick[0][1])
	var best := -1
	for entry in trick:
		var card: int = entry[1]
		if C.suit(card) == led:
			best = maxi(best, C.rank(card))
	return best


func trick_led_suit() -> int:
	if trick.is_empty():
		return -1
	return C.suit(trick[0][1])


# ---------------------------------------------------------------------------
# Legal moves
# ---------------------------------------------------------------------------

func legal_moves(player: int) -> Array[int]:
	var result: Array[int] = []
	if finished or player_done(player):
		return result

	if is_trix():
		for card in hands[player]:
			if _trix_legal(card):
				result.append(card)
		return result

	var hand: Array = hands[player]

	if trick.is_empty():
		if contract == R.Contract.KING_OF_HEARTS and rules.hearts_lead_restricted:
			var has_non_heart := false
			for card in hand:
				if C.suit(card) != C.HEARTS:
					has_non_heart = true
					break
			if has_non_heart:
				for card in hand:
					if C.suit(card) != C.HEARTS:
						result.append(card)
				return result
		for card in hand:
			result.append(card)
		return result

	var led: int = C.suit(trick[0][1])
	for card in hand:
		if C.suit(card) == led:
			result.append(card)
	if not result.is_empty():
		return result

	# Void in the led suit: may discard anything, unless a penalty card is forced.
	if rules.must_discard_penalty and contract != R.Contract.ELTOOSH:
		for card in hand:
			if R.penalty_value(contract, card) > 0:
				result.append(card)
		if not result.is_empty():
			return result

	for card in hand:
		result.append(card)
	return result


func _trix_legal(card: int) -> bool:
	var s: int = C.suit(card)
	var r: int = C.rank(card)
	if r == C.JACK:
		return true
	if lo[s] == -1:
		return false
	return r == lo[s] - 1 or r == hi[s] + 1


func can_pass(player: int) -> bool:
	return is_trix() and not finished and not player_done(player) and legal_moves(player).is_empty()


# ---------------------------------------------------------------------------
# Actions
# ---------------------------------------------------------------------------

func play(player: int, card: int) -> bool:
	if finished or player != turn:
		return false
	if not legal_moves(player).has(card):
		return false

	hands[player].erase(card)
	hand_sizes[player] -= 1
	played_cards.append(card)

	if is_trix():
		_trix_place(player, card)
		return true

	if not trick.is_empty():
		var led: int = C.suit(trick[0][1])
		if C.suit(card) != led:
			void_suits[player][led] = true

	trick.append([player, card])
	if trick.size() == 4:
		_finish_trick()
	else:
		turn = _next_active(player)
	return true


func pass_turn(player: int) -> bool:
	if not can_pass(player):
		return false
	turn = _next_active(player)
	return true


func _next_active(from: int) -> int:
	for i in range(1, 5):
		var n: int = (from + i) % 4
		if not player_done(n):
			return n
	return from


# ---------------------------------------------------------------------------
# Doubling (expose K♥ / queens before the first lead)
# ---------------------------------------------------------------------------

func doublable_cards(player: int) -> Array[int]:
	var result: Array[int] = []
	if not rules.allow_doubling:
		return result
	if not trick.is_empty() or not played_cards.is_empty():
		return result
	if contract == R.Contract.KING_OF_HEARTS:
		var kh := C.king_of_hearts()
		if hands[player].has(kh) and not doubled_by.has(kh):
			result.append(kh)
	elif contract == R.Contract.QUEENS:
		for card in hands[player]:
			if C.rank(card) == C.QUEEN and not doubled_by.has(card):
				result.append(card)
	return result


func can_double(player: int) -> bool:
	return not doublable_cards(player).is_empty()


func double_card(player: int, card: int) -> bool:
	if not doublable_cards(player).has(card):
		return false
	doubled_by[card] = player
	return true


func is_doubled(card: int) -> bool:
	return doubled_by.has(card)


# ---------------------------------------------------------------------------
# Trick resolution
# ---------------------------------------------------------------------------

func _finish_trick() -> void:
	var led: int = C.suit(trick[0][1])
	var best_index := 0
	for i in range(1, trick.size()):
		var card: int = trick[i][1]
		if C.suit(card) == led and C.rank(card) > C.rank(trick[best_index][1]):
			best_index = i

	var winner: int = trick[best_index][0]
	var winning_card: int = trick[best_index][1]
	var trick_leader: int = trick[0][0]

	var cards: Array[int] = []
	for entry in trick:
		cards.append(entry[1])

	tricks_won[winner] += 1
	_award(winner, winning_card, trick_leader, cards)

	last_trick = trick.duplicate()
	last_winner = winner

	trick.clear()
	turn = winner
	leader = winner

	if hands[0].is_empty() and hands[1].is_empty() and hands[2].is_empty() and hands[3].is_empty():
		finished = true


func _award(winner: int, winning_card: int, trick_leader: int, cards: Array[int]) -> void:
	match contract:
		R.Contract.KING_OF_HEARTS:
			var kh := C.king_of_hearts()
			if cards.has(kh):
				collected[winner].append(kh)
				_score_penalty_card(kh, winner, trick_leader)

		R.Contract.QUEENS:
			for card in cards:
				if C.rank(card) == C.QUEEN:
					collected[winner].append(card)
					_score_penalty_card(card, winner, trick_leader)

		R.Contract.DIAMONDS:
			var diamonds := 0
			for card in cards:
				if C.suit(card) == C.DIAMONDS:
					diamonds += 1
					collected[winner].append(card)
			scores[winner] -= 10 * diamonds

		R.Contract.ELTOOSH:
			scores[winner] -= 15


func _score_penalty_card(card: int, winner: int, trick_leader: int) -> void:
	var base: int = R.penalty_value(contract, card)
	if not doubled_by.has(card):
		scores[winner] -= base
		return

	var holder: int = doubled_by[card]
	if winner == holder:
		if trick_leader == holder:
			# The holder led the card and it won: single penalty only.
			scores[holder] -= base
		else:
			scores[holder] -= 2 * base
			scores[trick_leader] += base
	else:
		scores[holder] += base
		scores[winner] -= 2 * base


# ---------------------------------------------------------------------------
# Trix layout resolution
# ---------------------------------------------------------------------------

func _trix_place(player: int, card: int) -> void:
	var s: int = C.suit(card)
	var r: int = C.rank(card)
	if lo[s] == -1:
		lo[s] = r
		hi[s] = r
	else:
		lo[s] = mini(lo[s], r)
		hi[s] = maxi(hi[s], r)

	if hands[player].is_empty():
		finish_order.append(player)
		var place_points: Array[int] = [200, 150, 100, 50]
		scores[player] = place_points[finish_order.size() - 1]

		if finish_order.size() == 3:
			for p in range(4):
				if not finish_order.has(p):
					finish_order.append(p)
					scores[p] = 50
					break
			finished = true
			return

	turn = _next_active(player)


## True when a Trix deal should be redealt (four 2s, or three 2s + the 3).
func trix_needs_redeal() -> bool:
	if not is_trix() or not rules.trix_redeal:
		return false
	for p in range(4):
		var two_suits: Array[int] = []
		var three_suits: Array[int] = []
		for card in hands[p]:
			if C.rank(card) == C.TWO:
				two_suits.append(C.suit(card))
			elif C.rank(card) == C.THREE:
				three_suits.append(C.suit(card))
		if two_suits.size() == 4:
			return true
		if two_suits.size() == 3:
			for s in range(4):
				if not two_suits.has(s) and three_suits.has(s):
					return true
	return false


# ---------------------------------------------------------------------------
# Helpers for UI / bots
# ---------------------------------------------------------------------------

func leader_of_trick() -> int:
	return leader


func seat_name(player: int) -> String:
	return "اللاعب %d" % (player + 1)
