class_name PrizeLook
extends RefCounted
## Cosa si sta guardando mentre si prende un premio: lo dice la schermata (ZonesPrizeScreen) al regista (PrizeFilm), a
## ogni pagina e a ogni scelta guardata.

enum Page { WHO, MOVES, PLACE }

var page: Page = Page.WHO
## Dov'è la colonna di luce, e il suo colore.
var at: Vector2 = Vector2.INF
var tint: Color = Color.WHITE
## Quale scelta si guarda, e quante sono.
var index: int = 0
var count: int = 1
## Chi viene avanti (il suo numero in squadra; -1 = nessuno), e se si può scegliere.
var monster: int = -1
var can: bool = true
var line: MonsterData
var stage: int = 0
## Lo stadio a cui si vede dentro la luce (-1 = niente), e le mosse che lì fa.
var ghost_stage: int = -1
var gestures: Array[TechniqueData] = []
## Pagina MOVES: la mossa che prova. Pagina PLACE: il posto è in campo.
var move: TechniqueData
var in_field: bool = false
