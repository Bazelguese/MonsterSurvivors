extends Node3D
## Vetrina e prova dei mostri con lo scheletro: un mostro di oggi e lo stesso con lo scheletro, uno accanto
## all'altro nella radura del duello. A sinistra il disegno intero, mosso coi conti veri del gioco
## (DuelFigure nel duello; quando si sposta, il saltello o il galleggiamento della partita). A
## destra le ossa.
## Tasti: frecce destra e sinistra (o Tab) il mostro dopo e quello prima, su e giu' la linea; i numeri i movimenti (uno per momento: ROLES; chi non ce l'ha lo salta); O le ossa, T tempo lento, F da vicino o come nella partita, G il giro da solo.
## Gli umori: V stanco, B paura, N pronto, J esulta, K trionfa, L trasale.
## Opzioni dopo "--": --trace=<cartella> scrive dove sta ogni osso (per tools/rig_feel.py); --frames=N quante pose per foglio; --who=N il mostro (l'ordine e' quello di CAST, tre stadi per linea nel secondo giro) o il nome del suo scheletro (--who=falena_3); --tour il giro da
## solo (da registrare; --from=N --to=M solo un pezzo; --short il giro corto; --review quello per giudicare, da vicino e da solo; --moods solo gli umori); --check controlla e si chiude;
## --sheet=<cartella> i fotogrammi di ogni movimento (--clip=<momento> uno solo; --bones le ossa;
## --plain sfondo verde e niente luci, per cercare i buchi; --big sei pose grandi invece di dodici).

enum Move { STAND, GO, HIT, HURT, RUN, LEAP, CAST, PLACE, CALL, HELP, DODGE, HOP, FALL, TIRED, SCARED, READY, JOY, TRIUMPH, FLINCH }

