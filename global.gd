extends Node

signal game_over
signal game_won

const NUMS_COIN_TO_WIN = 5
var coins := 0
var ended := false

func lose() -> void:
	if ended: return
	ended = true
	game_over.emit()

func win() -> void:
	if ended: return
	ended = true
	game_won.emit()
