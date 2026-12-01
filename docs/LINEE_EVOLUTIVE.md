# Monster Survivors — Linee evolutive (proposta)

Dec 1, 2026 · @Davide

Proposta da provare su Midjourney. Le evoluzioni restano **fuori dal prototipo** (vedi `DESIGN.md`): qui sono prove d'arte, come le prime prove di `AMBIENTAZIONE.md`. Non cambia nessuna regola del gioco.

Scelte di Davide (2026-12-01): **8 linee, una per elemento**, **3 stadi** ciascuna, **l'elemento non cambia** evolvendo, furetto, talpa e medusa delle prime prove **restano e si rifanno**.

## Le 8 linee in breve

| Elemento | Animale | Cosa non cambia mai (la sagoma) | Cosa cresce | Rischio somiglianze da controllare |
| --- | --- | --- | --- | --- |
| Fuoco | Furetto | Corpo lungo e sottile, muso a punta, coda di fiamma | Più code, fiamme sulle zampe | Volpe a più code di fuoco (Vulpix/Ninetales); fiamme sul collo (Quilava) |
| Acqua | Medusa | Cupola tonda, tentacoli, fluttua senza gambe | Tentacoli più lunghi, bordo a onda | Tentacoli a mantello e corona (Jellicent); sfere rosse (Tentacruel) |
| Terra | Talpa | Muso lungo col naso rosa, occhi piccoli, grandi artigli davanti | Placche di pietra, artigli a pala | Testa a trivella (Excadrill); solo la testa che esce dal terreno (Diglett) |
| Natura | Lumaca | Guscio a spirale, corpo molle, antenne con gli occhi | Il guscio diventa un giardino | Albero sulla schiena (Torterra) |
| Aria | Colibrì | Becco lungo e sottile, corpo piccolo, ali veloci | Penne della coda a vortice, cresta | Ali fatte di nuvola (Swablu/Altaria) |
| Fulmine | Lemure catta | Coda lunga ad anelli, occhioni tondi, mani | Anelli che scintillano, pelo elettrico | Coda a zigzag a forma di fulmine (Pikachu) |
| Metallo | Istrice | Corpo tondo, cresta di aculei, musetto | Aculei d'acciaio a lama, placche | Palla di spine (Ferrothorn, Togedemaru) |
| Corruzione | Tarsio | Occhi enormi, orecchie grandi, dita lunghe, coda sottile | Occhi in più, macchie rosa | Pochi rischi noti; tenere il rosa acceso, non viola |

Perché questi animali: ogni sagoma è diversa dalle altre (lungo, tondo fluttuante, tozzo, a spirale, piccolo volante, in piedi con coda, palla di aculei, occhioni), così a 64 px si distinguono anche senza colore. Il rischio somiglianze non è un divieto: è cosa guardare nei risultati (controllo somiglianze della pipeline). **I nomi dei giochi non vanno mai nei prompt.**

## Regole per tutte le linee

1. **I 3 stadi si riconoscono dalle proporzioni, non dalla grandezza.** Lo script porta ogni concept a riempire i 64 px, quindi un cucciolo e un adulto finiscono grandi uguali. La differenza la fanno testa e corpo: stadio 1 testa enorme e corpo tondo, stadio 2 corpo più lungo, stadio 3 testa piccola rispetto a un corpo grosso.
2. **In ogni stadio si nominano i tratti fissi** della colonna "Cosa non cambia mai" (lezione 5 delle prime prove: la talpa evoluta li aveva persi).
3. **Un solo elemento per linea**, col suo colore (tabella in `AMBIENTAZIONE.md`).
4. Tutti i prompt hanno già: vista di tre quarti verso sinistra, niente ombre, sfondo grigio chiaro piatto, riferimento di stile.
5. Le versioni corrotte non sono in questo giro: si fanno dopo, quando le linee carine funzionano.

## Come tenere la stessa creatura da uno stadio all'altro

Cercato il 2026-12-01. **Attenzione:** le pagine della documentazione di Midjourney non si aprivano da qui; quello che segue viene dai riassunti della ricerca, quindi va confermato da te nell'interfaccia.

