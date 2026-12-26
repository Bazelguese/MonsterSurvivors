# La riserva e i mostri per classe

*Progetto e piano a passi, 2026-12-21. L'idea è di Davide; la forma è la proposta di Claude. **Approvato da Davide il 2026-12-21**, compresi i dettagli aggiunti da Claude e segnati **(scelta mia)**. Tutti i numeri sono segnaposto. Le regole sono anche in `DESIGN.md`. Fatti: R1, R2, R3, R4, R5, R6, R7: il piano è finito.*

## 1. A cosa serve

Oggi il patto fa perdere per sempre un mostro con la sua build. Con la riserva la domanda diventa "chi metto in campo adesso?": si collezionano mostri durante la partita e si cambiano secondo l'elemento dell'ondata. E le classi si distinguono già da quanti mostri portano.

**Non deve succedere** che il cambio sia un modo gratuito per evitare i KO.

**Fuori da questo piano:** mappa 3D e camera libera (vedi in fondo), regole nuove per lo Specialista, collezione che resta fra una partita e l'altra.

## 2. Le regole

**Mostri in campo** *(dal 2026-12-24 il danno di ogni mostro è uguale per tutte le classi, deciso da Davide: la colonna del danno non vale più)*

| Classe | In campo | Danno di ogni mostro | In riserva | In tutto |
| --- | --- | --- | --- | --- |
| Stratega | 3 | come oggi | 2 | 5 |
| Cacciatore | 2 | ×1,5 | 2 | 4 |
| Specialista | 4 | ×0,75 | 2 | 6 |

- *(Superato il 2026-12-26: Stratega 4 e Specialista 3, vedi `PIANO_CLASSI.md`.)*
- *(Superato il 2026-12-24.)* Il danno per il numero di mostri fa sempre 3, quindi le classi partono pari. Vale per attacchi base, mosse e duello **(scelta mia)**.
- A inizio partita si scelgono i mostri in campo; la riserva parte vuota.
- La coda del Focus resta di 3 tecniche per tutti **(scelta mia)**.

**Il cambio**

- Si fa nel Focus: una voce "Cambia" (tasto G) sotto le mosse del mostro scelto, poi si sceglie chi entra.
- Costa 25 Focus, come una tecnica, e poi si ricarica in 20 s di gioco, una ricarica sola per tutta la squadra.
- Chi entra prende il posto di chi esce. Se chi esce aveva tecniche in coda, escono dalla coda e il loro Focus torna **(scelta mia)**.

**In riserva**

- Il mostro tiene livello, stadio, mosse, carte, passiva e vita. Non combatte, non si colpisce, la sua passiva è spenta.
- Non recupera vita, neanche salendo di livello.
- **Esperienza:** quando un mostro in campo ne guadagna, ogni riserva riceve metà della quota media: guadagno ÷ mostri in campo × 0,5 **(scelta mia: oggi l'esperienza va solo a chi dà il colpo finale)**.
- Evoluzioni e mosse da imparare aspettano che torni in campo; le sue imprese non avanzano **(scelta mia)**.
- Le ricariche delle sue mosse si fermano, e le carte del level-up escono solo per chi è in campo **(scelta mia, fatta costruendo R3; confermata da Davide il 2026-12-22)**.

**KO**

- Un mostro KO si può mandare in riserva. Lì resta KO: i 10 s del rialzo si fermano e riprendono quando torna in campo **(scelta mia)**.
- Si perde quando sono KO tutti quelli in campo, anche con una riserva sana.

**Il patto**

- Se c'è posto, il mostro nuovo va in riserva e non si lascia nessuno. Arriva al livello più basso fra i mostri in campo **(scelta mia)**; col Patto puro sempre al livello 1.
- Se è piena, si sceglie chi lasciare fra tutti, campo e riserva: come oggi, il nuovo prende il suo posto e il suo livello.
- Il Patto del compagno toglie 2 livelli al mostro in campo col livello più alto, escluso quello che si lascia **(scelta mia)**.

**Il duello col boss:** entra chi è in campo a 10:00, quindi 2, 3 o 4 mostri. La riserva resta fuori.

## 3. Strade considerate

1. **La riserva è uno stato del mostro (proposta).** Tutti i mostri posseduti restano nei sistemi, sempre con lo stesso numero, e uno stato dice chi è in campo. È quello che fa già il KO. Livelli, mosse, carte e imprese restano al loro posto. Costo: ogni sistema deve saltare chi è in riserva.
2. **Salvare e ricaricare.** I posti in campo sono fissi e al cambio si salva tutto il mostro che esce. Solo la Squadra tiene circa cento elenchi di valori, e altri sistemi hanno i loro: dimenticarne uno farebbe perdere pezzi di build. Scartata.
3. **Riserva senza memoria**, col mostro che rientra da zero. Facile, ma toglie il senso di allevare più mostri. Scartata.

## 4. Il piano a passi

Un passo alla volta, ognuno con la sua prova, il suo commit e le istruzioni per provarlo. Il gioco resta giocabile dopo ogni passo.

1. **R1 — Mostri per classe. Fatto il 2026-12-21.** Numero in campo e danno nei dati delle classi; nella scelta della squadra il numero segue la classe; partita, HUD e Focus con 2, 3 o 4 mostri. Prova: una partita per classe.
2. **R2 — Il duello con 2 o 4 mostri. Fatto il 2026-12-21.** Turni, liste, posizioni e inquadrature. Prova: il duello con 2, 3 e 4 mostri.
3. **R3 — Lo stato "in riserva". Fatto il 2026-12-21.** I sistemi saltano chi è in riserva; esperienza a metà, vita e KO fermi, sconfitta contata solo sul campo. Prova con un tasto di debug.
4. **R4 — Il cambio nel Focus. Fatto il 2026-12-21.** La voce "Cambia", costo, ricarica, entrata e uscita dal campo, suono. Prova: cambiare un mostro ferito e ritrovarlo com'era.
5. **R5 — Il patto riempie la riserva. Fatto il 2026-12-21.** Con posto libero e a riserva piena. Prova: tre patti di fila.
6. **R6 — Come si vede. Fatto il 2026-12-21.** La riserva nell'HUD, in basso a sinistra (ritratto, livello, vita, KO) e la ricarica del cambio; niente pannelli nuovi ai lati. Prova: fotografie da giudicare.
7. **R7 — Prova generale. Fatto il 2026-12-21.** La partita automatica usa patto e cambio, una partita intera per classe fino al duello, controllo dei 300 nemici a 60 fps, documenti aggiornati.

Il dettaglio tecnico di ogni passo si scrive quando il passo comincia, in `docs/superpowers/plans/`, come per il duello.

**Cosa può andare storto**

- La squadra è il file più grande del gioco dopo l'orda: R3 è il passo più delicato.
- Alcuni conti oggi si basano su quanti mostri possiedono tecniche (bonus dello Stratega, All-Out): con la riserva devono contare solo il campo.
- Il Cacciatore con 2 mostri rischia di più la sconfitta per KO: da giudicare giocando.

## 5. Dopo: mappa 3D e camera

Un lavoro a parte, con un progetto suo. Si comincia da una scena di prova con camera libera e qualche collina, da buttare se non diverte. Cambia due regole di `CLAUDE.md` (la camera gira solo in Focus e raffica; il gioco ragiona su un piano), quindi si decide dopo averla provata.
