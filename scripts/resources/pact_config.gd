class_name PactConfig
extends Resource
## Numeri del patto di reclutamento (sistema PactSystem). I valori veri sono
## in data/config/pact.tres.

## Il patto si può fare se il centro del domatore è entro tante unità dal
## corpo dell'élite sconfitto.
@export var radius: float = 0.0
## Quante offerte pesca ogni patto (diverse fra loro).
@export var offer_count: int = 0
## L'elenco da cui si pescano le offerte.
@export var offers: Array[PactOfferData] = []