const STAGE: DuelStageConfig = preload("res://data/config/duel_stage.tres")
const ANIM: SpriteAnimConfig = preload("res://data/config/sprite_anim.tres")
## I mostri della prova. pace = quanto corre il passo visto da vicino; tall = quanto e' alto nella partita.
const CAST: Array[Dictionary] = [
	{"name": "Scintillo", "rig": "furetto_1", "picture": "furetto_mascherato_1", "pace": 1.35, "tall": 1.1},
	{"name": "Mascardo", "rig": "furetto_2", "picture": "furetto_mascherato_2", "pace": 1.35, "tall": 1.6},
	{"name": "Fioretto", "rig": "furetto_3", "picture": "furetto_mascherato_3", "pace": 1.2, "tall": 2.2},
	{"name": "Scavino", "rig": "talpa_geode_2", "picture": "talpa_geode_2", "pace": 1.1, "tall": 1.6},
	{"name": "Ciclomeda", "rig": "medusa_ciclope_3", "picture": "medusa_ciclope_3", "pace": 1.0, "tall": 2.2},
	{"name": "Germolo", "rig": "lumaca_felce_1", "picture": "lumaca_felce_1", "pace": 1.1, "tall": 1.1},
	{"name": "Ciottolo", "rig": "talpa_geode_1", "picture": "talpa_geode_1", "pace": 1.1, "tall": 1.1},
	{"name": "Drusore", "rig": "talpa_geode_3", "picture": "talpa_geode_3", "pace": 1.0, "tall": 2.2},
	{"name": "Ferruga", "rig": "tartaruga_1", "picture": "tartaruga_cyborg_1", "pace": 1.1, "tall": 1.1},
	{"name": "Elmuga", "rig": "tartaruga_2", "picture": "tartaruga_cyborg_2", "pace": 1.1, "tall": 1.6},
	{"name": "Fortezzuga", "rig": "tartaruga_3", "picture": "tartaruga_cyborg_3", "pace": 1.0, "tall": 2.2},
	{"name": "Demonasso", "rig": "tasso_1", "picture": "tasso_occhi_1", "pace": 1.2, "tall": 1.1},
	{"name": "Tessonasso", "rig": "tasso_2", "picture": "tasso_occhi_2", "pace": 1.1, "tall": 1.6},
	{"name": "Rampasso", "rig": "tasso_3", "picture": "tasso_occhi_3", "pace": 1.0, "tall": 2.2},
	{"name": "Gocciolo", "rig": "medusa_ciclope_1", "picture": "medusa_ciclope_1", "pace": 1.1, "tall": 1.1},
	{"name": "Efirella", "rig": "medusa_ciclope_2", "picture": "medusa_ciclope_2", "pace": 1.0, "tall": 1.6},
	{"name": "Piumetea", "rig": "colibri_vortice_1", "picture": "colibri_vortice_1", "pace": 1.1, "tall": 1.1},
	{"name": "Spillino", "rig": "colibri_vortice_2", "picture": "colibri_vortice_2", "pace": 1.0, "tall": 1.6},
	{"name": "Tifoclo", "rig": "colibri_vortice_3", "picture": "colibri_vortice_3", "pace": 1.0, "tall": 2.2},
	{"name": "Uncinella", "rig": "lumaca_felce_2", "picture": "lumaca_felce_2", "pace": 1.1, "tall": 1.6},
	{"name": "Selvalla", "rig": "lumaca_felce_3", "picture": "lumaca_felce_3", "pace": 1.0, "tall": 2.2},
	{"name": "Voltino", "rig": "lemure_1", "picture": "lemure_1", "pace": 1.0, "tall": 1.1},
	{"name": "Ampero", "rig": "lemure_2", "picture": "lemure_2", "pace": 1.0, "tall": 1.6},
	{"name": "Lampuro", "rig": "lemure_3", "picture": "lemure_3", "pace": 1.0, "tall": 2.2},
	# Il secondo giro: le linee a due elementi (non sono ancora nel gioco).
	{"name": "Lumarva", "rig": "falena_1", "picture": "falena_1", "pace": 1.1, "tall": 1.1},
	{"name": "Crisalume", "rig": "falena_2", "picture": "falena_2", "pace": 1.0, "tall": 1.6},
	{"name": "Nefalena", "rig": "falena_3", "picture": "falena_3", "pace": 1.0, "tall": 2.2},
	{"name": "Bracolo", "rig": "scarabeo_1", "picture": "scarabeo_1", "pace": 1.0, "tall": 1.1},
	{"name": "Fornacio", "rig": "scarabeo_2", "picture": "scarabeo_2", "pace": 1.0, "tall": 1.6},
	{"name": "Gigliofuso", "rig": "scarabeo_3", "picture": "scarabeo_3", "pace": 1.0, "tall": 2.2},
	{"name": "Bobinotto", "rig": "barracuda_1", "picture": "barracuda_1", "pace": 1.0, "tall": 1.1},
	{"name": "Silurago", "rig": "barracuda_2", "picture": "barracuda_2", "pace": 1.0, "tall": 1.6},
	{"name": "Rotaiodonte", "rig": "barracuda_3", "picture": "barracuda_3", "pace": 1.0, "tall": 2.2},
	{"name": "Scolpino", "rig": "sfinge_1", "picture": "sfinge_1", "pace": 1.1, "tall": 1.1},
	{"name": "Arenigma", "rig": "sfinge_2", "picture": "sfinge_2", "pace": 1.1, "tall": 1.6},
	{"name": "Erosfinge", "rig": "sfinge_3", "picture": "sfinge_3", "pace": 1.0, "tall": 2.2},
	{"name": "Corteccino", "rig": "coniglio_1", "picture": "coniglio_1", "pace": 1.2, "tall": 1.0},
	{"name": "Ghignello", "rig": "coniglio_2", "picture": "coniglio_2", "pace": 1.0, "tall": 1.7},
	{"name": "Ghignaspina", "rig": "coniglio_3", "picture": "coniglio_3", "pace": 0.95, "tall": 2.2},
	{"name": "Gemmaleo", "rig": "leone_1", "picture": "leone_1", "pace": 1.2, "tall": 1.0},
	{"name": "Soffileo", "rig": "leone_2", "picture": "leone_2", "pace": 1.1, "tall": 1.6},
	{"name": "Tarassaleone", "rig": "leone_3", "picture": "leone_3", "pace": 1.0, "tall": 2.1},
	{"name": "Lombrillo", "rig": "lombrico_1", "picture": "lombrico_1", "pace": 1.0, "tall": 1.0},
	{"name": "Vetrolombro", "rig": "lombrico_2", "picture": "lombrico_2", "pace": 1.0, "tall": 1.6},
	{"name": "Folgoverme", "rig": "lombrico_3", "picture": "lombrico_3", "pace": 0.9, "tall": 2.2},
	{"name": "Martellotto", "rig": "squalo_1", "picture": "squalo_1", "pace": 1.1, "tall": 1.1},
	{"name": "Turbomaglio", "rig": "squalo_2", "picture": "squalo_2", "pace": 1.1, "tall": 1.6},
	{"name": "Incudone", "rig": "squalo_3", "picture": "squalo_3", "pace": 1.0, "tall": 2.1},
	# Il terzo giro: le linee che prendono il secondo elemento evolvendo.
	{"name": "Batuffoco", "rig": "agnello_1", "picture": "agnello_1", "pace": 1.2, "tall": 1.0},
	{"name": "Falovello", "rig": "agnello_2", "picture": "agnello_2", "pace": 1.1, "tall": 1.6},
	{"name": "Pomicorno", "rig": "agnello_3", "picture": "agnello_3", "pace": 1.0, "tall": 2.1},
	{"name": "Sassorpio", "rig": "scorpione_1", "picture": "scorpione_1", "pace": 1.0, "tall": 1.0},
	{"name": "Magnetorpio", "rig": "scorpione_2", "picture": "scorpione_2", "pace": 1.0, "tall": 1.6},
	{"name": "Scavatorpio", "rig": "scorpione_3", "picture": "scorpione_3", "pace": 0.95, "tall": 2.2},
	{"name": "Pipiferro", "rig": "pipistrello_1", "picture": "pipistrello_1", "pace": 1.1, "tall": 0.9},
	{"name": "Aquilaccio", "rig": "pipistrello_2", "picture": "pipistrello_2", "pace": 1.0, "tall": 1.9},
	{"name": "Facciala", "rig": "pipistrello_3", "picture": "pipistrello_3", "pace": 1.0, "tall": 2.3},
	{"name": "Rosetto", "rig": "axolotl_1", "picture": "axolotl_1", "pace": 1.1, "tall": 1.0},
	{"name": "Branchiolo", "rig": "axolotl_2", "picture": "axolotl_2", "pace": 1.0, "tall": 1.6},
	{"name": "Eternotl", "rig": "axolotl_3", "picture": "axolotl_3", "pace": 1.0, "tall": 2.2},
	{"name": "Galoppino", "rig": "cavalluccio_1", "picture": "cavalluccio_1", "pace": 1.1, "tall": 1.1},
	{"name": "Frondimare", "rig": "cavalluccio_2", "picture": "cavalluccio_2", "pace": 1.1, "tall": 1.6},
	{"name": "Algiardino", "rig": "cavalluccio_3", "picture": "cavalluccio_3", "pace": 1.0, "tall": 2.2},
	{"name": "Muschietto", "rig": "cervo_1", "picture": "cervo_1", "pace": 1.1, "tall": 1.1},
	{"name": "Cervolto", "rig": "cervo_2", "picture": "cervo_2", "pace": 1.1, "tall": 1.6},
	{"name": "Ramofolgore", "rig": "cervo_3", "picture": "cervo_3", "pace": 1.0, "tall": 2.2},
	{"name": "Scossetto", "rig": "scoiattolo_1", "picture": "scoiattolo_1", "pace": 1.1, "tall": 1.1},
	{"name": "Planello", "rig": "scoiattolo_2", "picture": "scoiattolo_2", "pace": 1.1, "tall": 1.6},
	{"name": "Cumulone", "rig": "scoiattolo_3", "picture": "scoiattolo_3", "pace": 1.0, "tall": 2.2},
	{"name": "Collarino", "rig": "clamidosauro_1", "picture": "clamidosauro_1", "pace": 1.1, "tall": 1.1},
	{"name": "Sventolo", "rig": "clamidosauro_2", "picture": "clamidosauro_2", "pace": 1.1, "tall": 1.6},
	{"name": "Solecorsa", "rig": "clamidosauro_3", "picture": "clamidosauro_3", "pace": 1.0, "tall": 2.2},
	{"name": "Pesce palla 1", "rig": "pescepalla_1", "picture": "pescepalla_1", "pace": 1.1, "tall": 1.1},
	{"name": "Pesce palla 2", "rig": "pescepalla_2", "picture": "pescepalla_2", "pace": 1.1, "tall": 1.6},
	{"name": "Pesce palla 3", "rig": "pescepalla_3", "picture": "pescepalla_3", "pace": 1.0, "tall": 2.2},
	{"name": "Upupa 1", "rig": "upupa_1", "picture": "upupa_1", "pace": 1.1, "tall": 1.1},
	{"name": "Upupa 2", "rig": "upupa_2", "picture": "upupa_2", "pace": 1.1, "tall": 1.6},
	{"name": "Upupa 3", "rig": "upupa_3", "picture": "upupa_3", "pace": 1.0, "tall": 2.2},
	{"name": "Formica 1", "rig": "formica_1", "picture": "formica_1", "pace": 1.1, "tall": 1.1},
	{"name": "Formica 2", "rig": "formica_2", "picture": "formica_2", "pace": 1.1, "tall": 1.6},
	{"name": "Formica 3", "rig": "formica_3", "picture": "formica_3", "pace": 1.0, "tall": 2.2},
	{"name": "Elefante 1", "rig": "elefante_1", "picture": "elefante_1", "pace": 1.1, "tall": 1.1},
	{"name": "Elefante 2", "rig": "elefante_2", "picture": "elefante_2", "pace": 1.1, "tall": 1.6},
	{"name": "Elefante 3", "rig": "elefante_3", "picture": "elefante_3", "pace": 1.0, "tall": 2.2},
	{"name": "Martin pescatore 1", "rig": "martin_1", "picture": "martin_1", "pace": 1.1, "tall": 1.1},
	{"name": "Martin pescatore 2", "rig": "martin_2", "picture": "martin_2", "pace": 1.1, "tall": 1.6},
	{"name": "Martin pescatore 3", "rig": "martin_3", "picture": "martin_3", "pace": 1.0, "tall": 2.2},
	{"name": "Cuculo 1", "rig": "cuculo_1", "picture": "cuculo_1", "pace": 1.1, "tall": 1.1},
	{"name": "Cuculo 2", "rig": "cuculo_2", "picture": "cuculo_2", "pace": 1.1, "tall": 1.6},
	{"name": "Cuculo 3", "rig": "cuculo_3", "picture": "cuculo_3", "pace": 1.0, "tall": 2.2},
	{"name": "Lucciola 1", "rig": "lucciola_1", "picture": "lucciola_1", "pace": 1.1, "tall": 1.1},
	{"name": "Lucciola 2", "rig": "lucciola_2", "picture": "lucciola_2", "pace": 1.1, "tall": 1.6},
	{"name": "Lucciola 3", "rig": "lucciola_3", "picture": "lucciola_3", "pace": 1.0, "tall": 2.2},
	{"name": "Istrice 1", "rig": "istrice_1", "picture": "istrice_1", "pace": 1.1, "tall": 1.1},
	{"name": "Istrice 2", "rig": "istrice_2", "picture": "istrice_2", "pace": 1.1, "tall": 1.6},
	{"name": "Istrice 3", "rig": "istrice_3", "picture": "istrice_3", "pace": 1.0, "tall": 2.2},
	{"name": "Ghepardo 1", "rig": "ghepardo_1", "picture": "ghepardo_1", "pace": 1.1, "tall": 1.1},
	{"name": "Ghepardo 2", "rig": "ghepardo_2", "picture": "ghepardo_2", "pace": 1.1, "tall": 1.6},
	{"name": "Ghepardo 3", "rig": "ghepardo_3", "picture": "ghepardo_3", "pace": 1.0, "tall": 2.2},
	{"name": "Bruco 1", "rig": "bruco_1", "picture": "bruco_1", "pace": 1.1, "tall": 1.1},
	{"name": "Bruco 2", "rig": "bruco_2", "picture": "bruco_2", "pace": 1.1, "tall": 1.6},
	{"name": "Bruco 3", "rig": "bruco_3", "picture": "bruco_3", "pace": 1.0, "tall": 2.2},
	{"name": "Rana 1", "rig": "rana_1", "picture": "rana_1", "pace": 1.1, "tall": 1.1},
	{"name": "Rana 2", "rig": "rana_2", "picture": "rana_2", "pace": 1.1, "tall": 1.6},
	{"name": "Rana 3", "rig": "rana_3", "picture": "rana_3", "pace": 1.0, "tall": 2.2},
	{"name": "Casuario 1", "rig": "casuario_1", "picture": "casuario_1", "pace": 1.1, "tall": 1.1},
	{"name": "Casuario 2", "rig": "casuario_2", "picture": "casuario_2", "pace": 1.1, "tall": 1.6},
	{"name": "Casuario 3", "rig": "casuario_3", "picture": "casuario_3", "pace": 1.0, "tall": 2.2},
	{"name": "Grillo 1", "rig": "grillo_1", "picture": "grillo_1", "pace": 1.1, "tall": 1.1},
	{"name": "Grillo 2", "rig": "grillo_2", "picture": "grillo_2", "pace": 1.1, "tall": 1.6},
	{"name": "Grillo 3", "rig": "grillo_3", "picture": "grillo_3", "pace": 1.0, "tall": 2.2},
	{"name": "Gipeto 1", "rig": "gipeto_1", "picture": "gipeto_1", "pace": 1.1, "tall": 1.1},
	{"name": "Gipeto 2", "rig": "gipeto_2", "picture": "gipeto_2", "pace": 1.1, "tall": 1.6},
	{"name": "Gipeto 3", "rig": "gipeto_3", "picture": "gipeto_3", "pace": 1.0, "tall": 2.2},
	{"name": "Canocchia 1", "rig": "canocchia_1", "picture": "canocchia_1", "pace": 1.1, "tall": 1.1},
	{"name": "Canocchia 2", "rig": "canocchia_2", "picture": "canocchia_2", "pace": 1.1, "tall": 1.6},
	{"name": "Canocchia 3", "rig": "canocchia_3", "picture": "canocchia_3", "pace": 1.0, "tall": 2.2},
	{"name": "Diavolo spinoso 1", "rig": "diavolo_1", "picture": "diavolo_1", "pace": 1.1, "tall": 1.1},
	{"name": "Diavolo spinoso 2", "rig": "diavolo_2", "picture": "diavolo_2", "pace": 1.1, "tall": 1.6},
	{"name": "Diavolo spinoso 3", "rig": "diavolo_3", "picture": "diavolo_3", "pace": 1.0, "tall": 2.2},
	{"name": "Calamaro volante 1", "rig": "calamaro_1", "picture": "calamaro_1", "pace": 1.0, "tall": 1.1},
	{"name": "Calamaro volante 2", "rig": "calamaro_2", "picture": "calamaro_2", "pace": 1.0, "tall": 1.6},
	{"name": "Calamaro volante 3", "rig": "calamaro_3", "picture": "calamaro_3", "pace": 1.0, "tall": 2.2},
	{"name": "Chitone 1", "rig": "chitone_1", "picture": "chitone_1", "pace": 1.0, "tall": 1.1},
	{"name": "Chitone 2", "rig": "chitone_2", "picture": "chitone_2", "pace": 1.0, "tall": 1.6},
	{"name": "Chitone 3", "rig": "chitone_3", "picture": "chitone_3", "pace": 1.0, "tall": 2.2},
	{"name": "Cactus 1", "rig": "cactus_1", "picture": "cactus_1", "pace": 1.0, "tall": 1.1},
	{"name": "Cactus 2", "rig": "cactus_2", "picture": "cactus_2", "pace": 1.0, "tall": 1.6},
	{"name": "Cactus 3", "rig": "cactus_3", "picture": "cactus_3", "pace": 1.0, "tall": 2.2},
	{"name": "Rana pescatrice 1", "rig": "rana_pescatrice_1", "picture": "rana_pescatrice_1", "pace": 1.0, "tall": 1.1},
	{"name": "Rana pescatrice 2", "rig": "rana_pescatrice_2", "picture": "rana_pescatrice_2", "pace": 1.0, "tall": 1.6},
	{"name": "Rana pescatrice 3", "rig": "rana_pescatrice_3", "picture": "rana_pescatrice_3", "pace": 1.0, "tall": 2.2},
	{"name": "Vespa iridescente 1", "rig": "vespa_1", "picture": "vespa_1", "pace": 1.0, "tall": 1.1},
	{"name": "Vespa iridescente 2", "rig": "vespa_2", "picture": "vespa_2", "pace": 1.0, "tall": 1.6},
	{"name": "Vespa iridescente 3", "rig": "vespa_3", "picture": "vespa_3", "pace": 1.0, "tall": 2.2},
	{"name": "Fregata 1", "rig": "fregata_1", "picture": "fregata_1", "pace": 1.0, "tall": 1.1},
	{"name": "Fregata 2", "rig": "fregata_2", "picture": "fregata_2", "pace": 1.0, "tall": 1.6},
	{"name": "Fregata 3", "rig": "fregata_3", "picture": "fregata_3", "pace": 1.0, "tall": 2.2},
	{"name": "Planaria 1", "rig": "planaria_1", "picture": "planaria_1", "pace": 1.0, "tall": 1.1},
	{"name": "Planaria 2", "rig": "planaria_2", "picture": "planaria_2", "pace": 1.0, "tall": 1.6},
	{"name": "Planaria 3", "rig": "planaria_3", "picture": "planaria_3", "pace": 1.0, "tall": 2.2},
	{"name": "Ragno palombaro 1", "rig": "ragno_1", "picture": "ragno_1", "pace": 1.0, "tall": 1.1},
	{"name": "Ragno palombaro 2", "rig": "ragno_2", "picture": "ragno_2", "pace": 1.0, "tall": 1.6},
	{"name": "Ragno palombaro 3", "rig": "ragno_3", "picture": "ragno_3", "pace": 1.0, "tall": 2.2},
	{"name": "Megattera 1", "rig": "megattera_1", "picture": "megattera_1", "pace": 1.0, "tall": 1.1},
	{"name": "Megattera 2", "rig": "megattera_2", "picture": "megattera_2", "pace": 1.0, "tall": 1.6},
	{"name": "Megattera 3", "rig": "megattera_3", "picture": "megattera_3", "pace": 1.0, "tall": 2.2},
	{"name": "Ratto canguro 1", "rig": "ratto_canguro_1", "picture": "ratto_canguro_1", "pace": 1.0, "tall": 1.1},
	{"name": "Ratto canguro 2", "rig": "ratto_canguro_2", "picture": "ratto_canguro_2", "pace": 1.0, "tall": 1.6},
	{"name": "Ratto canguro 3", "rig": "ratto_canguro_3", "picture": "ratto_canguro_3", "pace": 1.0, "tall": 2.2},
	{"name": "Granchio scultore 1", "rig": "granchio_1", "picture": "granchio_1", "pace": 1.0, "tall": 1.1},
	{"name": "Granchio scultore 2", "rig": "granchio_2", "picture": "granchio_2", "pace": 1.0, "tall": 1.6},
	{"name": "Granchio scultore 3", "rig": "granchio_3", "picture": "granchio_3", "pace": 1.0, "tall": 2.2},
	{"name": "Geco elettrostatico 1", "rig": "geco_1", "picture": "geco_1", "pace": 1.0, "tall": 1.1},
	{"name": "Geco elettrostatico 2", "rig": "geco_2", "picture": "geco_2", "pace": 1.0, "tall": 1.6},
	{"name": "Geco elettrostatico 3", "rig": "geco_3", "picture": "geco_3", "pace": 1.0, "tall": 2.2},
	{"name": "Serpente delle correnti 1", "rig": "serpente_1", "picture": "serpente_1", "pace": 1.0, "tall": 1.1},
	{"name": "Serpente delle correnti 2", "rig": "serpente_2", "picture": "serpente_2", "pace": 1.0, "tall": 1.6},
	{"name": "Serpente delle correnti 3", "rig": "serpente_3", "picture": "serpente_3", "pace": 1.0, "tall": 2.2},
	{"name": "Stella canestro 1", "rig": "stella_canestro_1", "picture": "stella_canestro_1", "pace": 1.0, "tall": 1.1},
	{"name": "Stella canestro 2", "rig": "stella_canestro_2", "picture": "stella_canestro_2", "pace": 1.0, "tall": 1.6},
	{"name": "Stella canestro 3", "rig": "stella_canestro_3", "picture": "stella_canestro_3", "pace": 1.0, "tall": 2.2},
]
const TARGET: Texture2D = preload("res://art/sprites/medusa_ciclope_1.png")
const ROLES: Array[String] = ["stand", "go", "hit", "hurt", "run", "leap", "cast", "place", "call", "help", "dodge", "hop", "fall", "tired", "scared", "ready", "joy", "triumph", "flinch"]
## Gli umori, che non sono momenti ma si mettono sopra (RigFigure).
const MOODS: Array[String] = ["tired", "scared", "ready", "joy", "triumph", "flinch"]
const NAMES: Array[String] = ["fermo", "si sposta", "attacca", "colpito", "corre", "salta addosso", "lancia dalla bocca", "posa a terra", "chiama dal cielo", "aiuta un compagno", "schiva", "balza", "cade e si rialza",
	"è stanco", "ha paura", "è pronto a intervenire", "esulta", "trionfa", "trasale"]
const KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_Z, KEY_X, KEY_C,
	KEY_V, KEY_B, KEY_N, KEY_J, KEY_K, KEY_L]
const SIDE: float = 2.2
const APART: float = 3.0
## Mezza strada fra un estremo e l'altro quando camminano.
const TRACK: float = 4.5
const TARGET_AWAY: float = 2.3
const SLOW: float = 0.2
## Di quanti pixel del disegno un pezzo puo' andare sotto terra (il disegno stesso ci arriva a 0-2).
const UNDER_ROOM: float = 7.0
## Quando è svenuto: quanto può stare alto il punto più basso (pixel), e quanta parte della sua lunghezza deve stare entro tanti pixel da lì.
const LYING_ROOM: float = 12.0
const LYING_BAND: float = 18.0
const LYING_SHARE: float = 0.15
## Ogni quanti secondi si rifa' un gesto (gli altri 1,8).
const AGAIN: Dictionary = {Move.HIT: 2.2, Move.LEAP: 2.2, Move.HURT: 1.3, Move.DODGE: 1.2, Move.HOP: 1.2, Move.FALL: 1.9, Move.JOY: 1.2, Move.TRIUMPH: 1.7, Move.FLINCH: 1.2}
## Nella partita i mostri tengono il passo del domatore, in unita' al secondo.
const GAME_SPEED: float = 6.0
## Il giro da solo: movimento, secondi, tempo lento, ossa, da lontano.
const TOUR: Array[Array] = [[Move.STAND, 4.2, false, false], [Move.GO, 6.0, false, false],
	[Move.HIT, 4.6, false, false], [Move.HIT, 7.0, true, false], [Move.HURT, 2.7, false, false],
	[Move.GO, 4.0, false, true], [Move.HIT, 7.0, true, true], [Move.LEAP, 4.6, false, false], [Move.CAST, 3.8, false, false], [Move.PLACE, 3.8, false, false],
	[Move.CALL, 3.8, false, false], [Move.HELP, 3.8, false, false], [Move.DODGE, 2.6, false, false], [Move.HOP, 2.6, false, false], [Move.FALL, 4.2, false, false],
	[Move.TIRED, 3.6, false, false], [Move.SCARED, 2.8, false, false], [Move.READY, 2.8, false, false], [Move.JOY, 2.6, false, false], [Move.TRIUMPH, 3.4, false, false], [Move.FLINCH, 2.6, false, false]]
