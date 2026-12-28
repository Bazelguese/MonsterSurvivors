class_name AttackEffectsConfig
extends Resource
## Come si vedono colpi e tecniche: effetti in pixel art già disegnati dal
## forno (tools/vfx_bake.py), riprodotti e ricolorati dal gioco.
## I valori veri sono in data/config/attack_effects.tres.
## Tutti i tempi sono secondi di gioco: in Focus rallentano con il resto.

## Quanti effetti dello stesso tipo possono esistere insieme: la memoria si
## prepara una volta sola.
@export var pool_size: int = 0
## Quanto è forte la luce che gli effetti sommano attorno a sé (1 = normale).
@export_range(0.0, 3.0, 0.05) var brightness: float = 1.0
## Le scale di colori degli elementi.
@export var ramps: VfxRamps
## Sotto questa scala un effetto non rimpicciolisce più: i pixel
## diventerebbero più piccoli di quelli dello schermo.
@export_range(0.1, 1.0, 0.05) var min_scale: float = 0.5

@export_group("Fogli")
## Colpo a terra: attacchi base a cerchio.
@export var slam: VfxSheet
## Scoppio: tecniche di danno ad area, reazioni.
@export var blast: VfxSheet
## Spuntoni: variante per i cerchi; restano fuori se l'area dura.
@export var spikes: VfxSheet
## Area che brucia.
@export var flames: VfxSheet
## Gorgo.
@export var vortex: VfxSheet
## Scudo sul domatore.
@export var shield: VfxSheet
## Cura e potenziamenti sul domatore.
@export var heal: VfxSheet
## Esca dell'illusione.
@export var lure: VfxSheet
## Sbuffo di nebbia: se ne mettono tanti dentro il cono.
@export var mist: VfxSheet
## Ventata: attacchi a cono.
@export var sweep: VfxSheet
## Onde in fila: variante dei coni, per le respinte.
@export var waves: VfxSheet
## Getto: attacchi in linea, scie degli scatti, scosse a catena.
@export var beam: VfxSheet
## Colpo che va a segno, su un nemico o sul domatore.
@export var hit: VfxSheet
## Sbuffo di polvere sotto un mostro che corre, a ogni saltello.
@export var dust: VfxSheet
## Nemico mandato a terra: tonfo di polvere e stelline sulla testa.
@export var thud: VfxSheet
## Nemico eliminato: sparisce in uno sbuffo.
@export var poof: VfxSheet

@export_group("Libreria")
## Gli effetti fatti per una mossa precisa (stoccata, saetta, tagliola...).
## Si usano solo quando i dati di un mostro o di una tecnica ne indicano uno
## (campi vfx_sheet e base_attack_vfx_sheet): per usarne uno nuovo va aggiunto qui.
@export var library: Array[VfxSheet] = []
## Per ogni effetto della libreria, nella stessa posizione, la sua versione a
## volume vero (sistema VolumeEffects). Vuoto in quel posto = resta il foglio piatto.
@export var library_volumes: Array[VfxVolume] = []

@export_group("A volume")
## Gli effetti rifatti a volume vero (sistema VolumeEffects): se uno di questi
## campi è pieno, quell'effetto non usa più il suo foglio piatto ma viene
## passato al sistema a volume. Vuoto = resta il foglio di prima.
@export var slam_volume: VfxVolume
@export var blast_volume: VfxVolume
@export var hit_volume: VfxVolume
@export var dust_volume: VfxVolume
@export var thud_volume: VfxVolume
@export var poof_volume: VfxVolume
## Gli effetti che restano.
@export var flames_volume: VfxVolume
@export var spikes_volume: VfxVolume
## Tre spuntoni piccoli: per le file e i campi di rovi, dove se ne mettono tanti.
@export var spike_trio_volume: VfxVolume
@export var mist_volume: VfxVolume
@export var vortex_volume: VfxVolume
@export var shield_volume: VfxVolume
@export var heal_volume: VfxVolume
@export var lure_volume: VfxVolume
## Quelli lungo un cono o una linea: a terra resta il loro foglio piatto.
@export var sweep_volume: VfxVolume
@export var waves_volume: VfxVolume
@export var beam_volume: VfxVolume

@export_group("Gerarchia")
## Quanta forza hanno gli effetti degli attacchi base rispetto a quelli delle
## tecniche (1 = uguali). Sotto 1 i fogli si diradano a scacchi, partono meno
## cose che volano e fanno meno luce: partono di continuo e non devono
## coprire i mostri né gridare quanto una tecnica scelta in Focus.
@export_range(0.1, 1.0, 0.05) var base_attack_strength: float = 1.0

