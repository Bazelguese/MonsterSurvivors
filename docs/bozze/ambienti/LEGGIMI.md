# Dieci ambienti: idee e prime bozze

2026-12-28. Chiesto da Davide: "passiamo agli ambienti, ovviamente partiamo da idee, bozze e poi valutiamo". **Sono tutte proposte di Claude, da giudicare**: niente è nel gioco, e regole e nomi sono spunti, non decisioni.

Il filo comune viene dall'hub: un ambiente naturale bello, e dentro **una cosa sola che non ci dovrebbe stare**, come se fosse caduta dal cortile. Quella cosa non si spiega mai. Ogni luogo ha anche una regola che cambia come si gioca, se no sarebbe solo un altro colore del terreno.

Tavole: `tavola_1.jpg` (1-6), `tavola_2.jpg` (7-10).

| | Luogo | Elemento | La cosa fuori posto | Come cambierebbe la partita | Quanto costa farlo |
|---|---|---|---|---|---|
| 1 | Il lago dei lampioni | Acqua | lampioni accesi in mezzo all'acqua bassa | lontano dalle luci i nemici si vedono solo nel riflesso | medio: piatto e aperto, ma il riflesso con l'orda è da provare |
| 2 | La foresta delle scale | Natura | una scala antincendio attorno a un tronco, con una porta in cima | i tronchi fanno corridoi; dalle porte sugli alberi scendono i nemici | alto: tanti ostacoli |
| 3 | Il vulcano con l'ascensore | Fuoco | un ascensore coi cavi che salgono nel nulla | la lava si sposta e cambia le strade; l'ascensore si apre e porta un élite | alto: la strada dell'orda cambia mentre si gioca |
| 4 | L'altopiano dei panni stesi | Aria | cappotti con la sciarpa ocra, uguali a quello del domatore | il vento spinge tutti; i cappotti girano un attimo prima e dicono da che parte | alto se sono isole separate, basso se è un pianoro solo |
| 5 | Il cratere degli schermi | Metallo | un mucchio di televisori: in ognuno c'è il domatore di spalle | ogni tanto il meteorite tira tutti verso il centro | basso: una conca aperta |
| 6 | La neve e la finestra accesa | da decidere | un pezzo di facciata con qualcuno alla finestra | le orme restano e dicono da dove arriva l'orda; la bufera le cancella | medio: tante orme insieme |
| 7 | La palude del bagno | Acqua e Natura | un angolo di bagno piastrellato, la lampadina appesa al cielo | l'acqua rallenta chi cammina, i passaggi asciutti sono stretti | medio: acqua e radici come nel canyon |
| 8 | La costa delle porte | Acqua e Aria | una fila di porte che entra in mare, una accesa | la marea sale e scende: il campo si stringe e si allarga | alto: il bordo del campo si muove |
| 9 | Il campo del letto | Natura | un letto rifatto con la lampada accesa | il grano è alto: l'orda non si vede, si vede il grano che si muove | medio: piatto, ma tantissima erba |
| 10 | La grotta del distributore | Terra | un distributore di bibite acceso | si vede solo vicino alle luci; i funghi si accendono dove passi | medio: la telecamera sotto un soffitto è da risolvere |

"Quanto costa" è una stima di Claude leggendo com'è fatto il gioco oggi, non una misura.

Da dove vengono: lago, palude, foresta, vulcano, altopiano e cratere erano già fra gli ambienti scelti da Davide (`docs/IDEE_MONDO.md`, sezione 4). Neve, costa, campo e grotta li aggiunge Claude. Brughiera (Fulmine) e canyon (Terra) ci sono già.

**Da quale partirebbe Claude:** dal lago (1), poi dal cratere (5) e dal campo (9): sono aperti, quindi l'orda ci si muove come oggi, e fra loro sono molto diversi.

## Rifare le tavole

    xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --fixed-fps 60 --path . --resolution 1920x1080 --script $PWD/docs/bozze/ambienti/sorgenti/ambienti.gd -- <cartella>/ lago,foresta

I nomi sono lago, foresta, vulcano, altopiano, cratere, neve, palude, marea, prato, grotta. Usa gli attrezzi di `docs/bozze/hub/sorgenti/hub.gd`. Usa e getta: per il gioco si rifà tutto coi forni.