const SHORT: Array[Array] = [[Move.STAND, 1.4, false, false], [Move.GO, 2.2, false, false], [Move.HIT, 2.2, false, false], [Move.LEAP, 2.0, false, false],
	[Move.CAST, 1.6, false, false], [Move.CALL, 1.7, false, false], [Move.FALL, 2.7, false, false]]
const REVIEW: Array[Array] = [[Move.STAND, 1.2, false, false], [Move.GO, 1.8, false, false], [Move.HIT, 2.0, false, false], [Move.LEAP, 2.0, false, false], [Move.CAST, 1.7, false, false],
	[Move.HURT, 1.3, false, false], [Move.DODGE, 1.2, false, false], [Move.HOP, 1.3, false, false], [Move.CALL, 1.7, false, false], [Move.FALL, 3.4, false, false],
	[Move.TIRED, 1.8, false, false], [Move.JOY, 1.2, false, false], [Move.TRIUMPH, 1.6, false, false]]
const MOOD_TOUR: Array[Array] = [[Move.STAND, 1.2, false, false], [Move.TIRED, 3.0, false, false], [Move.SCARED, 2.4, false, false], [Move.READY, 2.4, false, false], [Move.JOY, 2.4, false, false], [Move.TRIUMPH, 1.7, false, false], [Move.FLINCH, 1.4, false, false]]

