class_name TrixSession
extends RefCounted
## A full game: four kingdoms, five deals each, running scores.

enum Phase { CHOOSING, PLAYING, GAME_OVER }

var rules: TrixRules
var rng: RandomNumberGenerator

var scores: Array[int] = [0, 0, 0, 0]
var kingdom_owner: int = 0
var kingdom_index: int = 0
var deal_index: int = 0
var total_deals: int = 20

var contracts_left: Array[int] = []
var pending_hands: Array = []
var current_deal: TrixDeal
var phase: int = Phase.CHOOSING

## Set when the current deal ended and its score was already applied.
var deal_resolved: bool = false


func _init(p_rules: TrixRules = null, seed_value: int = 0) -> void:
	rules = p_rules if p_rules != null else TrixRules.new()
	rng = RandomNumberGenerator.new()
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	total_deals = rules.kingdoms * 5


func start() -> void:
	scores = [0, 0, 0, 0]
	kingdom_index = 0
	deal_index = 0
	contracts_left = TrixRules.ALL_CONTRACTS.duplicate()
	kingdom_owner = -1
	deal_resolved = false
	current_deal = null
	_deal_hands()
	phase = Phase.CHOOSING


func _shuffled_deck() -> Array[int]:
	var deck := TrixCards.full_deck()
	# Fisher-Yates with the session RNG so a seed reproduces the whole game.
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := deck[i]
		deck[i] = deck[j]
		deck[j] = tmp
	return deck


func _deal_hands() -> void:
	var deck := _shuffled_deck()
	pending_hands = [[], [], [], []]
	for i in range(52):
		pending_hands[i % 4].append(deck[i])
	for p in range(4):
		pending_hands[p].sort()

	if kingdom_owner == -1:
		var seven := TrixCards.seven_of_hearts()
		for p in range(4):
			if pending_hands[p].has(seven):
				kingdom_owner = p
				break


func available_contracts() -> Array[int]:
	return contracts_left.duplicate()


func kingdom_number() -> int:
	return kingdom_index + 1


func deal_number() -> int:
	return deal_index + 1


func choose_contract(contract: int) -> bool:
	if phase != Phase.CHOOSING:
		return false
	if not contracts_left.has(contract):
		return false

	if contract == TrixRules.Contract.TRIX and rules.trix_redeal:
		var attempts := 0
		while attempts < 20:
			current_deal = TrixDeal.new()
			current_deal.setup(pending_hands, contract, kingdom_owner, rules, rng)
			if not current_deal.trix_needs_redeal():
				break
			_deal_hands()
			attempts += 1
	else:
		current_deal = TrixDeal.new()
		current_deal.setup(pending_hands, contract, kingdom_owner, rules, rng)

	phase = Phase.PLAYING
	deal_resolved = false
	return true


func is_deal_finished() -> bool:
	return current_deal != null and current_deal.is_finished()


## Applies the finished deal's score and moves to the next deal.
## Returns true when the whole game is over.
func finish_deal() -> bool:
	if phase != Phase.PLAYING or current_deal == null or not current_deal.is_finished():
		return false
	if deal_resolved:
		return phase == Phase.GAME_OVER

	for p in range(4):
		scores[p] += current_deal.scores[p]
	deal_resolved = true
	contracts_left.erase(current_deal.contract)
	deal_index += 1

	if deal_index >= total_deals:
		phase = Phase.GAME_OVER
		return true

	if contracts_left.is_empty():
		kingdom_index += 1
		kingdom_owner = (kingdom_owner + 1) % 4
		contracts_left = TrixRules.ALL_CONTRACTS.duplicate()

	current_deal = null
	_deal_hands()
	phase = Phase.CHOOSING
	return false


func is_game_over() -> bool:
	return phase == Phase.GAME_OVER


func ranking() -> Array[int]:
	var order: Array[int] = [0, 1, 2, 3]
	order.sort_custom(func(a: int, b: int) -> bool: return scores[a] > scores[b])
	return order


## Applies the current deal's score early (used by the results screen).
func apply_current_deal_score() -> void:
	if current_deal == null or deal_resolved:
		return
	for p in range(4):
		scores[p] += current_deal.scores[p]
	deal_resolved = true
