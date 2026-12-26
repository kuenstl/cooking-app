# Meine kleine Küche

Ein Kochspiel für ein Kind ab etwa 7 Jahren. Es lernt echte Gerichte aus Österreich und
ein paar aus Italien, die bei uns genauso auf den Tisch kommen, mit Fingergesten.
Privat, ohne Internet, ohne Werbung, ohne Zeitdruck und ohne Verlieren.

Diese Gerichte sind fertig: **Liptauer, Erdäpfelsalat,
Palatschinken, Frittatensuppe, Grießnockerlsuppe, Kaiserschmarrn, Kasnocken, Wiener Schnitzel,
Marillenknödel, Vanillekipferl, Apfelstrudel, Semmelknödel, Gulasch, Mohnnudeln, Stephaniebraten,
Blechpizza, Spaghetti Bolognese, Lasagne** und **Striezel**. Gegessen wird mit Bär Poldi.

- Gebaut mit Godot 4.8 und GDScript
- Für das Samsung Galaxy Tab A11+ (11 Zoll, 1920x1200, Querformat)
- Die Regeln für die Weiterentwicklung stehen in [CLAUDE.md](CLAUDE.md)

## 1. In Godot öffnen

1. **Godot 4.8 stable** (Standard, nicht .NET) von godotengine.org laden und entpacken.
2. Godot starten, **Import** wählen und die Datei `project.godot` aus diesem Ordner öffnen.
3. Beim ersten Öffnen importiert Godot alle Bilder und Töne. Fehlermeldungen zur Schrift in diesem ersten Durchlauf
   sind normal und kommen danach nicht wieder.

## 2. Auf Ubuntu testen

**F5** startet das Spiel. Die Maus ist der Finger: klicken heißt tippen, mit gedrückter linker Taste ziehen heißt wischen.
**Esc** entspricht der Zurück-Taste am Tablet.

**Vorlesen auf Ubuntu:** Falls nichts zu hören ist, fehlt meist die deutsche Computerstimme:

```bash
sudo apt install speech-dispatcher speech-dispatcher-espeak-ng
spd-say -l de "Servus!"      # Hörprobe
```

Die Stimme klingt blechern. Das Spiel braucht sie nur, wenn eine Datei in `audio/voice/` fehlt (Punkt 5).

**Automatische Prüfung** (prüft Dateien und jede Geste und spielt jedes Gericht durch, dauert etwa eine Minute):

```bash
tests/run_all.sh /pfad/zu/godot
```

**Spielstand löschen:** In Godot **Project > Open User Data Folder** und dort `fortschritt.json` löschen.

## 3. Per USB auf das Tablet

### Einmalig am Computer
1. **Project > Setup Android Build...** wählen. Godot 4.8 lädt Java und das Android-SDK selbst herunter.
2. **Editor > Manage Export Templates...** öffnen und die Vorlagen für 4.8 herunterladen.
3. **Project > Install Android Build Template...** wählen. Das legt den Ordner `android/` an.

### Einmalig am Tablet
Die Menünamen können je nach Version leicht anders heißen.

1. **Einstellungen > Telefoninfo/Tablet-Info > Softwareinformationen**: siebenmal auf **Buildnummer** tippen.
2. **Einstellungen > Entwickleroptionen**: **USB-Debugging** einschalten.
3. Lässt sich das nicht einschalten oder wird die Installation blockiert:
   **Einstellungen > Sicherheit und Datenschutz > Automatische Sperre** vorübergehend ausschalten.
4. Deutsche Stimme prüfen: In den Einstellungen nach **Text-zu-Sprache** (oder „Sprachausgabe“) suchen, Deutsch wählen,
   die Sprachdaten herunterladen und die Hörprobe abspielen. Das geht nur mit WLAN, danach braucht das Spiel kein Internet.

### Jedes Mal
1. **Project > Export... > Android > Export Project...**, **Export With Debug** angehakt lassen,
   als `build/kueche.apk` speichern. Der erste Export dauert länger, weil Godot Bauteile aus dem Internet lädt.
2. Tablet anstecken und am Tablet **USB-Debugging zulassen** bestätigen.
3. Installieren:

```bash
adb=~/.local/share/godot/android-sdk/platform-tools/adb   # oder der SDK-Pfad aus Editor > Editor Settings > Export > Android
$adb devices                          # das Tablet muss als "device" erscheinen
$adb install -r build/kueche.apk      # -r behält die gesammelten Pickerl
```

- Steht bei `devices` „no permissions“: `sudo apt install android-sdk-platform-tools-common`, dann neu anstecken.
- Meldet `install` eine andere Signatur, wurde die App mit einem anderen Computer gebaut. Dann muss sie zuerst
  deinstalliert werden. Dabei gehen die Pickerl verloren.
- Danach USB-Debugging wieder aus- und die automatische Sperre wieder einschalten.

> **Nicht den Android-Knopf rechts oben in Godot verwenden.** Mit „Deploy with Remote Debug“ fügt Godot von selbst
> die Berechtigung INTERNET hinzu. Die exportierte APK hat **keine einzige Berechtigung**. Nachprüfen:
>
> ```bash
> ~/.local/share/godot/android-sdk/build-tools/36.1.0/aapt2 dump permissions build/kueche.apk
> ```
>
> Es darf nur die Zeile `package: ...` erscheinen.

## 4. Bilder durch Zeichnungen ersetzen

Alle Bilder liegen in `art/`. **Gleicher Dateiname, fertig.** Die `.import`-Dateien daneben bitte liegen lassen.

1. Zeichnung mit kräftigen Farben auf weißes Papier malen und scannen oder gerade von oben fotografieren.
2. In GIMP den Hintergrund durchsichtig machen: **Ebene > Transparenz > Alphakanal hinzufügen**, mit dem Zauberstab das
   Weiß **außen herum** wählen, **Entf** drücken. Dann knapp zuschneiden: **Bild > Auf Inhalt zuschneiden**.
3. Als PNG unter dem alten Namen nach `art/` exportieren.
4. Zu Godot wechseln, kurz warten, F5 drücken. Fürs Tablet neu exportieren.

Größe und Form sind egal, das Spiel passt jedes Bild ein und verkleinert große Scans.

