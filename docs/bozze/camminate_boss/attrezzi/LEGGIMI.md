# Attrezzi delle tre camminate (usa e getta)

Servono solo a rifare questi filmati: il gioco non li usa e Godot non guarda in questa cartella.

Non ci sono ossa. A ogni fotogramma la figura si rifà da capo, con lo stesso numero di punti e lo stesso tessuto: così si prova un movimento senza costruire lo scheletro. **Per il gioco non va bene**: il modello vero avrà lo scheletro, come L'ultimo domatore.

- `moving.py`: gli attrezzi (passi che non scivolano: `Steps`; valori nel tempo: `K`; braccia e gambe: `ik`). Usa `kit.py`, `quiet.py`, `third.py`, `wrong.py`, `capofila.py`, `padrone.py`, `cercatore.py` e `boss.gdshader` delle bozze di prima.
- `w_capofila.py`, `w_padrone.py`, `w_cercatore.py`: il corpo coi suoi movimenti, il copione e la camera. I tempi dei passi (`walk`, `crawl`, `trot`) sono letti anche dal suono.
- `passi.gd.txt`: la scena che li fotografa nella radura. Va in una cartella `_bozza/` del progetto, con una scena `passi.tscn` che ha solo questo script, e poi si cancella.
- `prova.sh nome uscita colonne istanti...`: un foglio con pochi istanti (dieci secondi; con `Q=1` davanti rifà anche i colori, in fretta). `python3 w_nome.py bake calm` e `bake split` = colori definitivi. `tutto.sh nome fotogrammi`: il filmato intero, circa un minuto.

- `salti.py nome`: cerca gli scatti (un punto che salta fra un fotogramma e l'altro) e chi finisce sotto terra.

I percorsi dentro gli script sono quelli della sessione in cui sono nati.