@export_group("Dettagli")
## Scatto: per quanto resta la scia dopo che il mostro è arrivato.
@export var dash_tail_seconds: float = 0.0
## Scatto senza una linea mirata (verso il domatore): larghezza della scia, in unità.
@export var dash_width: float = 0.0
## Raggio dello scudo e del potenziamento attorno al domatore, in unità.
@export var tamer_ring_radius: float = 0.0
## Riparo sul domatore: dopo quanti secondi, al posto degli scudetti del suo
## disegno, compare la cupola che resta finché regge.
@export var shield_after_seconds: float = 0.0
## Powder Keg (passo M20): quanto è grande la miccia accesa dove scoppierà,
## rispetto al raggio dello scoppio.
@export var fuse_flame_scale: float = 0.0
## Nebbia: quanti sbuffi dentro il cono.
@export var mist_puffs: int = 0
## Striscia che brucia: ogni fuoco copre questa quota della larghezza.
@export var strip_flame_scale: float = 1.0
## Striscia di spuntoni (scia di rovi): ogni ciuffo copre questa quota della
## larghezza, e fra un ciuffo e l'altro ci sono tante unità.
@export var strip_spike_scale: float = 1.0
@export var strip_spike_spacing: float = 1.0
## Un cerchio di spuntoni a terra più grande di field_spike_radius (Campo di
## rovi) si riempie di tanti spuntoni piccoli, di questo raggio, sparsi su
## tutto il cerchio; al massimo field_spike_max.
@export var field_spike_radius: float = 1.0
@export var field_spike_max: int = 1

@export_group("Colpi a segno")
## Grandezza della stella dell'impatto (1 = come è disegnata), e quella dei
## colpi sulla debolezza e sul domatore.
@export var hit_radius: float = 1.0
@export var hit_weak_radius: float = 1.0
## Colore dell'elemento più vicino a questo: quello dei colpi presi dal domatore.
@export var tamer_hit_color: Color = Color.WHITE

@export_group("Movimenti")
## Grandezza della polvere dei passi (1 = come è disegnata).
@export var dust_radius: float = 1.0
## Colore dell'elemento più vicino a questo: quello delle stelline di chi cade.
@export var dizzy_color: Color = Color.YELLOW

@export_group("Reazioni")
## Quanti scoppi di reazione al massimo per volta.
@export var reaction_bursts_max: int = 0
## Raggio dello scoppio delle reazioni senza area, in unità.
@export var reaction_min_radius: float = 0.0
## Scossa a catena: larghezza del lampo tra due nemici.
@export var chain_width: float = 0.0
## L'anello di una catena (il colpo che salta da un nemico al vicino) ha un
## disegno per elemento: per ogni tipo di chain_types, il foglio allo stesso
## posto in chain_sheets (deve stare nella libreria). Gli altri elementi usano
## il getto.
@export var chain_types: Array[TypeData] = []
@export var chain_sheets: Array[VfxSheet] = []

@export_group("Presagio")
## Doomlight: la fiamma che si accende su ognuno che aveva il presagio, e su quanti al
## massimo per volta (gli altri bruciano lo stesso).
@export var omen_sheet: VfxSheet
@export var omen_type: TypeData
@export var omen_flames_max: int = 0

@export_group("Patto")
## L'élite purificato (patto di reclutamento) sparisce in questa luce con le
## scintille, del colore dell'elemento più vicino a purify_color, su un
## cerchio di raggio purify_radius.
@export var purify_volume: VfxVolume
@export var purify_color: Color = Color(1.0, 0.9, 0.5)
@export var purify_radius: float = 1.0

@export_group("Fantasma della mira")
## Il fantasma: mentre si mira una tecnica in Focus, il suo effetto si ripete
## dentro l'area, mezzo trasparente. Quanto si vede (1 = tutto; sotto 1 i
## pixel cadono via a scacchi).
@export_range(0.05, 1.0, 0.05) var ghost_visibility: float = 0.5
## Pausa tra una ripetizione e l'altra, in secondi veri.
@export_range(0.0, 3.0, 0.05) var ghost_pause_seconds: float = 0.0
## Una ripetizione dura al massimo tanti secondi veri (per gli effetti che
## restano a lungo, come esche e scudi).
@export_range(0.2, 10.0, 0.05) var ghost_max_seconds: float = 1.5
## Temporale: quanti fulmini fa cadere al massimo il fantasma, e quanti
## secondi veri passano fra uno e l'altro.
@export var ghost_bolts: int = 5
@export var ghost_bolt_gap: float = 0.15
## Fantasma di una catena (Forked Lightning, Contagion): quanti salti si vedono al
## massimo, quanto sono lontani dal mostro (quota della portata di un salto), di
## quanti gradi gira ognuno, e quanto rientra uno sì e uno no.
@export var ghost_chain_jumps: int = 5
@export_range(0.1, 1.0, 0.05) var ghost_chain_reach: float = 0.6
@export_range(10.0, 90.0, 1.0, "degrees") var ghost_chain_turn: float = 50.0
@export_range(0.3, 1.0, 0.05) var ghost_chain_zigzag: float = 0.7

@export_group("Raffica")
## Durante la carica di un colpo della raffica il gioco è fermo e gli effetti
## già partiti restano congelati a metà: quelli entro tante unità dal mostro
## che sta per lanciare si nascondono, così il protagonista si vede (deciso da
## Davide il 2026-12-04). Finita la carica ricompaiono e finiscono. 0 = mai.
@export_range(0.0, 20.0, 0.1) var windup_clear_radius: float = 0.0