| Datei | Was es ist | Gut zu wissen |
|---|---|---|
| `brot` | Brotscheibe | Ihre Form bestimmt, wo der Liptauer hinkommt |
| `schnittlauch` | ganzer Bund | Quer liegend |
| `schuessel_schnittlauch`, `schnittlauch_prise`, `schnittlauch_ringerl` | Schüssel, Prise, ein Ringerl | |
| `messer`, `buttermesser` | Messer | Spitze nach oben |
| `brett` | Schneidbrett | Quer |
| `butterstueck`, `topfen`, `essig`, `oel`, `suppe`, `mehl`, `milch`, `marmelade`, `griess`, `kaese`, `zwiebel`, `zitrone`, `marille`, `nuesse`, `vanille`, `apfel`, `zimt`, `semmel`, `petersilie`, `mohn`, `germ`, `paradeiser`, `karotte`, `parmesan`, `faschiertes_teller`, `sugo_schuessel` | Zutaten | |
| `schuessel`, `topf`, `suppentopf`, `teller` | Schüssel, Töpfe, Teller | Genau von oben gezeichnet |
| `..._in_schuessel`, `..._im_topf`, `palatschinken_am_teller` | Inhalt | Liegt genau auf der Schüssel oder dem Topf. Gleiche Bildgröße, mit durchsichtigem Rand |
| `erdapfel` | ganz, mit Schale | Quer liegend |
| `erdapfel_geschaelt`, `erdapfel_scheiben` | geschält, geschnitten | Gleiche Bildgröße und Form wie das ganze Stück |
| `gurkerl`, `gurkerl_geschnitten` | Essiggurkerl ganz und geschnitten | Beide in gleicher Bildgröße |
| `erdapfelschale`, `tropfen`, `milchtropfen`, `teigtropfen`, `suppentropfen`, `zitronentropfen`, `schaumblase`, `zuckerstaub`, `nocke`, `kaesefaden`, `zwiebelringerl`, `apfelstueck` | kleine Teile, die fallen | |
| `liptauer` | Aufstrich auf dem Brot | Gleiche Bildgröße wie `brot` |
| `paprikapulver`, `paprika_prise`, `paprika_stauberl` | Schüssel, Prise, ein Stauberl | |
| `kochloeffel` | Kochlöffel | Löffel nach oben |
| `schaeler` | Sparschäler | Klinge nach oben |
| `regal` | Regal in der Küche | Quer. Die Gerichte stehen auf der Oberkante, die Schilder hängen vorne drauf |
| `glocke` | Speiseglocke mit Fragezeichen | Steht für das nächste Gericht, das noch zugedeckt ist |
| `buch_offen`, `pickerl_platz` | offenes Kochbuch, leerer Platz für ein Pickerl | |
| `krug`, `krug_teig`, `krug_suppe` | Krüge | Ausguss nach rechts |
| `ei`, `ei_sprung`, `ei_offen`, `dotter` | Ei ganz, angeschlagen, offen, Dotter | `ei` und `ei_sprung` in gleicher Bildgröße |
| `schuessel_rot`, `schuessel_teig` | Zweite Schüssel fürs Eiklar, Schüssel mit Teig | Rot, damit man die beiden nicht verwechselt |
| `ei_haelfte`, `dotter_rein`, `eiklartropfen` | Halbe Eierschale, Dotter ohne Eiklar, Tropfen | Zum Eiertrennen. Die Schale ist oben offen |
| `pfanne`, `palatschinke_hell`, `palatschinke`, `marmelade_gestrichen` | Pfanne und was darin oder darauf liegt | Alle vier in gleicher Bildgröße, damit alles übereinander passt |
| `rolle_hoch`, `palatschinke_rolle`, `palatschinke_rolle_marmelade` | gerollte Palatschinke | `rolle_hoch` hochkant, die anderen quer |
| `frittaten_geschnitten`, `frittaten` | geschnittene Rolle, ein Häufchen Frittaten | `frittaten_geschnitten` in gleicher Bildgröße wie `palatschinke_rolle` |
| `schmarrn_hell`, `schmarrn_ganz`, `schmarrn_stuecke` | Schmarrn hell, gebacken, zerrissen | Gleiche Bildgröße wie `pfanne`, in der Mitte |
| `nocken_in_pfanne`, `zwiebel_hell_in_pfanne`, `zwiebel_in_pfanne`, `schmalz_in_pfanne`, `schnitzel_hell_in_pfanne`, `schnitzel_in_pfanne`, `nudeln_hell_in_pfanne`, `nudeln_mohn_in_pfanne`, `kaese_auf_nocken`, `zwiebel_auf_nocken` | Was in der Pfanne liegt | Gleiche Bildgröße wie `pfanne` |
| `schnitzel_dick`, `schnitzel_roh`, `schnitzel_mehl`, `schnitzel_ei`, `schnitzel_paniert`, `schnitzel_fertig` | Schnitzel vom Fleisch bis zum fertigen Schnitzel | Alle in gleicher Bildgröße |
| `teller_mehl`, `teller_ei`, `teller_broesel` | drei Teller zum Panieren | Alle in gleicher Bildgröße |
| `..._am_teller` | Schmarrn, Zucker, Schnitzel, Zitronensaft, Knödel, Kipferl, Strudel, Petersilie, Gulasch, Semmel, Nudeln, Braten, Saft, Spaghetti, Sugo, Parmesan, Striezel | Gleiche Bildgröße wie `teller` |
| `nockenteig`, `nockenhobel`, `reibe` | Teigkugel, Hobel für Nocken, Käsereibe | Hobel und Reibe hochkant |
| `teigfleck`, `marille_auf_teig`, `knoedel_roh` | runder Teig, Marille darauf, rohes Knödel | `teigfleck` und `marille_auf_teig` in gleicher Bildgröße, quadratisch |
| `broesel_in_pfanne`, `knoedel_hell_in_pfanne`, `knoedel_in_pfanne` | Brösel und Knödel in der Pfanne | Gleiche Bildgröße wie `pfanne` |
| `muerbteig_broeselig`, `muerbteig`, `strudelteig_broeselig`, `strudelteig_kugel` | Teige vor und nach dem Kneten | Gleiche Bildgröße, gleicher Umriss |
| `teigrolle`, `kipferl_teig` | gerade Teigrolle, rohes Kipferl | `teigrolle` quer und gerade, das Spiel biegt sie selbst |
| `blech`, `kipferl_am_blech`, `kipferl_blech_roh`, `kipferl_blech_fertig`, `strudel_blech_roh`, `strudel_blech_fertig` | Backblech leer und voll | Alle in gleicher Bildgröße |
| `rohr_offen`, `rohr_zu` | Backrohr offen, nur die geschlossene Tür | Gleiche Bildgröße, das Fenster der Tür durchsichtig |
| `strudeltuch`, `strudelteig_dick`, `strudelteig_duenn`, `apfelfuelle` | Tuch, Teig dick und dünn, Fülle | Alle in gleicher Bildgröße, `strudelteig_duenn` halb durchsichtig |
| `strudel_hoch`, `strudel_roh` | gerollter Strudel | `strudel_hoch` hochkant, `strudel_roh` quer |
| `aepfel_geschaelt`, `aepfel_geschnitten`, `zwiebel_geschaelt`, `zwiebel_geschnitten` | Äpfel und Zwiebel vor und nach dem Schneiden | Gleiche Bildgröße, quer |
| `schneebesen`, `gabel`, `fleischklopfer` | Werkzeuge | Kopf nach oben |
| `nockerl_teig`, `nockerl` | Teigpatzen und fertiges Nockerl | Beide in gleicher Bildgröße |
| `loeffel` | Löffel | Löffel nach oben |
| `baer_froh`, `baer_offen`, `baer_kaut` | Bär Poldi | Drei Bilder in gleicher Größe, damit nichts hüpft |
| `semmeln`, `zwiebeln_geschaelt`, `karotten`, `erdaepfelrolle`, `braten_gebraten` | Was geschnitten wird | Quer liegend |
| `semmeln_geschnitten`, `zwiebeln_geschnitten`, `karotten_geschnitten`, `erdaepfelrolle_geschnitten`, `braten_geschnitten` | das Gleiche geschnitten | Gleiche Bildgröße wie das ganze Stück |
| `topf_leer` | leerer Topf | Gleiche Bildgröße wie `topf` |
| `semmelmasse_patzen`, `semmelknoedel_geformt`, `mohnnudel_stueck`, `mohnnudel_geformt` | Teigstück und was daraus geformt wird | Alle in gleicher Bildgröße |
| `semmelknoedel_roh`, `mohnnudel_roh`, `fleischwuerfel`, `ei_geschaelt`, `salami`, `spaghetti_roh`, `lasagneblatt` | Stücke, die sie hineinzieht | Quadratisch |
| `erdaepfelteig_broeselig`, `erdaepfelteig`, `faschiertes_broeselig`, `faschiertes`, `germteig_broeselig`, `germteig` | Teig vor und nach dem Kneten | Jedes Paar mit gleicher Bildgröße und gleichem Umriss |
| `faschiertes_fladen`, `gurkerl_auf_fladen`, `eier_auf_fladen`, `braten_roh` | flaches Fleisch, Gurkerl und Eier darauf, eingewickelter Braten | Die ersten drei quadratisch und in gleicher Bildgröße |
| `pizzateig_dick`, `pizzateig_am_blech`, `sosse_auf_pizza`, `kaese_auf_pizza`, `salami_auf_pizza`, `pizza_am_blech` | Pizza Schicht für Schicht, zuletzt gebacken | Gleiche Bildgröße wie `blech`. `pizzateig_dick` verdeckt `pizzateig_am_blech` ganz |
| `pizza_blech_roh`, `pizza_blech_fertig`, `braten_blech_roh`, `braten_blech_fertig` | volles Backblech | Gleiche Bildgröße wie `blech` |
| `auflaufform`, `..._in_form`, `lasagne_form_roh`, `lasagne_form_fertig` | Form und was darin liegt | Alle in gleicher Bildgröße |
| `krug_paradeiser`, `paradeistropfen` | Krug mit Paradeisern, ein Tropfen | Ausguss nach rechts |
| `schuessel_petersilie`, `petersilie_prise`, `petersilie_blatt` | Schüssel, Prise, ein Blatterl | |
| `striezelteig_broeselig`, `striezelteig` | feiner Germteig vor und nach dem Kneten | Gleiche Bildgröße, gleicher Umriss |
| `strang_stueck`, `strang_geformt` | Teigstück und was daraus gerollt wird | Beide in gleicher Bildgröße |
| `strang` | langer Teigstrang | Quer und gerade, das Spiel flicht ihn selbst |
| `striezel_roh` | geflochtener Striezel | Quer |
| `striezel_am_blech`, `hagelzucker_am_blech`, `striezel_blech_roh`, `striezel_blech_fertig` | Striezel, Hagelzucker darauf, volles Backblech | Gleiche Bildgröße wie `blech` |
| `schuessel_hagelzucker`, `hagelzucker_prise`, `hagelzucker_korn` | Schüssel, Prise, ein Korn | |
| `hand`, `teigkarte` | Hand zum Formen, Karte zum Teilen vom Teig | Finger und Kante nach oben |
| `flagge_salzburg`, `flagge_tirol`, `flagge_vorarlberg` | Fahnen auf der Rezeptkarte der Kasnocken | Landesfarben mit einem einfachen Wappen |
| `pickerl_...` | Pickerl fürs Kochbuch, eines je Gericht | |
| `hintergrund_kueche`, `hintergrund_tisch` | Hintergründe | 1920x1200, ohne Durchsichtigkeit |
| `symbol_...`, `funkeln`, `app_symbol...` | Knöpfe, Stern, App-Symbol | Bei `symbol_hand` zeigt der Finger nach oben |