- La versione di Midjourney predefinita oggi è la **V8.2**. Per tenere lo stesso personaggio c'è l'**Edit Model**: accetta **fino a 4 immagini di riferimento**, si apre dal web (dalla barra di creazione o aprendo un'immagine) oppure con `--edit` su Discord. Sostituisce i vecchi Omni Reference (`--oref`) e Character Reference (`--cref`).
- Lo **Style Reference** (`--sref`) funziona insieme all'Edit Model. Per la V8.2 Midjourney consiglia di descrivere lo stile anche a parole: i nostri prompt lo fanno già.
- **Piano B:** se l'Edit Model non tiene la creatura, aggiungere `--v 7 --oref [link dello stadio 1] --ow 100` al prompt (Omni Reference della V7: una sola immagine, costa il doppio, non va in modalità Fast né Draft). Con `--ow` più basso cambia di più, più alto copia di più.

**Procedura per ogni linea:**

1. **Stadio 1:** prompt normale. Per furetto, talpa e medusa puoi mettere il vecchio concept come riferimento, se la creatura ti piaceva.
2. **Stadio 2:** Edit Model con lo **stadio 1** come riferimento, più il prompt dello stadio 2.
3. **Stadio 3:** Edit Model con **stadio 1 e stadio 2** come riferimenti, più il prompt dello stadio 3.
4. Mandami i 3 PNG scelti: li passo dallo script e ti preparo l'anteprima a 64 px, con i 3 stadi affiancati, per vedere se si leggono come la stessa creatura.

**Ordine consigliato per la prova di fattibilità:** prima **talpa** (quella che era andata peggio) e **lemure** (animale nuovo, con il rischio Pikachu da tenere d'occhio). Se queste due tengono la sagoma nei 3 stadi, si fanno le altre sei.

`[LINK_STILE]` = link Midjourney del **furetto evoluto** (il riferimento di stile scelto). Non è ancora annotato nel progetto: quando me lo mandi lo scrivo qui e in `AMBIENTAZIONE.md`.

---

## 1. Fuoco — Furetto

Lo **stadio 3** è il furetto evoluto delle prime prove, che è anche il riferimento di stile: si può tenere così com'è e generare solo stadio 1 e 2, oppure rifarlo col prompt qui sotto. Le fiamme stanno su coda e zampe, non sul collo e sulla schiena (rischio Quilava). Se le code multiple dello stadio 3 sembrano troppo una volpe a nove code, si passa a una sola coda enorme.

**Stadio 1**

```text
baby fire ferret, tiny chubby round body, oversized head and big shiny eyes, short stubby legs, long slim body, pointed snout, red and orange fur with glowing ember tips, one small flame at the tip of its tail, playful crouching pose, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow --sref [LINK_STILE]
```

**Stadio 2** (riferimento: stadio 1)

```text
the same fire ferret as the reference, grown into a young adult: leaner and longer body, head smaller relative to the body, same pointed snout and red and orange fur, its whole tail is now a long curling flame, small flames flickering on its paws, alert confident pose, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, flames on neck, flames on back --sref [LINK_STILE]
```

**Stadio 3** (riferimenti: stadio 1 e 2)

```text
the same fire ferret as the references, fully grown: large powerful long body, small head relative to the body, same pointed snout and red and orange fur, three long flame tails curling behind it, flaming paws, proud imposing pose but still friendly, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow --sref [LINK_STILE]
```

## 2. Acqua — Medusa

Sempre fluttuante, mai gambe (lezione 4). Tentacoli sottili e separati, niente mantello, niente corona sulla cupola (lezione 6). La medusa evoluta delle prime prove può fare da candidata per lo stadio 3.

**Stadio 1**

```text
baby water jellyfish, tiny round translucent blue dome much bigger than its body, big cute eyes on the dome, four short stubby tentacles, a few small bubbles around it, floating in the air, no legs, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, legs --sref [LINK_STILE]
```

**Stadio 2** (riferimento: stadio 1)

```text
the same water jellyfish as the reference, grown into a young adult: taller translucent blue dome, same cute eyes, a ring of bubbles glowing inside the dome, six long thin separate ribbon tentacles, floating in the air, no legs, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, legs, cape, crown --sref [LINK_STILE]
```

**Stadio 3** (riferimenti: stadio 1 e 2)

```text
the same water jellyfish as the references, fully grown: large translucent blue dome with a rim shaped like a breaking wave, same eyes, many long thin separate tentacles flowing like streams of water, small water droplets orbiting around it, floating in the air, no legs, majestic but still friendly, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, legs, cape, crown --sref [LINK_STILE]
```

## 3. Terra — Talpa

La talpa evoluta delle prime prove era diventata un mucchio di rocce: ogni stadio ripete muso, naso rosa e artigli. Niente trivelle.

**Stadio 1**

```text
baby earth mole, tiny chubby round body, oversized head, long pointed snout with a pink nose, tiny eyes, big oversized front digging claws, ochre and brown fur, a few small sandstone pebbles stuck on its back, sitting pose, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, drill --sref [LINK_STILE]
```

**Stadio 2** (riferimento: stadio 1)

```text
the same earth mole as the reference, grown into a young adult: longer sturdier body, head smaller relative to the body, same long pointed snout with a pink nose and tiny eyes, big front claws now made of smooth stone, flat sandstone plates on its back and the top of its head, ochre and brown fur, digging-ready pose, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, drill --sref [LINK_STILE]
```

**Stadio 3** (riferimenti: stadio 1 e 2)

```text
the same earth mole as the references, fully grown: large hulking body, small head relative to the body, clearly still a mole with the same long pointed snout, pink nose and tiny eyes, huge shovel-shaped stone claws, armor of sandstone plates on its back and shoulders, ochre and brown fur visible between the plates, proud standing pose, still friendly, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, drill, pile of rocks --sref [LINK_STILE]
```

## 4. Natura — Lumaca

Il guscio cresce come un giardino (muschio, fiori, funghi), mai un albero (rischio Torterra).

**Stadio 1**

```text
baby nature snail, tiny soft green body, big cute eyes on two short eyestalks, small round spiral shell covered in moss with one tiny green sprout on top, no legs, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, legs --sref [LINK_STILE]
```

**Stadio 2** (riferimento: stadio 1)

```text
the same nature snail as the reference, grown into a young adult: longer soft green body, same cute eyes on eyestalks, bigger spiral shell covered in thick moss, clover and small white flowers, two leaves at the tips of its eyestalks, no legs, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, legs, tree --sref [LINK_STILE]
```

**Stadio 3** (riferimenti: stadio 1 e 2)

```text
the same nature snail as the references, fully grown: large soft green body, same eyes on long eyestalks, huge spiral shell that is a small garden of moss, mushrooms and one big blooming flower on top, short vines hanging from the shell, no legs, calm majestic pose, still friendly, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, legs, tree --sref [LINK_STILE]
```

## 5. Aria — Colibrì

Azzurrino, più chiaro del blu dell'Acqua. Le ali restano ali di piume, non nuvole (rischio Swablu/Altaria): l'aria si vede nella coda a vortice.

**Stadio 1**

```text
baby air hummingbird, tiny round fluffy body, oversized head and big eyes, short thin beak, small fast wings, pale sky-blue and white feathers, a tiny swirl of wind at its tail, hovering in the air, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, cloud wings --sref [LINK_STILE]
```

**Stadio 2** (riferimento: stadio 1)

```text
the same air hummingbird as the reference, grown into a young adult: sleek slender body, long thin beak, same eyes, pale sky-blue and white feathers, pointed feathered wings, two long tail feathers ending in little wind swirls, hovering in the air, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, cloud wings --sref [LINK_STILE]
```

**Stadio 3** (riferimenti: stadio 1 e 2)

```text
the same air hummingbird as the references, fully grown: larger elegant body, very long thin beak, a feathered crest on its head, broad pointed feathered wings, a long tail of streaming feathers curling into wind swirls, pale sky-blue and white feathers, hovering in the air, proud graceful pose, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, cloud wings --sref [LINK_STILE]
```

## 6. Fulmine — Lemure catta

La coda resta una coda ad anelli con scintille, **mai a forma di fulmine a zigzag** (rischio Pikachu). Pelo grigio e bianco, il giallo dell'elemento negli anelli e nelle scintille.

**Stadio 1**

```text
baby lightning ring-tailed lemur, tiny chubby body, oversized head with huge round eyes, grey and white fur, long ringed tail with bright yellow rings and a small spark at its tip, little hands, sitting pose holding its tail, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, zigzag tail --sref [LINK_STILE]
```

**Stadio 2** (riferimento: stadio 1)

```text
the same lightning ring-tailed lemur as the reference, grown into a young adult: slimmer longer body and limbs, same huge round eyes, grey and white fur standing up with static, very long ringed tail held high with glowing yellow rings crackling with small sparks, crouched ready pose, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, zigzag tail --sref [LINK_STILE]
```

**Stadio 3** (riferimenti: stadio 1 e 2)

```text
the same lightning ring-tailed lemur as the references, fully grown: tall standing lemur with long arms, small head relative to the body, same huge round eyes, a spiky mane of electrified grey and white fur, very long ringed tail curling into a spiral above it with bright yellow rings and arcs of electricity between the rings, proud powerful pose, still friendly, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, zigzag tail --sref [LINK_STILE]
```

## 7. Metallo — Istrice

Gli aculei stanno sulla schiena come una cresta, il corpo non diventa una palla di spine (rischio Ferrothorn, Togedemaru).

**Stadio 1**

```text
baby metal porcupine, tiny chubby round body, oversized head with big eyes and a small snout, short legs, a crest of soft short silver quills on its back, grey fur, sitting pose, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, spiky ball --sref [LINK_STILE]
```

**Stadio 2** (riferimento: stadio 1)

```text
the same metal porcupine as the reference, grown into a young adult: longer sturdier body, same eyes and small snout, the crest of quills on its back is now polished steel spikes, a shiny metal plate on its forehead, grey fur, alert pose, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, spiky ball --sref [LINK_STILE]
```

**Stadio 3** (riferimenti: stadio 1 e 2)

```text
the same metal porcupine as the references, fully grown: large heavy body, small head relative to the body, same eyes and snout, a huge fan of long blade-shaped polished steel quills raised on its back, steel plates on its forehead and shoulders, grey fur, proud defensive pose, still friendly, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, spiky ball --sref [LINK_STILE]
```

## 8. Corruzione — Tarsio

"Carino ma inquietante" (`AMBIENTAZIONE.md`): gli occhi in più crescono con gli stadi. **Rosa acceso**, perché il rosa della Corruzione è vicino al viola dell'orda.

**Stadio 1**

```text
baby corruption tarsier, tiny fluffy body, oversized head with two enormous round eyes, big round ears, long thin fingers, thin tail, hot pink and cream fur, a closed third eye on its forehead, clinging pose, cute but slightly unsettling, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, purple --sref [LINK_STILE]
```

**Stadio 2** (riferimento: stadio 1)

```text
the same corruption tarsier as the reference, grown into a young adult: slimmer body with longer limbs, same two enormous round eyes and big ears, the third eye on its forehead is now open, hot pink spots on its cream fur, a small extra eye at the tip of its thin tail, long thin fingers, crouching pose, cute but unsettling, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, purple --sref [LINK_STILE]
```

**Stadio 3** (riferimenti: stadio 1 e 2)

```text
the same corruption tarsier as the references, fully grown: tall slender body standing upright, same two enormous round eyes and big ears, an open third eye on its forehead, several small extra eyes along its ears and its long thin tail, hot pink markings on cream fur, very long thin fingers, calm eerie pose, cute but unsettling, pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow, purple --sref [LINK_STILE]
```

---

## Domande aperte

- [ ] Gli animali vanno bene? Alternative già pensate: Metallo pangolino con squame d'acciaio (rischio Sandshrew di Alola), Natura riccio con aculei di foglie.
- [ ] A che misura vanno gli stadi nel gioco? Il design dice mostri 64 px, élite 96, boss 160, ma le evoluzioni sono fuori dal prototipo e non hanno una misura.
- [ ] L'orda: usa solo lo stadio 1 corrotto, o anche stadi 2 e 3 (per esempio come élite)? Decide quante versioni corrotte servono.
- [ ] Le 8 linee diventano il nuovo roster al posto dei 6 nomi del folklore? Tocca `DESIGN.md` (il roster è da 6, uno per coppia di elementi; queste linee hanno un elemento solo).
- [ ] Nomi delle creature.
- [ ] Link Midjourney del furetto evoluto (`[LINK_STILE]`).
