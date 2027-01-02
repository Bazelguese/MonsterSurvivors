# Come si fa un trailer

Ricerca del 2027-01-02, chiesta da Davide dopo la terza stesura: "gli spezzoni devono essere distribuiti, fai un po' di ricerca su come si fa un trailer e poi rifallo". Da leggere prima di montarne un altro.

## L'errore che avevamo fatto

Un blocco per argomento: tutto il lago, tutta la scelta, tutti i mostri, tutte le mosse, tutti i luoghi. È l'elenco delle cose che ci sono ("bullet point trailer"), e chi guarda sa sempre cosa viene dopo.

## Le regole

1. **Montare a onde.** Si mettono in ordine le cose da mostrare, dalla più semplice alla più spettacolare, e non si mostrano in fila: ogni onda ne prende qualcuna bassa e qualcuna alta, e la dopo arriva più su. Le stesse cose tornano, ogni volta più grandi. Due inquadrature vicine devono essere diverse per colore, misura e argomento. ([Derek Lieu, Editing a game trailer in waves](https://www.derek-lieu.com/blog/2023/1/14/editing-a-game-trailer-in-waves))
2. **Salite e discese.** Un trailer emozionante dall'inizio alla fine non emoziona: il momento piano serve a far sembrare alto quello dopo. ([PC Gamer](https://www.pcgamer.com/the-art-of-making-effective-game-trailers), [Trailer Trash](https://trailertrash.pages.dev/anatomy-of-a-trailer/))
3. **Un gancio subito**, senza loghi, poi ci si calma apposta. ([PC Gamer](https://www.pcgamer.com/the-art-of-making-effective-game-trailers))
4. **La cosa che ha solo il nostro gioco si spiega bene, una volta**, presto, con calma; dopo ci si aggiunge sopra. ([Derek Lieu, Sheepherds](https://www.derek-lieu.com/blog/2026/8/4/game-trailer-makeover-sheepherds))
5. **Un filo solo**, che torna: una frase, una domanda, un pezzo di musica. Ogni domanda si fa e non si risponde. ([Sundance](https://www.sundance.org/blogs/an-industry-insiders-top-tips-on-cutting-a-trailer-3/))
6. **Inquadrature di lunghezza diversa**, di norma uno o due secondi, e sempre più corte verso la fine. ([Jonny Elwyn](https://jonnyelwyn.co.uk/film-and-video-editing/how-to-edit-a-movie-trailer/))
7. **Il silenzio prima del finale**, poi il montaggio più fitto, lo stacco al nero, il titolo.
8. **Dopo il titolo un'ultima cosa**, la più forte o la più strana.
9. **Dire ogni cosa una volta sola**, e fermarsi prima che stanchi: 1:30-2:30 in tutto.

## Misurati sui trailer veri

Presi dalla pagina Steam e contati taglio per taglio (i tagli li trova un programma dalle differenze fra i fotogrammi: qualcuno gli sfugge).

| Trailer | Durata | Inquadrature | Durata a metà classifica | Tagli in ogni sesto |
|---|---|---|---|---|
| Persona 5 Royal, lancio | 1:55 | 98 | 0,87 s | 9, 24, 23, 9, 15, 18 |
| Metaphor: ReFantazio, primo | 1:45 | 79 | 0,73 s | 7, 7, 17, 12, 27, 9 |
| Cassette Beasts, lancio | 1:23 | 49 | 0,80 s | 12, 9, 4, 10, 11, 3 |
| Hades, lancio | 1:26 | 37 | 1,53 s | 9, 4, 7, 6, 4, 7 |
| Cult of the Lamb, lancio | 1:23 | 36 | 1,47 s | 10, 5, 6, 5, 6, 4 |
| Clair Obscur, lancio | 2:18 | 31 | 2,13 s | 5, 2, 7, 7, 10, 0 |

In Persona 5 Royal combattimento, città, personaggi e colpi speciali stanno in tutti e tre i terzi, e c'è un nero vero a metà. In Metaphor si passa da film a gioco ogni pochi secondi, e quasi un terzo dei tagli sta nei venti secondi prima del titolo.

## Come le abbiamo usate (quarta stesura, `tagli3.py` e `musica3.py`)

Il filo sono **le domande sul lago**: aprono ogni onda e non hanno risposta.

| Battute | Cosa | Domanda |
|---|---|---|
| 0-4 | Il gancio: l'orda, un colpo, un boss, il nero | |
| 4-28 | Prima onda: chi sei, chi viene con te; finisce col tempo che si ferma, spiegato una volta | Ami qualcuno in questo mondo? |
| 28-47 | Seconda onda: quello che nasce fra loro (mosse che si uniscono, chi si aiuta, il patto, chi evolve) | Con quale colore descriveresti questo qualcuno? |
| 47-68 | Terza onda: la paura (i boss, il duello, l'All-Out) | Cosa ti fa più paura? |
| 68-70 | Silenzio | Se chi ami diventasse un mostro, sapresti ancora chi è? |
| 70-79 | Tutto insieme: mezze battute, quarti, ottavi | |
| 79,5-83 | Il nome | |
| 83-86 | Dopo il titolo | Chi viene con te? |

`python3 tagli3.py` scrive quanto ogni argomento c'è in ogni onda, e si lamenta se uno resta in blocco per tre battute di fila.
