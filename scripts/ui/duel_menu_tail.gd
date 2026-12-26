class_name DuelMenuTail
extends DuelHudPart
## La coda del ventaglio (docs/PIANO_INTERVENTI.md, sezione 6): una pennellata
## del colore del mostro che parte da sotto i suoi piedi e arriva alla voce col
## cursore. Sta sotto nome, ventaglio e squadra. Non ha scritte.

## Il ventaglio a cui arriva.
var fan: DuelFan

var _told: Array = []


func _live(_delta: float) -> void:
	# La camera ondeggia e i piedi si spostano di poco: si ridisegna solo se serve.
	var now: Array = fan.tails() if fan != null else []
	if now != _told:
		_told = now
		queue_redraw()


func _paint() -> void:
	for tail: Array in _told:
		DuelEdgeBrush.tail(self, tail[0], tail[1], config.tail_width, tail[2], INK, tail[3], config.tail_bend)
