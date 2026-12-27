class_name EnemyStatesConfig
extends Resource
## Numeri degli stati dei nemici che non dipendono dal colpo che li porta.
## I valori veri sono in data/config/enemy_states.tres.
## (Quanto dura e quanto è forte lo stato che lascia una mossa lo dicono la
## mossa o il suo elemento: TechniqueData.fill_states, TypeData.state_seconds.)

@export_group("Bruciatura che cresce")
## Ogni nuova tecnica di Fuoco su chi brucia già fa crescere la bruciatura di
## un passo: il danno al secondo sale di burn_growth volte quello del colpo
## (0.5 = +50%) e la durata di burn_growth_seconds secondi di gioco in più.
@export var burn_growth: float = 0.0
@export var burn_growth_seconds: float = 0.0
## Quanti passi al massimo (poi resta com'è, ma si rinnova).
@export var burn_max_steps: int = 0

@export_group("Confuso")
## Fin dove (unità) un nemico confuso cerca qualcuno da colpire: il nemico più
## vicino entro questo raggio, o il domatore se è più vicino.
@export var confused_search_radius: float = 0.0
## Quanto vicino (unità, oltre al contatto fra i due) deve arrivare a un altro
## nemico per colpirlo.
@export var confused_reach: float = 0.0

@export_group("Élite")
## Sugli élite tutto quello che non è danno vale questa parte (DESIGN.md,
## "Regole uguali per tutte le mosse"): spinte e trascinamenti di strada, blocchi,
## paura e inganni di tempo, rallentamenti e indebolimenti di forza. Danno, e
## quello che fa fare più danno (armatura rotta, corrotto, bruciatura, carico), intero.
@export_range(0.0, 1.0, 0.05) var elite_effect_share: float = 1.0
## Quanto vale una cosa la seconda volta (la seconda reazione sul segno di Ripple...).
@export_range(0.0, 1.0, 0.05) var second_time_share: float = 0.5

@export_group("Carico")
## La scarica del carico: danno (senza elemento) a lui e a chi gli sta entro
## charge_radius. Non fa scattare gli altri carichi.
@export var charge_damage: float = 0.0
@export var charge_radius: float = 0.0

@export_group("Corrotto")
## Finché è corrotto, il nemico prende più danno da tutta la squadra
## (0.25 = +25%) ...
@export var corrupted_damage_taken_bonus: float = 0.0
## ... e fa più danno al domatore (0.25 = +25%).
@export var corrupted_damage_dealt_bonus: float = 0.0

@export_group("Terrore")
## Velocità con cui scappa un nemico terrorizzato, rispetto alla sua (1 = la stessa).
@export var terror_speed_multiplier: float = 1.0

@export_group("All'amo")
## All'amo (l'esca della tartaruga, passo M15): chi è tirato dalla Luce esca
## resta all'amo finché la luce lo tira e per tanti secondi di gioco dopo.
## (Quanto resta all'amo chi è preso da Bear Trap lo dice la mossa:
## TechniqueData.hook_seconds.)
@export var lure_hook_seconds: float = 0.0
## Il colore della sua tessera sotto i piedi (gli altri stati hanno quello
## dell'elemento: all'amo non è lo stato di un elemento).
@export var hooked_color: Color = Color.WHITE

@export_group("Affinità")
## Quanto durano di più, al massimo, le reazioni di due mostri con tanta
## Affinità (quello che ferisce invece non ha limite: DESIGN.md, "Affinità").
@export var reaction_time_max: float = 2.0