Die Originale der Platzhalter liegen als SVG in `art_source/`. Geräusche tauscht man genauso in `audio/sfx/`.

## 5. Stimme

Alle Sätze liest **Klaus** vor, eine deutsche Computerstimme von Microsoft Azure. Die fertigen Dateien liegen in
`audio/voice/`, das Tablet braucht dafür kein Internet. Fehlt eine Datei, liest die deutsche Stimme des Geräts vor.
Gibt es auch die nicht, bleibt es still und das Spiel läuft trotzdem.

**Satz geändert oder neu?** Die alte Datei löschen und neu erzeugen lassen. Es wird nur gemacht, was fehlt:

```bash
az login
AZURE_SPEECH_ID=<Ressourcen-ID> AZURE_SPEECH_REGION=swedencentral python3 tools/make_voices.py
```

**Lieber selbst sprechen?** Die Datei von Klaus löschen und eine Aufnahme mit demselben Namen hineinlegen (`.ogg`, `.mp3` oder
`.wav`), auch nur für einzelne Sätze. Handyaufnahmen (`.m4a`) vorher umwandeln: `ffmpeg -i aufnahme.m4a liptauer_schritt_1.ogg`
Eigene Aufnahmen werden nie veröffentlicht: `tests/check_private.sh` lässt nur die Dateien von Klaus durch.