var _who: int = 0
var _alone: bool = OS.get_cmdline_user_args().has("--review")  # solo quello con le ossa, da vicino
var _rig: RigData
var _picture: Texture2D
var _old: DuelFigure
var _new: RigFigure
var _targets: Array[DuelFigure] = []
var _camera: Camera3D
var _scenery: DuelScenery
var _move: Move = Move.STAND
var _middle: Vector3
var _along: float = 0.0
var _way: float = 1.0
var _again: float = 0.0
var _fell: bool = false
var _hop: float = 0.0
var _slow: bool = false
var _far_view: bool = false
var _bones: MeshInstance3D
var _show_bones: bool = false
var _title: Label
var _tour_step: int = -1
var _tour_left: float = 0.0
var _by_hand: bool = false
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	_middle = STAGE.middle() + Vector3(0.0, 0.0, 0.8)
	_camera = Camera3D.new()
	_camera.far = 300.0
	add_child(_camera)
	_camera.current = true
	_scenery = DuelScenery.new()
	add_child(_scenery)
	_scenery.build(STAGE)
	for i: int in 2:
		var target: DuelFigure = DuelFigure.new()
		add_child(target)
		target.setup(TARGET, SIDE, _middle, false, STAGE)
		target.set_tint(Color(0.62, 0.42, 0.85))
		_targets.append(target)
	_bones = MeshInstance3D.new()
	_bones.mesh = ImmediateMesh.new()
	var ink: StandardMaterial3D = StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.no_depth_test = true
	ink.render_priority = 10
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bones.material_override = ink
	add_child(_bones)
	_build_words()
	_cast(_who_option())
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--tour":
			_start_tour()
		elif arg == "--check":
			_by_hand = true
			_check_all.call_deferred()
		elif arg.begins_with("--sheet="):
			_by_hand = true
			_shoot_sheets.call_deferred(arg.get_slice("=", 1))
		elif arg.begins_with("--trace="):
			_by_hand = true
			_trace.call_deferred(arg.get_slice("=", 1))


# Mette in scena un mostro: quello di oggi e quello con le ossa.
func _cast(who: int) -> void:
	_who = posmod(who, CAST.size())
	# Si leggono quando servono: tutti insieme sarebbero troppi.
	_rig = load("res://data/rig/%s.tres" % CAST[_who]["rig"])
	_picture = load("res://art/sprites/%s.png" % CAST[_who]["picture"])
	if _old != null:
		_old.queue_free()
		_new.queue_free()
	_old = DuelFigure.new()
	add_child(_old)
	_old.setup(_picture, SIDE, _middle, not _rig.flipped, STAGE)
	_new = RigFigure.new()
	add_child(_new)
	_new.setup(_picture, SIDE, _middle, not _rig.flipped, STAGE)
	_new.wear(_rig, _picture, not _rig.flipped)
	# L'ombra parte da ogni zampa, come nel duello.
	_old.stand_on(Footing.none() if _rig.floats else Footing.of_picture(_picture, not _rig.flipped))
	_new.root(_picture, not _rig.flipped, _rig.floats)
	_old.visible = not _alone
	_look()
	_start(Move.STAND)


func _build_words() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	_title = Label.new()
	_title.position = Vector2(40.0, 28.0)
	_title.add_theme_font_size_override(&"font_size", 34)
	_title.add_theme_constant_override(&"outline_size", 10)
	_title.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.1))
	layer.add_child(_title)
	for i: int in 2:
		var label: Label = Label.new()
		label.text = ["SENZA OSSA", "CON LE OSSA"][i]
		label.name = ["Old", "New"][i]
		label.add_theme_font_size_override(&"font_size", 28)
		label.add_theme_constant_override(&"outline_size", 10)
		label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.1))
		layer.add_child(label)
	_title.get_parent().name = "Words"


func _process(delta: float) -> void:
	if not _by_hand:
		_step(delta)


func _step(delta: float) -> void:
	var pace: float = SLOW if _slow else 1.0
	for figure: DuelFigure in [_old, _new, _targets[0], _targets[1]]:
		figure.speed = pace
	var sim: float = delta * pace
	if _tour_step >= 0:
		_tour_left -= delta
		if _tour_left <= 0.0:
			_next_in_tour()
	match _move:
		Move.GO, Move.RUN:
			_travel(sim)
		Move.STAND, Move.TIRED, Move.SCARED, Move.READY:
			pass
		_:
			_again -= sim
			if _again <= 0.0:
				_strike()
	_look()
	_draw_bones()
	_tell()


# --- Movimenti ---

func _start(move: Move) -> void:
	if _fell:
		_old.rise()
		_new.rise()
		_fell = false
	_move = move
	_again = 0.25
	_hop = 0.0
	_along = 0.0
	_old.lift = 0.0
	_old.lean = 0.0
	_old.squash = Vector2.ONE
	_way = 1.0
	for target: DuelFigure in _targets:
		target.visible = _has_target() and not (_alone and target == _targets[0])
	_new.body.pace = 1.0
	_new.lift = 0.0
	_put()
	_new.turn_round(true)
	_old.show_sprite(_picture, SIDE, not _rig.flipped)
	for figure: DuelFigure in [_old, _new]:
		figure.tire(1.0 if move == Move.TIRED else 0.0)
		figure.cower(1.0 if move == Move.SCARED else 0.0)
		figure.brace(1.0 if move == Move.READY else 0.0)
	match move:
		Move.GO, Move.RUN:
			var clip: StringName = _new.move_name(ROLES[move])
			_new.body.play(clip, 0.15)
			# Da lontano va veloce come nella partita, se ha una corsa per farlo.
			_new.body.pace = GAME_SPEED * SIDE / (CAST[_who]["tall"] as float) / _new.body.ground_speed(clip, SIDE) \
				if _far_view and move == Move.RUN else (CAST[_who]["pace"] as float)
		_:
			_new.body.play(_new.move_name("stand"), 0.15)


func _has_target() -> bool:
	return _move == Move.HIT or _move == Move.LEAP


func _speed() -> float:
	return _new.body.ground_speed(_new.move_name(ROLES[_move]), SIDE) * _new.body.pace


