# Brughiera C7: la squadra offerta e il posto in più

Autorizzato da Davide il 2026-12-24 ("Procedi nell'ordine che preferisci"). Progetto: `docs/PIANO_ZONE.md`, sezione 3.

## Decisioni di Davide (2026-12-24)

- Le tre creature offerte si possono cambiare **una volta a partita**.
- **Via il danno per classe** (Cacciatore ×1,5, Specialista ×0,75), in tutto il gioco. I bonus delle classi staranno altrove: "ci penso dopo", Claude porta proposte per tutte e tre.
- Ogni classe può trovare un posto. Al massimo **4 in campo e 6 in tutto**.

## Scelte di Claude, da confermare

- Lo Specialista ha già 6 posti (4+2): per poterne trovare uno, **nella brughiera parte con uno solo in riserva** (4+1). Nella partita normale resta 4+2.
- Un premio "Un posto in più" per ogni posto che manca ad arrivare a 6: due per il Cacciatore, uno per Stratega e Specialista. La Cura c'è sempre; gli altri premi si sorteggiano fra i quattro che restano.
- Riserva al massimo 3 (così la tabella del progetto: 4+2 oppure 3+3).
- In campo entra subito il primo della riserva. Se è vuota il posto resta libero e lo riempie il prossimo patto.
- Ogni offerta ha passiva a caso (si legge prima di scegliere); poi si scelgono le 2 mosse d'inizio, come nel patto.
- R ricomincia con lo stesso primo mostro e la stessa classe, ma con offerte nuove. Dalla prima offerta con Esc si torna a cambiare il primo mostro.
- Il duello: tolto il danno per classe, la forza dei colpi sui mostri passa da 4/7/10 a 3/7/14 con 2/3/4 mostri, perché resti difficile uguale.

## Pezzi

| File | Cosa fa |
| --- | --- |
| `scripts/ui/squad_select.gd` | Quanti se ne scelgono (`_picks_for`) e le scritte diventano funzioni da cambiare; niente cambia nel gioco |
| `scripts/zones_spike/zones_squad_select.gd` | `ZonesSquadSelect`: solo il primo mostro, poi le offerte (`offers` spento = come nel gioco, per le prove) |
| `scripts/zones_spike/zones_offers.gd` | Le regole: chi viene offerto, dal codice; la rimescolata; la squadra finita |
| `scripts/zones_spike/zones_offer_screen.gd` | La schermata: tre offerte, poi le mosse |
| `scripts/zones_spike/zones_draw.gd` | Il codice nasce prima della squadra (`code_drawn`); quanti "posti in più" |
| `scripts/systems/reserve.gd`, `reserve_config.gd` | `on_place_gifted`, posti vuoti in campo, limiti (`data/config/zones_reserve.tres`) |
| `scripts/systems/squad.gd` | Un mostro che entra in un posto nuovo |
| `zones_prizes.gd`, `zones_prize_data.gd`, `zones_prize_screen.gd` | Il premio e la sua scelta |

## Prove

Scena nuova `test_zones_squad.tscn`, una classe per lancio con `--class=0|1|2` (offerte per tutti gli 8 primi mostri e le 3 classi, rimescolata, ritorno indietro, posti con le 3 classi, posto vuoto e patto, duello con 4), foto con `--shots=<cartella>`, partite automatiche con `--offers`, e le prove di classi, riserva, schermata della squadra.
