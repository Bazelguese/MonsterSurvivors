class_name DuelOpeningData
extends Resource
## Uno stato comune in cui una mossa che prepara lascia il boss fino alla fine
## del round (docs/PIANO_CLASSI.md, sezione 2): non è di un elemento, così ogni
## mostro può aprire la chiusura di un altro. Chi lascia cosa sta nel campo
## "opening" delle mosse; la tabella è in tools/duel_openings.py.

## Com'è il boss: "lo lascia spiazzato".
@export var display_name: String = ""
## Nella casella di chi l'ha fatto: "l'ha spiazzato".
@export var done_text: String = ""
@export var color: Color = Color.WHITE