func _across() -> Vector3:
	return CameraConfig.sprite_basis(0.0, STAGE.choice_shot.turn).x


# I due posti: quello di oggi a sinistra, quello con le ossa a destra.
func _put() -> void:
	var middle: Vector3 = _middle + _across() * _along
	var gap: float = 0.0 if _alone else APART if _has_target() else APART * 0.75
	_old.feet = middle - _across() * gap - _across() * (1.1 if _has_target() else 0.0)
	_new.feet = middle + _across() * gap - _across() * (1.1 if _has_target() else 0.0)
	for figure: DuelFigure in [_old, _new]:
		figure.home = figure.feet
	for i: int in 2:
		# Un filo piu' in la' dalla camera: chi morde gli resta davanti.
		_targets[i].feet = [_old, _new][i].feet + _across() * TARGET_AWAY - CameraConfig.sprite_basis(0.0, STAGE.choice_shot.turn).z * 0.5
		_targets[i].home = _targets[i].feet


func _travel(delta: float) -> void:
	var moved: float = _speed() * delta
	_along += moved * _way
	var track: float = TRACK * (2.0 if _far_view else 1.0)
	if absf(_along) > track:
		_along = track * _way
		_way = -_way
		_new.turn_round(_way > 0.0)
		_old.show_sprite(_picture, SIDE, (_way > 0.0) != _rig.flipped)
	_put()
	if _rig.floats:
		return
	# Il saltello di oggi, coi conti di Squad._animate.
	_hop = fposmod(_hop + moved / (ANIM.hop_length * SIDE / (CAST[_who]["tall"] as float)), 1.0)
	var hop: float = sin(PI * _hop)
	var landing: float = maxf(0.0, 1.0 - minf(_hop, 1.0 - _hop) * 8.0) * ANIM.landing_squash
	_old.lift = hop * ANIM.hop_height * SIDE
	_old.squash = Vector2(1.0 - hop * ANIM.hop_stretch * 0.5 + landing * 0.6, 1.0 + hop * ANIM.hop_stretch - landing)
	_old.lean = -rad_to_deg(atan(ANIM.run_lean)) * _way


# Lo stesso gesto a tutti e due, chiesto come lo chiede il duello.
func _strike() -> void:
	_again = AGAIN.get(_move, 1.8)
	var reach: Vector3 = _across() * (TARGET_AWAY - SIDE * 0.62)
	var wait: float = -1.0
	for figure: DuelFigure in [_old, _new]:
		match _move:
			Move.HIT:
				figure.strike(figure.home + reach, 0.25, 0.16, STAGE.back_seconds)
				wait = 0.41
			Move.LEAP:
				figure.leap(figure.home + reach, 0.22, 0.36, STAGE.leap_height * 0.4, STAGE.back_seconds)
				wait = 0.58
			Move.CAST:
				figure.cast(_across() * 0.3, 0.25, STAGE.back_seconds)
			Move.PLACE:
				figure.place(_across() * 0.3, 0.25, STAGE.back_seconds)
			Move.CALL:
				figure.look_up(0.25, 0.35)
			Move.HELP:
				figure.gather(0.2, 0.34)
			Move.DODGE:
				figure.lunge(-_across() * 0.6, STAGE.dodge_seconds.x, STAGE.dodge_seconds.y)
			Move.HOP:
				figure.hop_home(SIDE * 0.28, 0.45)
			Move.JOY:
				figure.play(STAGE.joy, _across(), STAGE.joy_strength)
			Move.TRIUMPH:
				figure.play(STAGE.great_joy, _across(), STAGE.joy_strength)
			Move.FLINCH:
				figure.play(STAGE.flinch, _across(), STAGE.wary_strength)
			Move.HURT:
				figure.recoil(-_across() * STAGE.recoil_distance)
				figure.flash(0.0)
			Move.FALL:
				if _fell:
					figure.rise()
				else:
					figure.fall()
	if _move == Move.FALL:
		_fell = not _fell
	if wait > 0.0:
		for target: DuelFigure in _targets:
			target.recoil(_across() * 0.4, wait)
			target.flash(wait)


# --- Vista e scritte ---

func _look() -> void:
	var tilt: float = 45.0 if _far_view else 9.0
	var turn: float = STAGE.choice_shot.turn
	var view: Basis = CameraConfig.sprite_basis(tilt, turn)
	_camera.fov = 40.0
	# Nella partita il furetto è alto 1,1 e la camera sta a 18,5: qui è alto il doppio.
	var away: float = 37.0 if _far_view else (9.8 if _has_target() else 8.4)
	var at: Vector3 = _middle + _across() * _along + Vector3.UP * (0.5 if _far_view else 1.15)
	if _alone:
		away = 6.0 if _has_target() else 5.0
		at.y += 0.1
	_camera.global_transform = Transform3D(view, at + view.z * away)
	_scenery.face(turn)
	for figure: DuelFigure in [_old, _new, _targets[0], _targets[1]]:
		figure.face(tilt, turn)


func _tell() -> void:
	_title.text = "%s: %s" % [CAST[_who]["name"], NAMES[_move]] + ("  (al rallentatore)" if _slow else "")
	if _tour_step < 0:
		_title.text += "\nFrecce: mostro e linea   1-9, 0, Z, X, C movimenti   V B N J K L umori   O ossa   T lento   F distanza   G giro"
	for i: int in 2:
		var figure: DuelFigure = [_old, _new][i]
		var label: Label = _title.get_parent().get_child(i + 1) as Label
		var at: Vector2 = _camera.unproject_position(figure.feet)
		label.visible = not _alone
		label.position = at + Vector2(-label.size.x * 0.5, 28.0)


func _draw_bones() -> void:
	var lines: ImmediateMesh = _bones.mesh as ImmediateMesh
	lines.clear_surfaces()
	if not _show_bones:
		return
	_bones.global_transform = _new.body.global_transform
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in _rig.bone_names.size():
		if _rig.bone_names[i].begins_with("lid") or _rig.bone_names[i].begins_with("show"):
			continue
		var line: PackedVector3Array = _new.body.bone_line(i)
		var from: Vector3 = line[0] + Vector3.BACK * 0.1
		var to: Vector3 = line[1] + Vector3.BACK * 0.1
		var beside: Vector3 = (to - from).normalized().cross(Vector3.BACK) * 0.014
		var wide: Vector3 = from.lerp(to, 0.18)
		lines.surface_set_color(Color(1.0, 0.95, 0.55, 0.9))
		for p: Vector3 in [from, wide + beside, to, from, to, wide - beside]:
			lines.surface_add_vertex(p)
		lines.surface_set_color(Color(0.2, 0.9, 1.0))
		for p: Vector2 in [Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)]:
			lines.surface_add_vertex(from + Vector3(p.x, p.y, 0.5) * 0.013)
	lines.surface_end()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var move: int = KEYS.find(key.physical_keycode)
	if move >= 0 and _rig.roles.has(ROLES[move]):
		_tour_step = -1
		_start(move as Move)
	match key.physical_keycode:
		KEY_TAB, KEY_RIGHT:
			_tour_step = -1
			_cast(_who + 1)
		KEY_LEFT:
			_tour_step = -1
			_cast(_who - 1)
		KEY_DOWN, KEY_UP:
			_tour_step = -1
			_cast((_who / 3 + (1 if key.physical_keycode == KEY_DOWN else -1)) * 3)
		KEY_O:
			_show_bones = not _show_bones
		KEY_T:
			_slow = not _slow
		KEY_F:
			_far_view = not _far_view
			_start(_move)
		KEY_G:
			_start_tour()