| Dateiname | Text |
|---|---|
| `kueche_begruessung` | Servus! Was kochen wir heute? |
| `pickerl_bekommen` | Du hast ein Pickerl für dein Kochbuch bekommen! |
| `pickerl_und_rezept` | Ein Pickerl! Und ein neues Rezept für dich! |
| `noch_zugedeckt` | Koch zuerst etwas anderes. Dann decken wir das auf! |
| `karte_einleitung` | So machst du es in echt. Hol dir einen Erwachsenen dazu! |
| `kochbuch_offen` | Das ist dein Kochbuch! |
| `mit_erwachsenen` | Mit Erwachsenen |
| `liptauer_schritt_1` | Gib den Topfen in die Schüssel! |
| `liptauer_schritt_2` | Gib die Butter dazu! |
| `liptauer_schritt_3` | Schneid das Gurkerl klein! |
| `liptauer_schritt_4` | Streu den Paprika drüber! |
| `liptauer_schritt_5` | Rühr alles gut um! |
| `liptauer_schritt_6` | Streich den Liptauer aufs Brot! |
| `liptauer_fertig` | Mahlzeit! Poldi isst dein Liptauerbrot. |
| `liptauer_karte_1` | Gib ein Packerl Topfen in eine Schüssel. |
| `liptauer_karte_2` | Gib weiche Butter dazu. |
| `liptauer_karte_3` | Schneidet ein Gurkerl zusammen klein. |
| `liptauer_karte_4` | Streu milden Paprika und etwas Salz drüber. |
| `liptauer_karte_5` | Rühr, bis alles orange ist. |
| `liptauer_karte_6` | Streich den Liptauer aufs Brot. Mahlzeit! |
| `erdaepfelsalat_schritt_1` | Gib die Erdäpfel in den Topf! |
| `erdaepfelsalat_schritt_2` | Schäl den Erdapfel! |
| `erdaepfelsalat_schritt_3` | Schneid den Erdapfel in Scheiben! |
| `erdaepfelsalat_schritt_4` | Gieß die Marinade drüber! |
| `erdaepfelsalat_schritt_5` | Rühr alles vorsichtig um! |
| `erdaepfelsalat_schritt_6` | Streu den Schnittlauch drüber! |
| `erdaepfelsalat_fertig` | Mahlzeit! Poldi isst deinen Erdäpfelsalat. |
| `erdaepfelsalat_karte_1` | Kocht die Erdäpfel zusammen weich. |
| `erdaepfelsalat_karte_2` | Lasst sie auskühlen und schält sie. |
| `erdaepfelsalat_karte_3` | Schneidet sie zusammen in Scheiben. |
| `erdaepfelsalat_karte_4` | Gieß warme Suppe, Essig, Öl und Salz drüber. |
| `erdaepfelsalat_karte_5` | Rühr alles vorsichtig um. |
| `erdaepfelsalat_karte_6` | Streu Schnittlauch drüber. Mahlzeit! |
| `palatschinken_schritt_1` | Gib das Mehl in die Schüssel! |
| `palatschinken_schritt_2` | Gieß die Milch dazu! |
| `palatschinken_schritt_3` | Schlag die Eier auf! |
| `palatschinken_schritt_4` | Rühr den Teig glatt! |
| `palatschinken_schritt_5` | Gieß den Teig in die Pfanne! |
| `palatschinken_schritt_6` | Wirf die Palatschinke hoch! |
| `palatschinken_schritt_7` | Streich Marmelade drauf! |
| `palatschinken_schritt_8` | Roll die Palatschinke ein! |
| `palatschinken_fertig` | Mahlzeit! Poldi isst deine Palatschinken. |
| `palatschinken_karte_1` | Gib Mehl und etwas Salz in eine Schüssel. |
| `palatschinken_karte_2` | Gieß die Milch dazu. |
| `palatschinken_karte_3` | Gib zwei Eier und einen Dotter dazu. |
| `palatschinken_karte_4` | Rühr den Teig glatt. Lass ihn eine halbe Stunde rasten. |
| `palatschinken_karte_5` | Gießt etwas Teig in heiße Butter. Dreht die Pfanne. |
| `palatschinken_karte_6` | Wendet sie zusammen und backt sie goldbraun. |
| `palatschinken_karte_7` | Streich Marmelade drauf. |
| `palatschinken_karte_8` | Roll sie ein. Staubzucker drauf. Mahlzeit! |
| `frittatensuppe_schritt_1` | Gib das Mehl in die Schüssel! |
| `frittatensuppe_schritt_2` | Gieß die Milch dazu! |
| `frittatensuppe_schritt_3` | Schlag die Eier auf! |
| `frittatensuppe_schritt_4` | Rühr den Teig glatt! |
| `frittatensuppe_schritt_5` | Gieß den Teig in die Pfanne! |
| `frittatensuppe_schritt_6` | Wirf die Palatschinke hoch! |
| `frittatensuppe_schritt_7` | Roll die Palatschinke ein! |
| `frittatensuppe_schritt_8` | Schneid dünne Streifen! |
| `frittatensuppe_schritt_9` | Gib die Frittaten in die Schüssel! |
| `frittatensuppe_schritt_10` | Gieß die Suppe drüber! |
| `frittatensuppe_fertig` | Mahlzeit! Poldi isst deine Frittatensuppe. |
| `frittatensuppe_karte_1` | Gib Mehl und etwas Salz in eine Schüssel. |
| `frittatensuppe_karte_2` | Gieß die Milch dazu. |
| `frittatensuppe_karte_3` | Schlag die Eier auf und gib sie dazu. |
| `frittatensuppe_karte_4` | Rühr den Teig glatt. |
| `frittatensuppe_karte_5` | Gießt etwas Teig in die heiße Pfanne mit Butter. |
| `frittatensuppe_karte_6` | Wendet sie zusammen und backt sie goldbraun. |
| `frittatensuppe_karte_7` | Lass sie auskühlen und roll sie ein. |
| `frittatensuppe_karte_8` | Schneidet daraus dünne Frittaten. |
| `frittatensuppe_karte_9` | Gib die Frittaten in eine Schüssel. |
| `frittatensuppe_karte_10` | Gießt heiße Suppe drüber. Mahlzeit! |
| `griessnockerlsuppe_schritt_1` | Gib die Butter in die Schüssel! |
| `griessnockerlsuppe_schritt_2` | Schlag das Ei auf! |
| `griessnockerlsuppe_schritt_3` | Gib den Grieß dazu! |
| `griessnockerlsuppe_schritt_4` | Rühr alles gut um! |
| `griessnockerlsuppe_schritt_5` | Form die Nockerl! |
| `griessnockerlsuppe_schritt_6` | Gib die Nockerl in die Suppe! |
| `griessnockerlsuppe_fertig` | Mahlzeit! Poldi isst deine Grießnockerlsuppe. |
| `griessnockerlsuppe_karte_1` | Rühr weiche Butter schaumig. |
| `griessnockerlsuppe_karte_2` | Schlag das Ei auf und gib es dazu. |
| `griessnockerlsuppe_karte_3` | Gib den Grieß und etwas Salz dazu. |
| `griessnockerlsuppe_karte_4` | Rühr um. Lass den Teig eine Viertelstunde kühl rasten. |
| `griessnockerlsuppe_karte_5` | Form mit zwei nassen Löffeln kleine Nockerl. |
| `griessnockerlsuppe_karte_6` | Kocht sie vier Minuten. Lasst sie zehn Minuten ziehen. |
| `kaiserschmarrn_schritt_1` | Gib das Mehl in die Schüssel! |
| `kaiserschmarrn_schritt_2` | Gieß die Milch dazu! |
| `kaiserschmarrn_schritt_3` | Trenn die Eier! |
| `kaiserschmarrn_schritt_4` | Rühr den Teig glatt! |
| `kaiserschmarrn_schritt_5` | Schlag das Eiklar zu Schnee! |
| `kaiserschmarrn_schritt_6` | Heb den Schnee in den Teig! |
| `kaiserschmarrn_schritt_7` | Gieß den Teig in die Pfanne! |
| `kaiserschmarrn_schritt_8` | Wende den Schmarrn! |
| `kaiserschmarrn_schritt_9` | Reiß den Schmarrn in Stücke! |
| `kaiserschmarrn_schritt_10` | Gib den Schmarrn auf den Teller! |
| `kaiserschmarrn_schritt_11` | Streu Staubzucker drüber! |
| `kaiserschmarrn_fertig` | Mahlzeit! Poldi isst deinen Kaiserschmarrn. |
| `kaiserschmarrn_karte_1` | Gib Mehl, Zucker und etwas Salz in eine Schüssel. |
| `kaiserschmarrn_karte_2` | Gieß die Milch dazu. |
| `kaiserschmarrn_karte_3` | Trenn die Eier. Die Dotter kommen in den Teig. |
| `kaiserschmarrn_karte_4` | Rühr den Teig glatt. |
| `kaiserschmarrn_karte_5` | Schlag das Eiklar in einer zweiten Schüssel zu Schnee. |
| `kaiserschmarrn_karte_6` | Heb den Schnee vorsichtig unter den Teig. |
| `kaiserschmarrn_karte_7` | Gießt den Teig in heiße Butter, gern mit Rosinen. |
| `kaiserschmarrn_karte_8` | Teilt ihn, wendet ihn und backt ihn goldbraun. |
| `kaiserschmarrn_karte_9` | Reißt ihn mit zwei Gabeln in Stücke. |
| `kaiserschmarrn_karte_10` | Gebt den Schmarrn auf einen Teller. |
| `kaiserschmarrn_karte_11` | Streu Staubzucker drüber. Mahlzeit! |
| `kasnocken_schritt_1` | Gib das Mehl in die Schüssel! |
| `kasnocken_schritt_2` | Gieß die Milch dazu! |
| `kasnocken_schritt_3` | Schlag die Eier auf! |
| `kasnocken_schritt_4` | Rühr den Nockenteig! |
| `kasnocken_schritt_5` | Hoble die Nocken ins Wasser! |
| `kasnocken_schritt_6` | Schneid die Zwiebel! |
| `kasnocken_schritt_7` | Rüttel die Pfanne! |
| `kasnocken_schritt_8` | Gib die Nocken in die Pfanne! |
| `kasnocken_schritt_9` | Reib den Käse drüber! |
| `kasnocken_schritt_10` | Streu die Zwiebel drüber! |
| `kasnocken_fertig` | Mahlzeit! Poldi isst deine Kasnocken. |
| `kasnocken_karte_1` | Gib Mehl und etwas Salz in eine Schüssel. |
| `kasnocken_karte_2` | Gieß die Milch dazu. |
| `kasnocken_karte_3` | Gib drei Eier und drei Dotter dazu. |
| `kasnocken_karte_4` | Rühr alles zu einem dicken Teig. Lass ihn rasten. |
| `kasnocken_karte_5` | Hobelt den Teig in kochendes Salzwasser. |
| `kasnocken_karte_6` | Schält die Zwiebel und schneidet sie in Ringe. |
| `kasnocken_karte_7` | Röstet die Zwiebel in Butter goldbraun. |
| `kasnocken_karte_8` | Gebt die Nocken mit Butter in die Pfanne. |
| `kasnocken_karte_9` | Reibt Käse drüber und lasst ihn schmelzen. |
| `kasnocken_karte_10` | Streu die Zwiebel drüber. Mahlzeit! |
| `wiener_schnitzel_schritt_1` | Klopf das Fleisch flach! |
| `wiener_schnitzel_schritt_2` | Zieh es durch Mehl, Ei und Brösel! |
| `wiener_schnitzel_schritt_3` | Schwenk die Pfanne! |
| `wiener_schnitzel_schritt_4` | Leg das Schnitzel auf den Teller! |
| `wiener_schnitzel_schritt_5` | Tropf Zitrone drauf! |
| `wiener_schnitzel_fertig` | Mahlzeit! Poldi isst dein Wiener Schnitzel. |
| `wiener_schnitzel_karte_1` | Klopf das Kalbfleisch dünn. Salz es. |
| `wiener_schnitzel_karte_2` | Zieh es zuerst durch Mehl, dann durch Ei, dann durch Brösel. |
| `wiener_schnitzel_karte_3` | Backt es in viel Butterschmalz. Wendet es nur einmal. |
| `wiener_schnitzel_karte_4` | Lass es auf Küchenpapier abtropfen. Dazu passen Erdäpfel. |
| `wiener_schnitzel_karte_5` | Tropf Zitrone drauf. Mahlzeit! |
| `marillenknoedel_schritt_1` | Gib den Topfen in die Schüssel! |
| `marillenknoedel_schritt_2` | Gib die Butter dazu! |
| `marillenknoedel_schritt_3` | Schlag das Ei auf! |
| `marillenknoedel_schritt_4` | Gib das Mehl dazu! |
| `marillenknoedel_schritt_5` | Rühr den Topfenteig! |
| `marillenknoedel_schritt_6` | Leg die Marille auf den Teig! |
| `marillenknoedel_schritt_7` | Wickel die Marille ein! |
| `marillenknoedel_schritt_8` | Gib die Knödel ins Wasser! |
| `marillenknoedel_schritt_9` | Rüttel die Knödel in den Bröseln! |
| `marillenknoedel_schritt_10` | Streu Staubzucker drüber! |
| `marillenknoedel_fertig` | Mahlzeit! Poldi isst deine Marillenknödel. |
| `marillenknoedel_karte_1` | Gib den Topfen in eine Schüssel. |
| `marillenknoedel_karte_2` | Gib weiche Butter dazu. |
| `marillenknoedel_karte_3` | Schlag das Ei auf und gib es dazu. |
| `marillenknoedel_karte_4` | Gib Mehl und etwas Salz dazu. |
| `marillenknoedel_karte_5` | Rühr alles um und lass den Teig rasten. |
| `marillenknoedel_karte_6` | Nimm den Kern heraus. Leg die Marille auf den Teig. |
| `marillenknoedel_karte_7` | Drück den Teig rundherum gut zu. |
| `marillenknoedel_karte_8` | Kocht sie zwölf Minuten in Wasser. |
| `marillenknoedel_karte_9` | Röstet Brösel in Butter. Rollt die Knödel darin. |
| `marillenknoedel_karte_10` | Streu Staubzucker drüber. Vorsicht, innen heiß! |
| `vanillekipferl_schritt_1` | Gib das Mehl in die Schüssel! |
| `vanillekipferl_schritt_2` | Gib die Butter dazu! |
| `vanillekipferl_schritt_3` | Gib die Nüsse dazu! |
| `vanillekipferl_schritt_4` | Knet den Teig! |
| `vanillekipferl_schritt_5` | Bieg die Kipferl! |
| `vanillekipferl_schritt_6` | Leg die Kipferl aufs Blech! |
| `vanillekipferl_schritt_7` | Schieb das Blech ins Rohr! |
| `vanillekipferl_schritt_8` | Streu Vanillezucker drüber! |
| `vanillekipferl_fertig` | Mahlzeit! Poldi isst deine Vanillekipferl. |
| `vanillekipferl_karte_1` | Gib Mehl und Zucker in eine Schüssel. |
| `vanillekipferl_karte_2` | Gib kalte Butter in kleinen Stücken dazu. |
| `vanillekipferl_karte_3` | Gib geriebene Nüsse dazu. |
| `vanillekipferl_karte_4` | Knet alles zu einem Teig. Lass ihn kalt rasten. |
| `vanillekipferl_karte_5` | Roll kleine Stücke und bieg sie zu Kipferln. |
| `vanillekipferl_karte_6` | Leg sie auf ein Blech mit Backpapier. |
| `vanillekipferl_karte_7` | Backt sie bei 175 Grad etwa zwölf Minuten. |
| `vanillekipferl_karte_8` | Streu Vanillezucker drüber, solange sie warm sind. |
| `apfelstrudel_schritt_1` | Gib das Mehl in die Schüssel! |
| `apfelstrudel_schritt_2` | Gieß Öl und Wasser dazu! |
| `apfelstrudel_schritt_3` | Knet den Teig! |
| `apfelstrudel_schritt_4` | Zieh den Teig ganz dünn! |
| `apfelstrudel_schritt_5` | Schneid die Äpfel! |
| `apfelstrudel_schritt_6` | Streu die Äpfel auf den Teig! |
| `apfelstrudel_schritt_7` | Roll den Strudel ein! |
| `apfelstrudel_schritt_8` | Schieb den Strudel ins Rohr! |
| `apfelstrudel_schritt_9` | Streu Staubzucker drüber! |
| `apfelstrudel_fertig` | Mahlzeit! Poldi isst deinen Apfelstrudel. |
| `apfelstrudel_karte_1` | Gib Mehl und etwas Salz in eine Schüssel. |
| `apfelstrudel_karte_2` | Gieß Öl und 125 ml lauwarmes Wasser dazu. |
| `apfelstrudel_karte_3` | Knet den Teig glatt und lass ihn rasten. |
| `apfelstrudel_karte_4` | Zieh den Strudelteig auf einem Tuch ganz dünn. |
| `apfelstrudel_karte_5` | Schält die Äpfel und schneidet sie dünn. |
| `apfelstrudel_karte_6` | Misch Äpfel, Zimt, Zucker, Rosinen und Brösel. Streu sie drauf. |
| `apfelstrudel_karte_7` | Heb das Tuch und roll den Strudel ein. |
| `apfelstrudel_karte_8` | Bestreicht ihn mit Butter und backt ihn goldbraun. |
| `apfelstrudel_karte_9` | Streu Staubzucker drüber. Mahlzeit! |
| `semmelknoedel_schritt_1` | Schneid die Semmeln in Würfel! |
| `semmelknoedel_schritt_2` | Schlag die Eier auf! |
| `semmelknoedel_schritt_3` | Gieß die Milch dazu! |
| `semmelknoedel_schritt_4` | Schneid die Zwiebel! |
| `semmelknoedel_schritt_5` | Rühr alles gut um! |
| `semmelknoedel_schritt_6` | Form runde Knödel! |
| `semmelknoedel_schritt_7` | Gib die Knödel ins Wasser! |
| `semmelknoedel_schritt_8` | Streu Petersilie drüber! |
| `semmelknoedel_fertig` | Mahlzeit! Poldi isst deine Semmelknödel. |
| `semmelknoedel_karte_1` | Schneidet Semmeln von gestern in kleine Würfel. |
| `semmelknoedel_karte_2` | Schlag die Eier auf und gib sie dazu. |
| `semmelknoedel_karte_3` | Gieß die Milch dazu. |
| `semmelknoedel_karte_4` | Schneidet die Zwiebel klein und röstet sie. |
| `semmelknoedel_karte_5` | Misch Zwiebel, Petersilie und Mehl dazu. Kurz rasten! |
| `semmelknoedel_karte_6` | Mach die Hände nass. Form runde Knödel. |
| `semmelknoedel_karte_7` | Kocht sie zwölf Minuten ganz sanft in Salzwasser. |
| `semmelknoedel_karte_8` | Streu Petersilie drüber. Mahlzeit! |
| `gulasch_schritt_1` | Schneid die Zwiebeln! |
| `gulasch_schritt_2` | Rühr die Zwiebeln braun! |
| `gulasch_schritt_3` | Streu den Paprika drüber! |
| `gulasch_schritt_4` | Gib das Fleisch dazu! |
| `gulasch_schritt_5` | Gieß die Suppe drüber! |
| `gulasch_schritt_6` | Leg eine Semmel dazu! |
| `gulasch_fertig` | Mahlzeit! Poldi isst dein Gulasch. |
| `gulasch_karte_1` | Schält viele Zwiebeln und schneidet sie fein. |
| `gulasch_karte_2` | Röstet die Zwiebeln in Öl braun. Rührt immer um. |
| `gulasch_karte_3` | Weg vom Herd! Rührt Paprika und Essig ein. |
| `gulasch_karte_4` | Gebt Fleisch, Paradeismark und Majoran dazu. |
| `gulasch_karte_5` | Suppe und Salz dazu. Zwei Stunden dünsten. |
| `gulasch_karte_6` | Leg eine Semmel dazu. Mahlzeit! |
| `mohnnudeln_schritt_1` | Gib die Erdäpfel in den Topf! |
| `mohnnudeln_schritt_2` | Schäl den Erdapfel! |
| `mohnnudeln_schritt_3` | Gib das Mehl dazu! |
| `mohnnudeln_schritt_4` | Gib die Dotter dazu! |
| `mohnnudeln_schritt_5` | Knet den Erdäpfelteig! |
| `mohnnudeln_schritt_6` | Teil die Teigrolle! |
| `mohnnudeln_schritt_7` | Roll kleine Nudeln! |
| `mohnnudeln_schritt_8` | Gib die Nudeln ins Wasser! |
| `mohnnudeln_schritt_9` | Schwenk die Nudeln im Mohn! |
| `mohnnudeln_schritt_10` | Streu Staubzucker drüber! |
| `mohnnudeln_fertig` | Mahlzeit! Poldi isst deine Mohnnudeln. |
| `mohnnudeln_karte_1` | Kocht die Erdäpfel zusammen weich. |
| `mohnnudeln_karte_2` | Schält die Erdäpfel und zerdrückt sie. |
| `mohnnudeln_karte_3` | Gib Mehl und etwas Salz dazu. |
| `mohnnudeln_karte_4` | Gib drei Dotter und weiche Butter dazu. |
| `mohnnudeln_karte_5` | Knet alles zu einem weichen Teig. |
| `mohnnudeln_karte_6` | Roll den Teig zu einer Stange. Teil sie in kleine Stücke. |
| `mohnnudeln_karte_7` | Roll sie mit den Händen zu Nudeln mit spitzen Enden. |
| `mohnnudeln_karte_8` | Kocht sie in Salzwasser, bis sie oben schwimmen. |
| `mohnnudeln_karte_9` | Schwenkt sie in Butter mit geriebenem Mohn. |
| `mohnnudeln_karte_10` | Streu Staubzucker drüber. Mahlzeit! |
| `stephaniebraten_schritt_1` | Schneid die Zwiebel! |
| `stephaniebraten_schritt_2` | Gib das Faschierte in die Schüssel! |
| `stephaniebraten_schritt_3` | Schlag das Ei auf! |
| `stephaniebraten_schritt_4` | Gib die Brösel dazu! |
| `stephaniebraten_schritt_5` | Knet das Faschierte! |
| `stephaniebraten_schritt_6` | Leg die Eier drauf! |
| `stephaniebraten_schritt_7` | Wickel die Eier ein! |
| `stephaniebraten_schritt_8` | Schieb den Braten ins Rohr! |
| `stephaniebraten_schritt_9` | Schneid den Braten auf! |
| `stephaniebraten_schritt_10` | Gieß den Saft drüber! |
| `stephaniebraten_fertig` | Mahlzeit! Poldi isst deinen Stephaniebraten. |
| `stephaniebraten_karte_1` | Schneidet die Zwiebel klein. |
| `stephaniebraten_karte_2` | Gib Faschiertes, Zwiebel und Salz in eine Schüssel. |
| `stephaniebraten_karte_3` | Schlag ein Ei auf und gib es dazu. |
| `stephaniebraten_karte_4` | Gib die Brösel dazu. |
| `stephaniebraten_karte_5` | Knet alles gut durch. Danach Hände waschen! |
| `stephaniebraten_karte_6` | Drück das Fleisch flach. Leg Gurkerl und harte Eier drauf. |
| `stephaniebraten_karte_7` | Schlag das Fleisch drüber. Streich den Wecken glatt. |
| `stephaniebraten_karte_8` | Bratet ihn bei 210 Grad etwa 45 Minuten. |
| `stephaniebraten_karte_9` | Schneidet dicke Scheiben. Da ist das Ei! |
| `stephaniebraten_karte_10` | Gießt den Bratensaft drüber. Mahlzeit! |
| `blechpizza_schritt_1` | Gib das Mehl in die Schüssel! |
| `blechpizza_schritt_2` | Gib Germ dazu! |
| `blechpizza_schritt_3` | Gieß Öl und Wasser dazu! |
| `blechpizza_schritt_4` | Knet den Germteig! |
| `blechpizza_schritt_5` | Zieh den Teig aufs Blech! |
| `blechpizza_schritt_6` | Streich die Sauce drauf! |
| `blechpizza_schritt_7` | Reib den Käse drüber! |
| `blechpizza_schritt_8` | Leg die Salami drauf! |
| `blechpizza_schritt_9` | Schieb die Pizza ins Rohr! |
| `blechpizza_fertig` | Mahlzeit! Poldi isst deine Blechpizza. |
| `blechpizza_karte_1` | Gib Mehl und etwas Salz in eine Schüssel. |
| `blechpizza_karte_2` | Bröckel Germ dazu. |
| `blechpizza_karte_3` | Gieß Öl und 150 ml lauwarmes Wasser dazu. |
| `blechpizza_karte_4` | Knet den Teig glatt. Lass ihn zugedeckt aufgehen. |
| `blechpizza_karte_5` | Zieh oder roll den Teig so groß wie das Blech. |
| `blechpizza_karte_6` | Streich Paradeissauce dünn drauf. Der Rand bleibt frei. |
| `blechpizza_karte_7` | Reib viel Käse drüber. Pass auf deine Finger auf! |
| `blechpizza_karte_8` | Leg drauf, was du magst: Salami, Mais oder Paprika. |
| `blechpizza_karte_9` | Backt sie 20 Minuten bei 240 Grad. Mahlzeit! |
| `spaghetti_bolognese_schritt_1` | Schneid die Karotten! |
| `spaghetti_bolognese_schritt_2` | Schneid die Zwiebel! |
| `spaghetti_bolognese_schritt_3` | Gib das Faschierte in den Topf! |
| `spaghetti_bolognese_schritt_4` | Rühr das Faschierte um! |
| `spaghetti_bolognese_schritt_5` | Gieß die Paradeiser dazu! |
| `spaghetti_bolognese_schritt_6` | Gib die Spaghetti ins Wasser! |
| `spaghetti_bolognese_schritt_7` | Gib das Sugo drauf! |
| `spaghetti_bolognese_schritt_8` | Reib Parmesan drüber! |
| `spaghetti_bolognese_fertig` | Mahlzeit! Poldi isst deine Spaghetti. |
| `spaghetti_bolognese_karte_1` | Schneidet Karotten und Sellerie klein. |
| `spaghetti_bolognese_karte_2` | Schneidet die Zwiebel klein. |
| `spaghetti_bolognese_karte_3` | Röstet das Gemüse in Öl, dann das Fleisch. |
| `spaghetti_bolognese_karte_4` | Rührt um, bis das Fleisch braun ist. |
| `spaghetti_bolognese_karte_5` | Paradeiser dazu. Eine halbe Stunde dünsten. |
| `spaghetti_bolognese_karte_6` | Kocht die Spaghetti in viel Salzwasser. |
| `spaghetti_bolognese_karte_7` | Gib Spaghetti auf den Teller und Sugo drauf. |
| `spaghetti_bolognese_karte_8` | Reib Parmesan drüber. Mahlzeit! |
| `lasagne_schritt_1` | Gib die Butter in den Topf! |
| `lasagne_schritt_2` | Gib das Mehl dazu! |
| `lasagne_schritt_3` | Gieß die Milch dazu! |
| `lasagne_schritt_4` | Rühr die weiße Sauce! |
| `lasagne_schritt_5` | Streich Sugo in die Form! |
| `lasagne_schritt_6` | Leg die Nudelblätter drauf! |
| `lasagne_schritt_7` | Gieß die weiße Sauce drüber! |
| `lasagne_schritt_8` | Reib Parmesan drüber! |
| `lasagne_schritt_9` | Schieb die Lasagne ins Rohr! |
| `lasagne_fertig` | Mahlzeit! Poldi isst deine Lasagne. |
| `lasagne_karte_1` | Schmelzt die Butter in einem Topf. |
| `lasagne_karte_2` | Rührt das Mehl in die Butter. |
| `lasagne_karte_3` | Gießt langsam die Milch dazu. |
| `lasagne_karte_4` | Rührt, bis die Sauce dick ist. |
| `lasagne_karte_5` | Koch ein Sugo wie bei den Spaghetti. Streich etwas in die Form. |
| `lasagne_karte_6` | Leg Nudelblätter drauf. Dann wieder Sugo und Blätter. |
| `lasagne_karte_7` | Oben sind Nudelblätter. Gieß die weiße Sauce drüber. |
| `lasagne_karte_8` | Reib Parmesan drüber. Pass auf deine Finger auf! |
| `lasagne_karte_9` | Backt sie 25 Minuten bei 200 Grad. Mahlzeit! |
| `striezel_schritt_1` | Gib das Mehl in die Schüssel! |
| `striezel_schritt_2` | Gib Germ dazu! |
| `striezel_schritt_3` | Gib die Dotter dazu! |
| `striezel_schritt_4` | Gieß die Milch dazu! |
| `striezel_schritt_5` | Knet den Germteig! |
| `striezel_schritt_6` | Roll drei Stränge! |
| `striezel_schritt_7` | Flicht den Striezel! |
| `striezel_schritt_8` | Streu Hagelzucker drüber! |
| `striezel_schritt_9` | Schieb den Striezel ins Rohr! |
| `striezel_fertig` | Mahlzeit! Poldi isst deinen Striezel. |
| `striezel_karte_1` | Gib Mehl und 30 Gramm Zucker in eine Schüssel. |
| `striezel_karte_2` | Bröckel Germ dazu. |
| `striezel_karte_3` | Gib zwei Dotter dazu. |
| `striezel_karte_4` | Gieß warme Milch dazu. |
| `striezel_karte_5` | Knet Butter und Salz ein. Lass den Teig zugedeckt aufgehen. |
| `striezel_karte_6` | Roll drei Stränge. Sie sollen gleich lang sein. |
| `striezel_karte_7` | Leg den linken Strang über den mittleren, dann den rechten. |
| `striezel_karte_8` | Bestreich ihn mit Ei. Streu Hagelzucker drüber. |
| `striezel_karte_9` | Backt ihn 30 Minuten bei 170 Grad. Mahlzeit! |

