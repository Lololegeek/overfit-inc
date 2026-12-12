class_name LeaderboardEntry
extends RefCounted
## Une ligne de classement : qui, avec quel modèle, quel score.

var company_name: String
var model_name: String
var score: float
var is_player: bool


func _init(company: String, model: String, value: float, player: bool = false) -> void:
	company_name = company
	model_name = model
	score = value
	is_player = player


static func sort_descending(entries: Array[LeaderboardEntry]) -> void:
	entries.sort_custom(func(a: LeaderboardEntry, b: LeaderboardEntry) -> bool: return a.score > b.score)
