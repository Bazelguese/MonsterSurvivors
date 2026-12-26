# S6, la prova generale: piano

> Si esegue in questa sessione, un compito dopo l'altro (superpowers:executing-plans). Progetto: `docs/PIANO_CLASSI.md`, sezione 6.

**Scopo:** controllare che i passi S1-S5 stiano insieme in partite vere, nell'arena e nella brughiera, dall'inizio al duello, con le tre classi. Niente regole nuove: si correggono gli errori e, se serve, i numeri del boss.

**Vincoli:** premi delle classi invariati (Davide: "Si sente"); mosse, ordini e All-Out sono segnaposto; il danno per mostro resta uguale per tutte le classi.

- [ ] **1. Partite intere.** Nove, giocate dal bot fino al duello compreso: arena (3 classi), brughiera con 2 roccaforti e attività, eventi, ostacoli (3), brughiera con 4 roccaforti (3). Giusto = nessun errore di script, si arriva al duello, il duello comincia con la squadra vera e la sua classe, i premi delle classi scattano sia nell'orda sia nel duello.
- [ ] **2. Il duello della brughiera.** Le sei squadre salvate al compito 1, contro i quattro boss, con la vita del boss di quel momento. Obiettivo: chi sceglie bene vince circa 9 volte su 10, in 4-7 giri. Se non torna si tocca `boss_life` di `ZonesConfig`, mai le regole.
- [ ] **3. Quello che si legge.** Nella brughiera la squadra può avere più mostri di quanti ne dice la classe, livelli alti, cimeli e vene: le schermate del duello con quelle squadre vere, fotografate e guardate.
- [ ] **4. I due difetti vecchi del duello** che ogni prova generale ritrova: il bagliore che resta dopo R con Lombrico e Sfinge; le scritte troppo piccole con quattro segni sulla carta (Sfinge).
- [ ] **5. Chiusura.** Tutte le prove del duello, delle classi e della brughiera; una rilettura a parte; `DESIGN.md`, `PIANO_CLASSI.md`, `CLAUDE.md`, `DIARIO.md`; la PR.

**Da guardare apposta:** riserva e scambi con la regola dello Specialista; un mostro in più nella brughiera (Cacciatore a 3-4, Specialista a 4); boss che comincia a terra dopo il gigante, che dà subito il +50% al Cacciatore; cimeli che contano le mosse del giro; ritorno alla partita dopo il duello.