func _option(named: String, otherwise: int) -> int:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(named):
			return arg.trim_prefix(named).to_int()
	return otherwise


# --who=N il numero nell'elenco, o --who=<nome del file dello scheletro>.
func _who_option() -> int:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--who="):
			var word: String = arg.trim_prefix("--who=")
			for i: int in CAST.size():
				if CAST[i]["rig"] == word:
					return i
			return word.to_int()
	return 0


func _start_tour() -> void:
	_tour_step = -1
	_next_in_tour()


func _next_in_tour() -> void:
	_tour_step = maxi(_tour_step + 1, _option("--from=", 0))
	if _tour_step >= mini(_steps().size(), _option("--to=", _steps().size())):
		if OS.get_cmdline_user_args().has("--tour"):
			get_tree().quit()
			return
		_tour_step = 0
	var step: Array = _steps()[_tour_step]
	_tour_left = step[1]
	_slow = step[2]
	_show_bones = step[3]
	_far_view = step.size() > 4
	_start(step[0])


func _steps() -> Array[Array]:
	if OS.get_cmdline_user_args().has("--moods"):
		return MOOD_TOUR
	if OS.get_cmdline_user_args().has("--review"):
		return REVIEW
	return SHORT if OS.get_cmdline_user_args().has("--short") else TOUR


# --- Prove ---

# Chi è svenuto poggia a terra: non resta sospeso, e non sta in punta sulla coda o su una pinna.
func _check_lying(body: RigBody) -> void:
	var clip: StringName = _new.move_name("fall")
	body.play(clip, 0.0)
	for frame: int in floori(body.clip_seconds(clip) * 60.0) - 1:  # non oltre la fine: da li' torna in piedi da solo
		body.move_on(1.0 / 60.0)
	var all: PackedVector2Array = body.places()
	var lowest: float = INF
	for at: Vector2 in all:
		lowest = minf(lowest, at.y)
	var down: Vector2 = Vector2(INF, -INF)
	for at: Vector2 in all:
		if at.y < lowest + LYING_BAND:
			down = Vector2(minf(down.x, at.x), maxf(down.y, at.x))
	var share: float = (down.y - down.x) / maxf(body.reach().size.x, 1.0)
	_check("%s: alla fine poggia a terra" % clip, lowest < LYING_ROOM and share > LYING_SHARE, "il punto più basso a %.0f pixel (limite %.0f), appoggiato per il %.0f%% della sua lunghezza (almeno %.0f%%)" % [lowest, LYING_ROOM, share * 100.0, LYING_SHARE * 100.0])


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_failures += 1
	print("[%s] %s%s" % ["ok" if good else "NO", what, "" if detail.is_empty() else ": " + detail])


