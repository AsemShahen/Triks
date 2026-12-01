class_name TrixCards
extends RefCounted
## Card model.
##
## A card is stored as a single int: `suit * 13 + rank`.
## rank: 0 = 2, 1 = 3, ... 8 = 10, 9 = J, 10 = Q, 11 = K, 12 = A.
## suit: 0 = spades, 1 = hearts, 2 = diamonds, 3 = clubs.

const SPADES := 0
const HEARTS := 1
const DIAMONDS := 2
const CLUBS := 3

const TWO := 0
const THREE := 1
const JACK := 9
const QUEEN := 10
const KING := 11
const ACE := 12

const RANK_NAMES: Array[String] = ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]
const SUIT_SYMBOLS: Array[String] = ["♠", "♥", "♦", "♣"]
const SUIT_NAMES_AR: Array[String] = ["بستوني", "كبة", "ديناري", "سباتي"]
const SUIT_NAMES_EN: Array[String] = ["Spades", "Hearts", "Diamonds", "Clubs"]


static func make(suit: int, rank: int) -> int:
	return suit * 13 + rank


static func suit(card: int) -> int:
	return card / 13


static func rank(card: int) -> int:
	return card % 13


static func is_red(card: int) -> bool:
	var s := suit(card)
	return s == HEARTS or s == DIAMONDS


static func name_of(card: int) -> String:
	return RANK_NAMES[rank(card)] + SUIT_SYMBOLS[suit(card)]


static func name_ar(card: int) -> String:
	return RANK_NAMES[rank(card)] + " " + SUIT_NAMES_AR[suit(card)]


static func full_deck() -> Array[int]:
	var deck: Array[int] = []
	deck.resize(52)
	for c in range(52):
		deck[c] = c
	return deck


static func king_of_hearts() -> int:
	return make(HEARTS, KING)


static func seven_of_hearts() -> int:
	return make(HEARTS, 5)