Texte ändern: Die Sätze zu einem Gericht stehen in seiner Datei in `data/recipes/`, die übrigen in `scripts/data/phrases.gd`.

## 6. Neues Gericht

Mit vorhandenen Gesten braucht es keinen Code: Bilder nach `art/` legen, `data/recipes/liptauer.tres` in Godot
duplizieren und im Inspektor ändern. Wichtig ist eine eigene `id`. Das Gericht erscheint von selbst in der Küche.

Vorhandene Gesten:

| Geste | Was sie tut |
|---|---|
| `tap_place` | antippen: aufs Brett legen, oder in die Schüssel, wenn `base_images` eine zeigt |
| `drag_into` | mehrere Stücke hineinziehen, die Anzahl steht in `amount` |
| `spread` | streichen |
| `cut_swipe` | schneiden: quer drüberwischen |
| `peel` | schälen: der Länge nach wischen |
| `grate` | hobeln: auf und ab reiben |
| `pour` | gießen: den Krug über die Schüssel halten |
| `stir` | rühren, `ingredient_image` zeigt auf Wunsch eine zweite Schüssel daneben |
| `sprinkle` | streuen |
| `crack` | Eier aufschlagen: dreimal antippen, die Anzahl steht in `amount` |
| `separate` | Eier trennen: dreimal antippen, dann den Dotter hin und her kippen, die Anzahl steht in `amount` |
| `flip` | in der Pfanne wenden: nach oben wischen |
| `roll` | einrollen: nach rechts wischen |
| `shape` | Nockerl, Knödel oder Nudeln formen: über jeden Teigpatzen reiben, die Anzahl steht in `amount` |
| `whisk` | Schnee schlagen: hin und her wischen |
| `tear` | in Stücke reißen: ziehen |
| `shake` | die Pfanne rütteln: festhalten und hin und her bewegen |
| `pound` | Fleisch klopfen: oft antippen |
| `coat` | panieren: der Reihe nach durch die Teller in `base_images` ziehen, `stage_images` zeigt das Schnitzel nach jedem Teller |
| `wrap` | einwickeln: den Teigrand rundherum in die Mitte ziehen |
| `knead` | kneten: drücken und schieben |
| `bend` | Kipferl biegen: die Enden hinunterziehen, die Anzahl steht in `amount` |
| `stretch` | Teig ausziehen: nach außen ziehen, seitlich und nach oben oder unten |
| `braid` | flechten: den äußeren Strang über den mittleren ziehen, einmal von oben, einmal von unten |
| `bake` | backen: das Blech ins Rohr ziehen, der Rest geht von selbst |

