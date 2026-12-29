class_name FruitConfig
extends Resource
## I numeri comuni dei frutti dell'attacco base (data/config/fruits.tres, scritto da
## tools/fruits.py): l'elenco dei frutti, i colpi in volo, acini, chiodi e raggi.

@export var fruits: Array[FruitData] = []
## Quanti colpi possono essere in volo insieme.
@export var pool_size: int = 256
## Un colpo chiede all'orda chi tocca ogni tanta strada, mai più fitto di così.
@export var smallest_step: float = 0.35
## Con più di crowd colpi in volo i nuovi chiedono più di rado (crowd_step volte), e oltre copies_most
## una copia non parte: i colpi veri sì.
@export var crowd: int = 70
@export var crowd_step: float = 1.7
## Pezzi di nastro che un raggio disegna al massimo: oltre, i pezzi si allungano.
@export var ribbon_most: int = 500
@export var copies_most: int = 140
## Quanti colpi al secondo può fare un mostro, copie comprese: oltre, attacca più di rado.
@export var strikes_most: float = 24.0
## Quanto fanno agli élite i colpi in più (il colpo originale fa sempre tutto).
@export var copy_elite_share: float = 0.35
## Quanto può ingrandirsi un colpo, tutti i frutti insieme. Il danno no: quello cresce lo stesso.
@export var size_most: float = 4.0
## Onde in più: ognuna parte dopo, ed è più larga.
@export var wave_gap_seconds: float = 0.18
@export var wave_growth: float = 1.35
## Con più onde di così stanno più fitte: l'ultima non parte mai più tardi, né è più larga, della
## numero wave_most.
@export var wave_most: float = 3.0
## Il morso più largo che c'è, in gradi.
@export var widest_cone: float = 300.0
@export_group("Disposizione")
## Onde a ventaglio o una per lato: quanto lontano dal mostro nascono, e quanto più aperte.
@export var wave_aside: float = 1.2
@export var wave_fan: float = 3.0
## Due colpi legati: quanti passi stanno di lato, quanto è largo il picciolo, quanto si vede sul posto.
@export var stem_sheet: VfxSheet
@export var stem_lane: float = 0.9
@export var stem_width: float = 0.3
@export var stem_seconds: float = 0.25
@export_group("Ritmo")
## In quanto si carica del tutto chi aspetta, e dopo quanto fermo chi va sempre più svelto ricomincia.
@export var wait_seconds: float = 3.0
@export var rush_rest: float = 1.5
## Chi colpisce di continuo (una scia, un raggio) cresce di meno per ogni nemico toccato.
@export var steady_touch: float = 0.25
@export_group("Strade")
## Chi insegue: guarda tanto avanti (le copie anche di lato), e vede chi sta entro tanto da lì.
@export var seek_ahead: float = 3.0
@export var seek_aside: float = 1.5
@export var seek_sight: float = 4.0
## Con tanti colpi in volo (crowd) chi insegue guarda dove andare solo ogni tante unità.
@export var seek_every: float = 1.0
## Chi rimbalza e non trova nessun altro torna indietro storto di tanto (radianti).
@export var bounce_slant: float = 0.6
## In guardia: a chi si avvicina tanto al domatore scattano addosso, uno ogni guard_gap secondi.
## Intanto sono più piccoli e più bassi.
@export var guard_range: float = 4.0
@export var guard_gap: float = 0.12
@export var guard_scale: float = 0.6
## Un picciolo più lungo di così si spezza.
@export var stem_longest: float = 6.0
@export_group("Fantasmi e compagni")
## Quanto dopo il fantasma ripete il gesto.
@export var ghost_seconds: float = 0.6
@export_group("Chi è toccato")
## Un frutto non ferma due volte lo stesso nemico (confuso, terrorizzato, stordito, inchiodato: contano
## insieme) prima di tanti secondi, né lo spinge di nuovo prima di tanti.
@export var hold_rest: float = 6.0
@export var shove_rest: float = 0.5
## Scoppi e fulmini partono al più da tanti nemici ad attacco; un fulmine arriva fin qui.
@export var bursts_most: int = 6
@export var bolt_range: float = 4.0
## Il danno che avanza cerca un vicino fin qui.
@export var spill_range: float = 4.0
@export_group("Semi e succhi")
## Quanto aspetta un seme; ogni quanto morde una bocca, e quante volte; quante cose attaccate ai nemici
## in tutto.
@export var seed_seconds: float = 2.0
@export var bite_seconds: float = 0.5
@export var bites: int = 4
@export var clings_most: int = 40
@export_group("Muretti")
@export var wall_thickness: float = 0.5
@export var walls_most: int = 3
@export_group("Dal cielo")
## Quanto ci mette a cadere, da che altezza, e quanto l'ombra (o la colonna di un raggio) corre dietro
## a chi si sposta, in unità al secondo.
@export var drop_seconds: float = 0.5
@export var drop_height: float = 8.0
@export var drop_follow: float = 3.0
## Una colonna di luce segue il suo gruppo finché non si sposta più di tanto; per andare da un altro
## aspetta tanti secondi.
@export var column_near: float = 2.0
@export var column_stay: float = 1.5
## Il più stretto che può essere dove cade, e quanto lontano cadono le copie.
@export var drop_least: float = 0.7
@export var drop_spread: float = 1.6
## La scia di chi cade, il tonfo, la colonna di luce.
@export var drop_sheet: VfxSheet
@export var thud_sheet: VfxSheet
@export var column_sheet: VfxSheet
@export_group("A caso")
## Un raggio cambia frutto ogni tanti secondi, non a ogni scatto; e così la forma, se prende quella
## dei compagni.
@export var surprise_seconds: float = 2.0
@export_group("Acini")
## Apertura del ventaglio, in gradi, e quanta strada fanno rispetto al colpo intero.
@export var pip_fan: float = 100.0
@export var pip_reach: float = 0.6
## Le onde piccole: quanto lontano dal punto toccato nascono.
@export var pip_spread: float = 0.9
@export_group("Chiodi")
@export var nail_sheet: VfxSheet
@export var nail_radius: float = 0.45
@export var nail_seconds: float = 4.0
@export var nail_tick: float = 0.5
@export var nails_max: int = 60
## Quanti ne lascia un'onda, sul bordo.
@export var nails_per_wave: int = 3
@export_group("Cosa si vede di chi tocca")
@export var blast_sheet: VfxSheet
@export var seed_sheet: VfxSheet
@export var mouth_sheet: VfxSheet
@export var spill_sheet: VfxSheet
## Quanto stanno in alto seme e bocca sul nemico, e quanto resta la striscia del danno che passa.
@export var cling_height: float = 0.7
@export var spill_seconds: float = 0.2
@export_group("Raggi")
@export var beam_tick: float = 0.25
## Ogni quanto un raggio si divide, e ogni quanto lascia un chiodo in punta.
@export var beam_split_seconds: float = 0.5
@export var beam_nail_seconds: float = 1.0
## Due raggi affiancati: quanto spazio fra uno e l'altro.
@export var beam_gap: float = 0.25
## Quanto è più grande un raggio con una strada matura.
@export var beam_ripe_road: float = 1.4
## Un raggio che insegue o che rimbalza: da quanti nemici passa, e quanto è lungo ogni tratto dopo il
## primo (rispetto alla lunghezza del raggio).
@export var beam_foes: int = 4
@export var beam_hop: float = 0.8
@export_group("Disegno")
## Tutti i fogli dei colpi in volo.
@export var sheets: Array[VfxSheet] = []
## Quanti disegni di uno stesso foglio si vedono insieme (un raggio ne vuole uno a tratto).
@export var drawn_max: int = 1024
@export var ramps: VfxRamps
@export var brightness: float = 1.0
## Altezza da terra dei colpi in piedi.
@export var flight_height: float = 0.6

