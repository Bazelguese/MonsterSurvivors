class_name PassiveData
extends Resource
## Una passiva di un mostro: un effetto sempre acceso, che non si lancia e non è
## una statistica. Ogni stadio di un mostro ne offre 2 fra cui scegliere (vedi
## DESIGN.md, "I mostri"). Per ora solo nome e descrizione: gli effetti
## arrivano con il passo 23 del piano.

@export var display_name: String = ""
## La frase che si legge quando si sceglie la passiva.
@export_multiline var description: String = ""