# Niente numeri rotti, zampe non stirate, niente sotto terra, piedi appoggiati che non scivolano.
func _check_all() -> void:
	var body: RigBody = _new.body
	var feet: PackedInt32Array = body.feet_bones()
	for role: String in _rig.roles:
		var clip: StringName = _new.move_name(role)
		# Prima sta fermo un attimo: se no la coda porta con sé il movimento di prima.
		body.play(_new.move_name("stand"), 0.0)
		for frame: int in 40:
			body.move_on(1.0 / 60.0)
		body.play(clip, 0.0)
		var broken: bool = false
		var longest: float = 0.0
		var stretched: String = ""
		var lowest: float = INF
		var low_at: float = 0.0
		# In volo il corpo lo tiene su la figura: lì le zampe possono pendere sotto i piedi.
		var beats: PackedFloat32Array = (_rig.clips[String(clip)] as Dictionary).get("beats", PackedFloat32Array())
		var air: Vector2 = Vector2(beats[0] + 0.02, beats[1] - 0.03) if role == "leap" else Vector2(0.03, beats[0] - 0.05) if role == "hop" else Vector2(0.09, 0.42) if role == "joy" else Vector2(0.09, 0.87) if role == "triumph" else Vector2.ZERO
		for frame: int in ceili(body.clip_seconds(clip) * 60.0):
			body.move_on(1.0 / 60.0)
			for i: int in _rig.bone_names.size():
				if not body.get_bone_pose_position(i).is_finite() or not body.get_bone_pose_rotation(i).is_finite():
					broken = true
			for leg: int in _rig.legs.size() / 4:
				var long: Vector3 = body.get_bone_pose_scale(_rig.legs[leg * 4])
				if maxf(long.x, long.y) > longest:
					longest = maxf(long.x, long.y)
					stretched = "%s a %.2f" % [_rig.bone_names[_rig.legs[leg * 4]], body.clip_time]
			if frame % 3 == 0 and not (body.clip_time > air.x and body.clip_time < air.y):
				var low: float = body.lowest_point()
				if low < lowest:
					lowest = low
					low_at = body.clip_time
		_check("%s: nessun osso rotto" % clip, not broken)
		if not _rig.legs.is_empty():
			_check("%s: le zampe non si stirano troppo" % clip, longest < 1.5, "al più x%.2f (%s)" % [longest, stretched])
		if clip != _rig.roles.get("dig", ""):  # lì ci va apposta: nella partita segue mezzo sepolto
			_check("%s: niente finisce sotto terra" % clip, lowest > -UNDER_ROOM, "il punto più basso a %.0f pixel, a %.2f (limite %.0f)" % [lowest, low_at, -UNDER_ROOM])
	_check_lying(body)
	_check_unwinding(body)
	_check_hanging(body)
	body.play(_new.move_name("stand"), 0.0)
	body.move_on(1.0 / 60.0)
	var began: int = Time.get_ticks_usec()
	var worst: float = 0.0
	var stood: Dictionary = {}
	var start: Dictionary = {}
	for i: int in feet:
		start[i] = body.moved(i)
		stood[i] = body.moved(i).y
	for frame: int in 200:
		body.move_on(1.0 / 60.0)
		for i: int in feet:
			worst = maxf(worst, body.moved(i).distance_to(start[i]))
	print("Conti a fotogramma: %d microsecondi" % ((Time.get_ticks_usec() - began) / 200))
	if not feet.is_empty():
		_check("da fermo i piedi non si muovono mentre respira", worst < 0.01, "%.3f pixel" % worst)
		# In cammino il piede a terra va indietro esattamente quanto il corpo avanza.
		body.pace = 1.0
		var step: float = body.ground_speed(_new.move_name("go"), 1.0) * _rig.picture_size / 60.0
		for i: int in feet:
			body.play(_new.move_name("go"), 0.0)
			var slip: float = 0.0
			var ground: float = stood[i]
			var grounded: int = 0
			var before: Vector2 = Vector2.INF
			for frame: int in 120:
				body.move_on(1.0 / 60.0)
				var now: Vector2 = body.moved(i)
				if before.is_finite() and before.y < ground + 0.001 and now.y < ground + 0.001 and now.x > before.x:
					slip = maxf(slip, absf(now.x - before.x - step))
					grounded += 1
				before = now
			_check("in cammino il piede %s a terra non scivola" % _rig.bone_names[i], slip < 0.6 and grounded > 20, "%.2f pixel a fotogramma" % slip)
	print("%s con le ossa: %s (%d controlli)" % [CAST[_who]["name"], "tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	get_tree().quit(0 if _failures == 0 else 1)


# Chi finisce un movimento dopo un giro intero torna fermo dalla parte più corta, senza srotolarsi.
func _check_unwinding(body: RigBody) -> void:
	for role: String in _rig.roles:
		var clip: StringName = _new.move_name(role)
		var turned: PackedInt32Array = []
		var tracks: Dictionary = (_rig.clips[String(clip)] as Dictionary)["tracks"]
		for track: String in tracks:
			if track.ends_with(".giro") and absf((tracks[track] as PackedFloat32Array)[-1]) > 180.0:
				turned.append(_rig.bone_names.find(track.trim_suffix(".giro")))
		if turned.is_empty():
			continue
		body.play(clip, 0.0, INF)
		body.move_on(1.0 / 60.0)
		body.play(_new.move_name("stand"), 0.15)
		var most: float = 0.0
		for frame: int in 15:
			var before: Array[Quaternion] = []
			for bone: int in turned:
				before.append(body.get_bone_pose_rotation(bone))
			body.move_on(1.0 / 60.0)
			for k: int in turned.size():
				most = maxf(most, rad_to_deg(before[k].angle_to(body.get_bone_pose_rotation(turned[k]))))
		_check("%s: finito il giro non si srotola" % clip, most < 40.0, "al più %.0f gradi in un fotogramma" % most)


# Quello che pende da una zampa (gli sbuffi di Erosfinge) le sta dietro nello stesso fotogramma:
# se arriva dopo, rifacendo la posa quasi ferma si sposta ancora.
func _check_hanging(body: RigBody) -> void:
	var hanging: PackedInt32Array = body.hanging_bones()
	if hanging.is_empty():
		return
	var most: float = 0.0
	for role: String in ["hit", "gallop", "leap"]:
		body.play(_new.move_name(role), 0.0)
		for frame: int in 40:
			body.move_on(1.0 / 60.0)
			var before: PackedVector2Array = []
			for bone: int in hanging:
				before.append(body.moved(bone))
			body.move_on(0.00001)
			for k: int in hanging.size():
				most = maxf(most, before[k].distance_to(body.moved(hanging[k])))
	_check("cio' che pende da una zampa la segue subito", most < 0.1, "indietro di %.1f pixel" % most)


# Dove sta ogni osso a ogni fotogramma di ogni movimento: lo legge tools/rig_feel.py, che cerca scatti, strappi e parti ferme.
func _trace(folder: String) -> void:
	var body: RigBody = _new.body
	var all: Dictionary = {}
	for role: String in _rig.roles:
		var clip: StringName = _new.move_name(role)
		var loop: bool = _rig.clips[String(clip)]["loop"]
		# Come nel gioco: ci si rialza da stesi, il resto parte da fermo, e un movimento sfuma nell'altro.
		body.play(_new.move_name("fall" if role == "rise" else "stand"), 0.0)
		for frame: int in ceili(body.clip_seconds(body.clip) * 60.0) + 40:
			body.move_on(1.0 / 60.0)
		body.play(clip)
		var many: int = ceili(body.clip_seconds(clip) * 60.0)
		if loop:
			for frame: int in many * 2:
				body.move_on(body.clip_seconds(clip) / many)
		var frames: Array = []
		for frame: int in many + 1:
			var row: Array = []
			for i: int in _rig.bone_names.size():
				var line: PackedVector3Array = body.bone_line(i)
				row.append_array([snappedf(line[0].x, 0.0001), snappedf(line[0].y, 0.0001), snappedf(line[1].x, 0.0001), snappedf(line[1].y, 0.0001)])
			frames.append(row)
			body.move_on(body.clip_seconds(clip) / many)
		all[role] = {"clip": clip, "loop": loop, "seconds": body.clip_seconds(clip), "beats": _rig.clips[String(clip)].get("beats", []), "frames": frames}
	var file: FileAccess = FileAccess.open("%s/%s.json" % [folder, CAST[_who]["rig"]], FileAccess.WRITE)
	file.store_string(JSON.stringify({"bones": _rig.bone_names, "moves": all}))
	file.close()
	get_tree().quit()


# Per ogni movimento, dodici momenti del furetto con le ossa in un foglio solo.
func _shoot_sheets(folder: String) -> void:
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--clip="):
			only = arg.get_slice("=", 1)
	_show_bones = OS.get_cmdline_user_args().has("--bones")
	(_title.get_parent() as CanvasLayer).visible = false
	var big: bool = OS.get_cmdline_user_args().has("--big")
	if OS.get_cmdline_user_args().has("--plain"):
		_scenery.visible = false
		_camera.environment = Environment.new()
		_camera.environment.background_mode = Environment.BG_COLOR
		_camera.environment.background_color = Color(0.1, 0.9, 0.2)
		_new.body.shadow_view.visible = false
	_old.visible = false
	for figure: DuelFigure in [_old, _new, _targets[0], _targets[1]]:
		figure.set_process(false)
	for role: String in _rig.roles:
		if only != "" and role != only and not (only == "moods" and role in MOODS):
			continue
		_start(Move.STAND)
		_targets[1].visible = false
		var clip: StringName = _new.move_name(role)
		_new.body.play(clip, 0.0)
		var seconds: float = _new.body.clip_seconds(clip)
		if _rig.clips[String(clip)]["loop"]:
			for i: int in 60:
				_new.body.move_on(seconds / 30.0)
			_new.body.clip_time = 0.0
		else:
			_new.body.move_on(0.0001)
		_new.pose()
		var sheet: Image
		var count: int = _option("--frames=", 6 if big else 12)
		var size: Vector2i = Vector2i(900, 720) if big else Vector2i(500, 400)
		var across: int = 3 if big else 4
		for i: int in count:
			var view: Basis = CameraConfig.sprite_basis(6.0, STAGE.choice_shot.turn)
			_camera.fov = 30.0
			_camera.global_transform = Transform3D(view, _new.feet + Vector3.UP * (1.45 if _rig.floats else 1.1) + view.z * 5.6)
			_new.face(6.0, STAGE.choice_shot.turn)
			_draw_bones()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var shot: Image = get_viewport().get_texture().get_image()
			var wide: int = shot.get_height() * 5 / 4
			shot = shot.get_region(Rect2i((shot.get_width() - wide) / 2, 0, wide, shot.get_height()))
			shot.resize(size.x, size.y)
			if sheet == null:
				sheet = Image.create(size.x * across, size.y * ceili(float(count) / across), false, shot.get_format())
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, size), Vector2i(i % across, i / across) * size)
			for sub: int in 4:
				_new.body.move_on(seconds / count / 4.0 * 0.999)
			_new.pose()
		sheet.save_png("%s/%s_%s.png" % [folder, CAST[_who]["rig"], role])
	get_tree().quit()