Wird aus einer Schüssel gegessen, `in_bowl` einschalten. Dann isst Poldi nur den Inhalt und nicht das erste Bild.

## 7. Automatisch getestet und veröffentlicht

Nach jedem Push auf `main` testet GitHub das Spiel (**Actions > Testen und veröffentlichen**). Nur wenn alles besteht:

- **Browser:** https://kuenstl.github.io/cooking-app/
- **APK fürs Tablet:** im Lauf ganz unten unter **Artifacts** die Datei `kueche-apk` laden und entpacken.
- **Bilder von jedem Schritt und Protokolle:** daneben in `tests-und-bilder`, auch wenn ein Test durchfällt.

**Repo, Website und Artifacts sind öffentlich.** Deshalb stoppt `tests/check_private.sh`, sobald eine eigene Aufnahme in `audio/voice/`
liegt oder ein Bild oder Geräusch neu oder geändert ist. Neue Dateien zuerst selbst anschauen, dann erlauben mit
`tests/check_private.sh --allow`. Im GitHub-Secret `PRIVATE_WORDS` können Wörter stehen (eines pro Zeile, etwa ein Name),
die nirgends vorkommen dürfen.

Alle APKs sind mit demselben Schlüssel aus dem GitHub-Secret `ANDROID_DEBUG_KEYSTORE` signiert. Mit einem anderen Schlüssel müsste
die App deinstalliert werden, und die Pickerl wären weg.

## Lizenz der Schrift

Die Schrift Andika von SIL International ist für Leseanfänger gemacht und steht unter der Open Font License (`fonts/OFL.txt`).
Alle Bilder und Geräusche wurden eigens für dieses Spiel gemacht. Ausnahme ist das Essen (`mampfen_1` bis `mampfen_4`): Das
sind Aufnahmen aus [7 Eating Crunches](https://opengameart.org/content/7-eating-crunches) von Virtual Nomad und Tito (CC0).
