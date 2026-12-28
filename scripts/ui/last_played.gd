class_name LastPlayed
extends RefCounted
## Chi si è scelto l'ultima volta, finché il gioco è aperto: lo scrive la prima schermata (SquadSelect),
## lo leggono le scene che non ce l'hanno (titolo, caricamento, duello di prova, hub).

static var tamer_class: ClassData
static var look: TamerLook
## Lo scheletro del primo mostro (il file).
static var runner: String = ""
