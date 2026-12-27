class_name SettingsConfig
extends Resource
## Le voci delle opzioni, nell'ordine in cui si leggono, e quanto pesa ognuna.
## I valori veri sono in data/config/settings.tres.

@export var settings: Array[SettingData] = []
## Dove restano salvate.
@export var path: String = "user://opzioni.cfg"
## Volume: decibel in più ogni volta che il numero diventa dieci volte più grande del
## valore di partenza (0 = muto).
@export var volume_curve: float = 40.0


func find(id: StringName) -> SettingData:
	for setting: SettingData in settings:
		if setting.id == id:
			return setting
	return null
