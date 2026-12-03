---
name: video-di-riferimento
description: Guardare un video che Davide manda come link (reel di Instagram, TikTok, post con video, trailer). Da usare SUBITO ogni volta che in un messaggio c'è un link a un video, prima di rispondere e senza chiedere a Davide di scaricarlo.
---

# Video di riferimento

Davide manda spesso link a video (soprattutto reel di Instagram) come riferimento. Vanno guardati davvero, subito, senza chiedergli niente.

## Cosa fare

1. Lancia lo script del progetto, con una cartella nuova dentro lo scratchpad:

   ```bash
   node tools/video_frames.js "<link>" "<scratchpad>/rif_<nome>"
   ```

2. Leggi `caption.txt` (didascalia, autore, spesso il nome del gioco o del sito).
3. Guarda ogni `sheet_NN.jpg` con lo strumento Read: sono i fotogrammi, uno al secondo, 21 per foglio.
4. Per vedere un movimento da vicino, estrai più fotogrammi di quel tratto:

   ```bash
   ffmpeg -v error -y -ss <secondo> -t 2 -i video.mp4 -vf "fps=10,scale=480:-2,tile=5x4" zoom.jpg
   ```

5. Se la didascalia nomina un sito, un gioco o una libreria, aprili: spesso il materiale vero sta lì.
6. Scrivi nel diario (`docs/DIARIO.md`) cosa mostra il video e cosa ne hai ricavato.

## Cosa NON fare

- **Non usare `yt-dlp` né `curl` su Instagram.** Rispondono "serve il login" anche quando il video è pubblico. Il browser dello script invece lo vede, perché apre la pagina come un visitatore normale.
- Non dire a Davide "non riesco a vederlo" prima di aver provato lo script.
- Non lavorare "alla cieca" su un riferimento che non hai visto.

## Se non funziona

- **Errore di rete (403, host non permesso):** l'ambiente cloud blocca il sito. Chiedi il permesso con lo strumento dell'ambiente (`update_environment`), poi riprova. I video di Instagram stanno su server `scontent-*.cdninstagram.com` il cui nome cambia: serve la rete senza limiti.
- **"Nessun video trovato":** la pagina non lo mostra senza login (profilo privato, video rimosso). Solo a quel punto chiedi a Davide il file o degli screenshot, dicendogli in una riga perché.

## Com'è andata la prima volta (2026-12-03)

Il reel `instagram.com/reel/DgTtfWuB5-a/` sembrava bloccato: `yt-dlp` chiedeva il login. Era pubblico: con Playwright si vedeva subito. Mostrava gli effetti in pixel art di pixelfx (patch.gg).
