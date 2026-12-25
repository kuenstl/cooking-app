class_name Phrases
extends RefCounted
## Texts that do not belong to a recipe. The key is also the name of the voice file.

const TEXTS: Dictionary[String, String] = {
	"kueche_begruessung": "Servus! Was kochen wir heute?",
	"pickerl_bekommen": "Du hast ein Pickerl für dein Kochbuch bekommen!",
	"pickerl_und_rezept": "Ein Pickerl! Und ein neues Rezept für dich!",
	"noch_zugedeckt": "Koch zuerst etwas anderes. Dann decken wir das auf!",
	"karte_einleitung": "So machst du es in echt. Hol dir einen Erwachsenen dazu!",
	"kochbuch_offen": "Das ist dein Kochbuch!",
	"mit_erwachsenen": "Mit Erwachsenen",
	"du_brauchst": "Du brauchst:",
}

static func text(key: String) -> String:
	return TEXTS.get(key, "")
