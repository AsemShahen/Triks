class_name TrixRules
extends RefCounted
## Rule set for the five-contract Trix game.
##
## Defaults follow the widely played (Jawaker / Pagat) rules:
##   King of Hearts : -75 to whoever takes K♥
##   Queens         : -25 per queen taken
##   Diamonds       : -10 per diamond taken
##   Eltoosh        : -15 per trick taken
##   Trix           : +200 / +150 / +100 / +50 by finishing order
## A full game is 4 kingdoms x 5 deals = 20 deals. The five contracts sum to
## zero per kingdom; a doubled card adds an extra penalty, as in the usual rules.

enum Contract { KING_OF_HEARTS, QUEENS, DIAMONDS, ELTOOSH, TRIX }

const ALL_CONTRACTS: Array[int] = [0, 1, 2, 3, 4]

const NAMES_AR: Dictionary = {
	Contract.KING_OF_HEARTS: "شيخ الكبة",
	Contract.QUEENS: "بنات",
	Contract.DIAMONDS: "ديناري",
	Contract.ELTOOSH: "لطوش",
	Contract.TRIX: "تركس",
}

const NAMES_EN: Dictionary = {
	Contract.KING_OF_HEARTS: "King of Hearts",
	Contract.QUEENS: "Queens",
	Contract.DIAMONDS: "Diamonds",
	Contract.ELTOOSH: "Eltoosh",
	Contract.TRIX: "Trix",
}

const DESCRIPTIONS_AR: Dictionary = {
	Contract.KING_OF_HEARTS: "تجنّب أخذ ملك الكبة",
	Contract.QUEENS: "تجنّب أخذ أي بنت",
	Contract.DIAMONDS: "تجنّب أخذ أوراق الديناري",
	Contract.ELTOOSH: "تجنّب أخذ أي أكلة",
	Contract.TRIX: "تخلّص من أوراقك أولاً",
}

const DESCRIPTIONS_EN: Dictionary = {
	Contract.KING_OF_HEARTS: "Avoid taking the King of Hearts",
	Contract.QUEENS: "Avoid taking any queen",
	Contract.DIAMONDS: "Avoid taking diamond cards",
	Contract.ELTOOSH: "Avoid taking any trick",
	Contract.TRIX: "Get rid of your cards first",
}

## Number of kingdoms in a session (each kingdom plays all five contracts).
var kingdoms := 4
## In King of Hearts you may not lead hearts while holding another suit.
var hearts_lead_restricted := true
## If you cannot follow suit you must discard a penalty card when you have one.
var must_discard_penalty := false
## Allow exposing K♥ / queens before the first lead (doubling).
var allow_doubling := true
## Redeal the Trix deal when a player holds four 2s (or three 2s + the 3).
var trix_redeal := false


static func is_trick_contract(contract: int) -> bool:
	return contract != Contract.TRIX


static func penalty_value(contract: int, card: int) -> int:
	match contract:
		Contract.KING_OF_HEARTS:
			return 75 if card == TrixCards.king_of_hearts() else 0
		Contract.QUEENS:
			return 25 if TrixCards.rank(card) == TrixCards.QUEEN else 0
		Contract.DIAMONDS:
			return 10 if TrixCards.suit(card) == TrixCards.DIAMONDS else 0
		_:
			return 0


static func trick_penalty(contract: int) -> int:
	return 15 if contract == Contract.ELTOOSH else 0


static func name_ar(contract: int) -> String:
	return NAMES_AR.get(contract, "?")


static func description_ar(contract: int) -> String:
	return DESCRIPTIONS_AR.get(contract, "")


func copy() -> TrixRules:
	var r := TrixRules.new()
	r.kingdoms = kingdoms
	r.hearts_lead_restricted = hearts_lead_restricted
	r.must_discard_penalty = must_discard_penalty
	r.allow_doubling = allow_doubling
	r.trix_redeal = trix_redeal
	return r
