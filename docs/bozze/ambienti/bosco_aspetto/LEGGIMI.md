# L'aspetto del Bosco vecchio di notte: tre bozze (2026-12-28)

Davide, dopo aver giocato la notte nel Bosco: "incredibile, molto bello anche se sicuramente è da migliorare", e da migliorare è "l'aspetto del bosco". **Ha scelto la B** ("Sì direi B", 2026-12-28), che ora è nel gioco (Modalità, L). A e C restano qui, per altre regioni. I sorgenti si rifacevano agli shader di prima: adesso `shaders.py` si ferma.

Foto dal motore, stessi posti, stessa telecamera: sentiero a 20 gradi, sottobosco a 45, e lo stesso posto con 170 nemici.

- `0_oggi.jpg`: com'è adesso.
- `1_antico.jpg`, **A. Antico**: verde e freddo, muschio su sassi e tronchi, felci alte, foschia bassa.
- `2_luci.jpg`, **B. Luci nella notte**: blu, raggi di luna, funghi che fanno luce, lucciole.
- `3_autunno.jpg`, **C. Autunno**: chiome arancioni, foglie cadute, tronchi scuri, luna calda.

In comune a tutte e tre: foglie cadute vere al posto dei quadratini, terriccio sotto le chiome, sentiero coi sassi, cespugli di rami al posto delle palle, tronchi caduti, ceppi, sassi, funghi, otto piante in più (due non usate). Le piante alte stanno sotto gli alberi e si abbassano attorno al domatore, così si vede sempre.

Per rifarle (in `sorgenti/`): `python3 sheet.py; python3 props.py; python3 shaders.py`, poi `./go.sh "1 --spots=a:-300:-120,b:-352:-80 --tilt=20,45"` (il primo numero è la bozza; `--horde=170 --wait=6` mette i nemici). Quello che scrivono non va committato. Usano gli shader del gioco cambiando righe precise: se quelli cambiano, `shaders.py` si ferma e dice dove.

Da misurare prima di costruire: quanto pesa sul PC di Davide (qui non c'è una scheda video vera).
