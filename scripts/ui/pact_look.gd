class_name PactLook
extends RefCounted
## Cosa si sta guardando nel patto: lo dice la schermata (PactScreen) al regista (PactFilm), a ogni pagina e a ogni
## scelta guardata.

enum Page { PRICE, PASSIVE, LEAVE, MOVES }

var page: Page = Page.PRICE
## La creatura: il numero dell'élite battuto, la sua linea, i suoi colori e il suo nome.
var elite: int = -1
var line: MonsterData
var tones: EnamelTones = Enamel.CONFIG.off
var name: String = ""
## Quale scelta si guarda, quante sono, e il colore della sua luce.
var index: int = 0
var count: int = 0
var light: Color = Color.WHITE
## "Chi lasci": i numeri dei mostri, nell'ordine delle lame.
var monsters: PackedInt32Array = PackedInt32Array()
## Le mosse d'inizio: quella guardata.
var move: TechniqueData
