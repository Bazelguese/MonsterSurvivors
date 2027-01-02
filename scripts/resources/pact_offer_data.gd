class_name PactOfferData
extends Resource
## Un'offerta del patto di reclutamento: il prezzo che il domatore paga per
## strappare alla corruzione un élite sconfitto. Un file per offerta in
## data/pact/; l'elenco da cui si pesca è in data/config/pact.tres.
## Il costo lo applica il passo P4 del patto: qui ci sono solo i dati.

## Che cosa costa l'offerta (il numero è "amount").
enum Effect {
	## Il domatore cede questa quota degli HP massimi per il resto della run (0.2 = 20%).
	MAX_HP_SHARE,
	## Si rinuncia a tante prossime scelte di level-up.
	SKIP_LEVEL_UP,
	## Nessun costo, ma il reclutato entra a questo livello (invece di quello
	## del mostro che sostituisce).
	RECRUIT_LEVEL,
	## Il Focus massimo scende di tanto.
	FOCUS_MAX,
	## Un altro mostro della squadra perde tanti livelli.
	OTHER_MONSTER_LEVELS,
	## La carica dell'All-Out torna a zero (amount non conta).
	ALL_OUT_RESET,
}

## Il nome dell'offerta, in cima alla carta.
@export var display_name: String = ""
## Il costo, detto al giocatore.
@export_multiline var cost_text: String = ""
@export var effect: Effect = Effect.MAX_HP_SHARE
## Il numero del costo (vedi Effect).
@export var amount: float = 0.0
## Il colore di quello che si cede: la lama, e la luce ai piedi del domatore.
@export var light: Color = Color(0.5, 0.62, 0.78)
