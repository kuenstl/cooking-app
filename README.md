# Meine kleine Küche

Ein Kochspiel für ein Kind ab etwa 7 Jahren. Es lernt echte Gerichte aus Österreich und
ein paar aus Italien, die bei uns genauso auf den Tisch kommen, mit Fingergesten.
Privat, ohne Internet, ohne Werbung, ohne Zeitdruck und ohne Verlieren.

Diese Gerichte sind fertig: **Schnittlauchbrot, Gurkensalat, Liptauer, Erdäpfelsalat,
Palatschinken, Frittatensuppe, Grießnockerlsuppe, Kaiserschmarrn, Kasnocken, Wiener Schnitzel,
Marillenknödel, Vanillekipferl, Apfelstrudel, Semmelknödel, Gulasch, Mohnnudeln, Stephaniebraten,
Blechpizza, Spaghetti Bolognese** und **Lasagne**. Gegessen wird mit Bär Poldi.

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

Die Stimme klingt blechern. Am Tablet klingt sie besser, am schönsten sind eigene Aufnahmen (Punkt 5).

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
| `brot` | Brotscheibe | Ihre Form bestimmt, wo Butter hinkommt |
| `butter`, `schnittlauch_gestreut` | Belag | Liegt genau auf dem Brot. Bitte gleiche Bildgröße wie `brot`, mit durchsichtigem Rand |
| `schnittlauch` | ganzer Bund | Quer liegend |
| `schnittlauch_geschnitten` | geschnittener Bund | Gleiche Bildgröße wie `schnittlauch`, überall gleichmäßig verteilt |
| `schuessel_schnittlauch`, `schnittlauch_prise`, `schnittlauch_ringerl` | Schüssel, Prise, ein Ringerl | |
| `messer`, `buttermesser` | Messer | Spitze nach oben |
| `brett` | Schneidbrett | Quer |
| `butterstueck`, `topfen`, `rahm`, `essig`, `oel`, `suppe`, `mehl`, `milch`, `marmelade`, `griess`, `kaese`, `zwiebel`, `zitrone`, `marille`, `nuesse`, `vanille`, `apfel`, `zimt`, `semmel`, `petersilie`, `mohn`, `germ`, `paradeiser`, `karotte`, `parmesan`, `faschiertes_teller`, `sugo_schuessel` | Zutaten | |
| `schuessel`, `topf`, `suppentopf`, `teller` | Schüssel, Töpfe, Teller | Genau von oben gezeichnet |
| `..._in_schuessel`, `..._im_topf`, `palatschinken_am_teller` | Inhalt | Liegt genau auf der Schüssel oder dem Topf. Gleiche Bildgröße, mit durchsichtigem Rand |
| `gurke`, `erdapfel` | ganz, mit Schale | Quer liegend |
| `gurke_geschaelt`, `erdapfel_geschaelt`, `erdapfel_scheiben` | geschält, geschnitten | Gleiche Bildgröße und Form wie das ganze Stück |
| `gurkerl`, `gurkerl_geschnitten` | Essiggurkerl ganz und geschnitten | Beide in gleicher Bildgröße |
| `gurkenschale`, `erdapfelschale`, `gurkenscheibe`, `tropfen`, `teigtropfen`, `suppentropfen`, `zitronentropfen`, `schaumblase`, `zuckerstaub`, `nocke`, `kaesefaden`, `zwiebelringerl`, `apfelstueck` | kleine Teile, die fallen | |
| `gurke_stueck`, `hobel` | halbe Gurke, Gurkenhobel | Hochkant |
| `liptauer` | Aufstrich auf dem Brot | Gleiche Bildgröße wie `brot` |
| `paprikapulver`, `paprika_prise`, `paprika_stauberl` | Schüssel, Prise, ein Stauberl | |
| `schuessel_dille`, `dille_prise`, `dille_zweigerl` | Schüssel, Prise, ein Zweigerl | |
| `kochloeffel` | Kochlöffel | Löffel nach oben |
| `schaeler` | Sparschäler | Klinge nach oben |
| `regal` | Regal in der Küche | Quer. Die Gerichte stehen auf der Oberkante |
| `buch_offen`, `pickerl_platz` | offenes Kochbuch, leerer Platz für ein Pickerl | |
| `krug`, `krug_teig`, `krug_suppe` | Krüge | Ausguss nach rechts |
| `ei`, `ei_sprung`, `ei_offen`, `dotter` | Ei ganz, angeschlagen, offen, Dotter | `ei` und `ei_sprung` in gleicher Bildgröße |
| `pfanne`, `palatschinke_hell`, `palatschinke`, `marmelade_gestrichen` | Pfanne und was darin oder darauf liegt | Alle vier in gleicher Bildgröße, damit alles übereinander passt |
| `rolle_hoch`, `palatschinke_rolle`, `palatschinke_rolle_marmelade` | gerollte Palatschinke | `rolle_hoch` hochkant, die anderen quer |
| `frittaten_geschnitten`, `frittaten` | geschnittene Rolle, ein Häufchen Frittaten | `frittaten_geschnitten` in gleicher Bildgröße wie `palatschinke_rolle` |
| `schmarrn_hell`, `schmarrn_ganz`, `schmarrn_stuecke` | Schmarrn hell, gebacken, zerrissen | Gleiche Bildgröße wie `pfanne`, in der Mitte |
| `nocken_in_pfanne`, `zwiebel_hell_in_pfanne`, `zwiebel_in_pfanne`, `schmalz_in_pfanne`, `schnitzel_hell_in_pfanne`, `schnitzel_in_pfanne`, `nudeln_hell_in_pfanne`, `nudeln_mohn_in_pfanne`, `kaese_auf_nocken`, `zwiebel_auf_nocken` | Was in der Pfanne liegt | Gleiche Bildgröße wie `pfanne` |
| `schnitzel_dick`, `schnitzel_roh`, `schnitzel_mehl`, `schnitzel_ei`, `schnitzel_paniert`, `schnitzel_fertig` | Schnitzel vom Fleisch bis zum fertigen Schnitzel | Alle in gleicher Bildgröße |
| `teller_mehl`, `teller_ei`, `teller_broesel` | drei Teller zum Panieren | Alle in gleicher Bildgröße |
| `..._am_teller` | Schmarrn, Zucker, Schnitzel, Zitronensaft, Knödel, Kipferl, Strudel, Petersilie, Gulasch, Semmel, Nudeln, Braten, Saft, Spaghetti, Sugo, Parmesan | Gleiche Bildgröße wie `teller` |
| `nockenteig`, `nockenhobel`, `reibe` | Teigkugel, Hobel für Nocken, Käsereibe | Hobel und Reibe hochkant |
| `teigfleck`, `marille_auf_teig`, `knoedel_roh` | runder Teig, Marille darauf, rohes Knödel | `teigfleck` und `marille_auf_teig` in gleicher Bildgröße, quadratisch |
| `broesel_in_pfanne`, `knoedel_hell_in_pfanne`, `knoedel_in_pfanne` | Brösel und Knödel in der Pfanne | Gleiche Bildgröße wie `pfanne` |
| `muerbteig_broeselig`, `muerbteig` | Teig vor und nach dem Kneten | Gleiche Bildgröße, gleicher Umriss |
| `teigrolle`, `kipferl_teig` | gerade Teigrolle, rohes Kipferl | `teigrolle` quer und gerade, das Spiel biegt sie selbst |
| `blech`, `kipferl_am_blech`, `kipferl_blech_roh`, `kipferl_blech_fertig`, `strudel_blech_roh`, `strudel_blech_fertig` | Backblech leer und voll | Alle in gleicher Bildgröße |
| `rohr_offen`, `rohr_zu` | Backrohr offen, nur die geschlossene Tür | Gleiche Bildgröße, das Fenster der Tür durchsichtig |
| `strudeltuch`, `strudelteig_dick`, `strudelteig_duenn`, `apfelfuelle` | Tuch, Teig dick und dünn, Fülle | Alle in gleicher Bildgröße, `strudelteig_duenn` halb durchsichtig |
| `strudel_hoch`, `strudel_roh` | gerollter Strudel | `strudel_hoch` hochkant, `strudel_roh` quer |
| `aepfel_geschaelt`, `aepfel_geschnitten` | Äpfel vor und nach dem Schneiden | Gleiche Bildgröße, quer |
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
| `hand`, `teigkarte` | Hand zum Formen, Karte zum Teilen vom Teig | Finger und Kante nach oben |
| `schneebesen`, `gabel`, `fleischklopfer` | Werkzeuge | Kopf nach oben |
| `nockerl_teig`, `nockerl` | Teigpatzen und fertiges Nockerl | Beide in gleicher Bildgröße |
| `loeffel` | Löffel | Löffel nach oben |
| `baer_froh`, `baer_offen`, `baer_kaut` | Bär Poldi | Drei Bilder in gleicher Größe, damit nichts hüpft |
| `pickerl_...` | Pickerl fürs Kochbuch, eines je Gericht | |
| `hintergrund_kueche`, `hintergrund_tisch` | Hintergründe | 1920x1200, ohne Durchsichtigkeit |
| `symbol_...`, `funkeln`, `app_symbol...` | Knöpfe, Stern, App-Symbol | Bei `symbol_hand` zeigt der Finger nach oben |

Die Originale der Platzhalter liegen als SVG in `art_source/`. Geräusche tauscht man genauso in `audio/sfx/`.

## 5. Eigene Stimme aufnehmen

Eine Aufnahme mit dem richtigen Namen in `audio/voice/` legen (`.ogg`, `.mp3` oder `.wav`). Fehlt eine Datei, liest die
deutsche Stimme des Geräts vor. Gibt es auch die nicht, bleibt es still und das Spiel läuft trotzdem.
Man kann also Satz für Satz ersetzen. Handyaufnahmen (`.m4a`) vorher umwandeln: `ffmpeg -i aufnahme.m4a schnittlauchbrot_schritt_1.ogg`

| Dateiname | Text |
|---|---|
| `kueche_begruessung` | Servus! Was kochen wir heute? |
| `pickerl_bekommen` | Du hast ein Pickerl für dein Kochbuch bekommen! |
| `karte_einleitung` | So machst du es in echt. Hol dir einen Erwachsenen dazu! |
| `kochbuch_offen` | Das ist dein Kochbuch! |
| `mit_erwachsenen` | Mit Erwachsenen |
| `schnittlauchbrot_schritt_1` | Leg das Brot aufs Brett! |
| `schnittlauchbrot_schritt_2` | Streich die Butter aufs Brot! |
| `schnittlauchbrot_schritt_3` | Schneid den Schnittlauch klein! |
| `schnittlauchbrot_schritt_4` | Streu den Schnittlauch aufs Brot! |
| `schnittlauchbrot_fertig` | Mahlzeit! Poldi isst dein Schnittlauchbrot. |
| `schnittlauchbrot_karte_1` | Leg ein Stück Schwarzbrot aufs Brett. |
| `schnittlauchbrot_karte_2` | Streich Butter aufs Brot. |
| `schnittlauchbrot_karte_3` | Schneidet den Schnittlauch zusammen klein. |
| `schnittlauchbrot_karte_4` | Streu den Schnittlauch drauf. Mahlzeit! |
| `gurkensalat_schritt_1` | Schäl die Gurke! |
| `gurkensalat_schritt_2` | Hoble die Gurke in die Schüssel! |
| `gurkensalat_schritt_3` | Gib den Sauerrahm dazu! |
| `gurkensalat_schritt_4` | Rühr alles gut um! |
| `gurkensalat_schritt_5` | Streu die Dille drüber! |
| `gurkensalat_fertig` | Mahlzeit! Poldi isst deinen Gurkensalat. |
| `gurkensalat_karte_1` | Schält die Gurke zusammen. |
| `gurkensalat_karte_2` | Hobelt sie zusammen in dünne Scheiben. |
| `gurkensalat_karte_3` | Gib Sauerrahm, Essig und etwas Salz dazu. |
| `gurkensalat_karte_4` | Rühr alles gut um. |
| `gurkensalat_karte_5` | Streu Dille drüber. Mahlzeit! |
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
| `palatschinken_schritt_1` | Schlag die Eier auf! |
| `palatschinken_schritt_2` | Rühr den Teig glatt! |
| `palatschinken_schritt_3` | Gieß den Teig in die Pfanne! |
| `palatschinken_schritt_4` | Wirf die Palatschinke hoch! |
| `palatschinken_schritt_5` | Streich Marmelade drauf! |
| `palatschinken_schritt_6` | Roll die Palatschinke ein! |
| `palatschinken_fertig` | Mahlzeit! Poldi isst deine Palatschinken. |
| `palatschinken_karte_1` | Verrühr Mehl, Milch und etwas Salz. Gib zwei Eier und einen Dotter dazu. |
| `palatschinken_karte_2` | Rühr den Teig glatt. Lass ihn eine halbe Stunde rasten. |
| `palatschinken_karte_3` | Gießt etwas Teig in die heiße Butter. Dreht die Pfanne, bis er dünn ist. |
| `palatschinken_karte_4` | Wendet sie zusammen und backt sie goldbraun. |
| `palatschinken_karte_5` | Streich Marmelade drauf. |
| `palatschinken_karte_6` | Roll sie ein. Staubzucker drauf. Mahlzeit! |
| `frittatensuppe_schritt_1` | Wirf die Palatschinke hoch! |
| `frittatensuppe_schritt_2` | Roll die Palatschinke ein! |
| `frittatensuppe_schritt_3` | Schneid dünne Streifen! |
| `frittatensuppe_schritt_4` | Gib die Frittaten in die Schüssel! |
| `frittatensuppe_schritt_5` | Gieß die Suppe drüber! |
| `frittatensuppe_schritt_6` | Streu den Schnittlauch drüber! |
| `frittatensuppe_fertig` | Mahlzeit! Poldi isst deine Frittatensuppe. |
| `frittatensuppe_karte_1` | Backt dünne Palatschinken. In den Teig kommt kein Zucker. |
| `frittatensuppe_karte_2` | Lass sie auskühlen und roll sie ein. |
| `frittatensuppe_karte_3` | Schneidet dünne Streifen. Das sind die Frittaten. |
| `frittatensuppe_karte_4` | Gib die Frittaten in eine Schüssel. |
| `frittatensuppe_karte_5` | Gießt zusammen heiße Suppe drüber. |
| `frittatensuppe_karte_6` | Streu Schnittlauch drüber. Mahlzeit! |
| `griessnockerlsuppe_schritt_1` | Schlag das Ei auf! |
| `griessnockerlsuppe_schritt_2` | Gib den Grieß dazu! |
| `griessnockerlsuppe_schritt_3` | Rühr alles gut um! |
| `griessnockerlsuppe_schritt_4` | Form die Nockerl! |
| `griessnockerlsuppe_schritt_5` | Gib die Nockerl in die Suppe! |
| `griessnockerlsuppe_schritt_6` | Streu den Schnittlauch drüber! |
| `griessnockerlsuppe_fertig` | Mahlzeit! Poldi isst deine Grießnockerlsuppe. |
| `griessnockerlsuppe_karte_1` | Rühr weiche Butter schaumig. Dann kommt das Ei dazu. |
| `griessnockerlsuppe_karte_2` | Gib den Grieß und etwas Salz dazu. |
| `griessnockerlsuppe_karte_3` | Rühr um. Lass den Teig eine Viertelstunde kühl rasten. |
| `griessnockerlsuppe_karte_4` | Form mit zwei nassen Löffeln kleine Nockerl. |
| `griessnockerlsuppe_karte_5` | Kocht sie vier Minuten in Suppe. Dann zehn Minuten zugedeckt ziehen lassen. |
| `griessnockerlsuppe_karte_6` | Streu Schnittlauch drüber. Mahlzeit! |
| `kaiserschmarrn_schritt_1` | Schlag das Eiklar zu Schnee! |
| `kaiserschmarrn_schritt_2` | Rühr den Schnee in den Teig! |
| `kaiserschmarrn_schritt_3` | Gieß den Teig in die Pfanne! |
| `kaiserschmarrn_schritt_4` | Wirf den Schmarrn hoch! |
| `kaiserschmarrn_schritt_5` | Reiß den Schmarrn in Stücke! |
| `kaiserschmarrn_schritt_6` | Streu Staubzucker drüber! |
| `kaiserschmarrn_fertig` | Mahlzeit! Poldi isst deinen Kaiserschmarrn. |
| `kaiserschmarrn_karte_1` | Trenn die Eier. Schlag das Eiklar zu Schnee. |
| `kaiserschmarrn_karte_2` | Misch Dotter, Mehl, Milch und Zucker. Rühr den Schnee dazu. |
| `kaiserschmarrn_karte_3` | Gießt den Teig in die heiße Butter. Wer mag, streut Rosinen drauf. |
| `kaiserschmarrn_karte_4` | Wendet ihn zusammen und backt ihn goldbraun. |
| `kaiserschmarrn_karte_5` | Reißt ihn mit zwei Gabeln in Stücke. |
| `kaiserschmarrn_karte_6` | Streu Staubzucker drüber. Mahlzeit! |
| `kasnocken_schritt_1` | Rühr den Nockenteig! |
| `kasnocken_schritt_2` | Hoble die Nocken ins Wasser! |
| `kasnocken_schritt_3` | Rüttel die Pfanne! |
| `kasnocken_schritt_4` | Gib die Nocken in die Pfanne! |
| `kasnocken_schritt_5` | Reib den Käse drüber! |
| `kasnocken_schritt_6` | Streu die Zwiebel drüber! |
| `kasnocken_fertig` | Mahlzeit! Poldi isst deine Kasnocken. |
| `kasnocken_karte_1` | Rühr Mehl, Eier, Milch und Salz zu einem Teig. Lass ihn zehn Minuten rasten. |
| `kasnocken_karte_2` | Hobelt den Teig in kochendes Salzwasser. |
| `kasnocken_karte_3` | Röstet die Zwiebel in Butter goldbraun. |
| `kasnocken_karte_4` | Gebt die Nocken mit Butter in die Pfanne. |
| `kasnocken_karte_5` | Reibt würzigen Käse drüber und lasst ihn schmelzen. |
| `kasnocken_karte_6` | Streu die Zwiebel drüber. Mahlzeit! |
| `wiener_schnitzel_schritt_1` | Klopf das Fleisch flach! |
| `wiener_schnitzel_schritt_2` | Zieh es durch Mehl, Ei und Brösel! |
| `wiener_schnitzel_schritt_3` | Schwenk die Pfanne! |
| `wiener_schnitzel_schritt_4` | Leg das Schnitzel auf den Teller! |
| `wiener_schnitzel_schritt_5` | Tropf Zitrone drauf! |
| `wiener_schnitzel_fertig` | Mahlzeit! Poldi isst dein Wiener Schnitzel. |
| `wiener_schnitzel_karte_1` | Klopf das Kalbfleisch dünn. Salz es. |
| `wiener_schnitzel_karte_2` | Zieh es zuerst durch Mehl, dann durch Ei, dann durch Brösel. |
| `wiener_schnitzel_karte_3` | Backt es in viel heißem Butterschmalz goldbraun. Wendet es nur einmal. |
| `wiener_schnitzel_karte_4` | Lass es auf Küchenpapier abtropfen. Dazu passen Erdäpfel. |
| `wiener_schnitzel_karte_5` | Tropf Zitrone drauf. Mahlzeit! |
| `marillenknoedel_schritt_1` | Rühr den Topfenteig! |
| `marillenknoedel_schritt_2` | Leg die Marille auf den Teig! |
| `marillenknoedel_schritt_3` | Wickel die Marille ein! |
| `marillenknoedel_schritt_4` | Gib die Knödel ins Wasser! |
| `marillenknoedel_schritt_5` | Rüttel die Knödel in den Bröseln! |
| `marillenknoedel_schritt_6` | Streu Staubzucker drüber! |
| `marillenknoedel_fertig` | Mahlzeit! Poldi isst deine Marillenknödel. |
| `marillenknoedel_karte_1` | Misch Topfen, Butter, Ei, Mehl und Salz. Lass den Teig rasten. |
| `marillenknoedel_karte_2` | Nimm den Kern heraus. Leg die Marille auf den Teig. |
| `marillenknoedel_karte_3` | Drück den Teig rundherum gut zu. |
| `marillenknoedel_karte_4` | Lasst sie zwölf Minuten in heißem Wasser ziehen. |
| `marillenknoedel_karte_5` | Röstet Brösel in Butter. Rollt die Knödel darin. |
| `marillenknoedel_karte_6` | Streu Staubzucker drüber. Vorsicht, innen heiß! |
| `vanillekipferl_schritt_1` | Knet den Teig! |
| `vanillekipferl_schritt_2` | Bieg die Kipferl! |
| `vanillekipferl_schritt_3` | Leg die Kipferl aufs Blech! |
| `vanillekipferl_schritt_4` | Schieb das Blech ins Rohr! |
| `vanillekipferl_schritt_5` | Streu Vanillezucker drüber! |
| `vanillekipferl_fertig` | Mahlzeit! Poldi isst deine Vanillekipferl. |
| `vanillekipferl_karte_1` | Knet Mehl, Butter, Nüsse und Zucker zu einem Teig. |
| `vanillekipferl_karte_2` | Roll kleine Stücke und bieg sie zu Kipferln. |
| `vanillekipferl_karte_3` | Leg sie auf ein Blech mit Backpapier. |
| `vanillekipferl_karte_4` | Backt sie bei 175 Grad etwa zwölf Minuten. |
| `vanillekipferl_karte_5` | Streu Vanillezucker drüber, solange sie warm sind. |
| `apfelstrudel_schritt_1` | Zieh den Teig ganz dünn! |
| `apfelstrudel_schritt_2` | Schneid die Äpfel! |
| `apfelstrudel_schritt_3` | Streu die Äpfel auf den Teig! |
| `apfelstrudel_schritt_4` | Roll den Strudel ein! |
| `apfelstrudel_schritt_5` | Schieb den Strudel ins Rohr! |
| `apfelstrudel_schritt_6` | Streu Staubzucker drüber! |
| `apfelstrudel_fertig` | Mahlzeit! Poldi isst deinen Apfelstrudel. |
| `apfelstrudel_karte_1` | Zieh den Strudelteig auf einem Tuch ganz dünn. |
| `apfelstrudel_karte_2` | Schält die Äpfel und schneidet sie dünn. |
| `apfelstrudel_karte_3` | Misch Äpfel, Zimt, Zucker, Rosinen und Brösel. Streu sie drauf. |
| `apfelstrudel_karte_4` | Heb das Tuch und roll den Strudel ein. |
| `apfelstrudel_karte_5` | Bestreicht ihn mit Butter und backt ihn goldbraun. |
| `apfelstrudel_karte_6` | Streu Staubzucker drüber. Mahlzeit! |
| `semmelknoedel_schritt_1` | Schneid die Semmeln in Würfel! |
| `semmelknoedel_schritt_2` | Gieß die Eiermilch drüber! |
| `semmelknoedel_schritt_3` | Rühr alles gut um! |
| `semmelknoedel_schritt_4` | Form runde Knödel! |
| `semmelknoedel_schritt_5` | Gib die Knödel ins Wasser! |
| `semmelknoedel_schritt_6` | Streu Petersilie drüber! |
| `semmelknoedel_fertig` | Mahlzeit! Poldi isst deine Semmelknödel. |
| `semmelknoedel_karte_1` | Schneidet Semmeln von gestern in kleine Würfel. |
| `semmelknoedel_karte_2` | Verrühr Eier, Milch und Salz. Gieß die Eiermilch drüber. |
| `semmelknoedel_karte_3` | Misch geröstete Zwiebel, Petersilie und Mehl dazu. Lass alles rasten. |
| `semmelknoedel_karte_4` | Mach die Hände nass. Form runde Knödel. |
| `semmelknoedel_karte_5` | Kocht sie zwölf Minuten in Salzwasser. Es soll nur leicht blubbern. |
| `semmelknoedel_karte_6` | Streu Petersilie drüber. Mahlzeit! |
| `gulasch_schritt_1` | Schneid die Zwiebeln! |
| `gulasch_schritt_2` | Rühr die Zwiebeln braun! |
| `gulasch_schritt_3` | Streu den Paprika drüber! |
| `gulasch_schritt_4` | Gib das Fleisch dazu! |
| `gulasch_schritt_5` | Gieß die Suppe drüber! |
| `gulasch_schritt_6` | Leg eine Semmel dazu! |
| `gulasch_fertig` | Mahlzeit! Poldi isst dein Gulasch. |
| `gulasch_karte_1` | Schält viele Zwiebeln und schneidet sie fein. |
| `gulasch_karte_2` | Röstet die Zwiebeln in Öl braun. Rührt immer um. |
| `gulasch_karte_3` | Nehmt den Topf vom Herd. Rührt Paprika und etwas Essig ein. |
| `gulasch_karte_4` | Gebt Rindfleisch, Paradeismark, Salz und Majoran dazu. |
| `gulasch_karte_5` | Gießt Suppe drauf. Lasst alles zwei Stunden zugedeckt dünsten. |
| `gulasch_karte_6` | Leg eine Semmel dazu. Mahlzeit! |
| `mohnnudeln_schritt_1` | Knet den Erdäpfelteig! |
| `mohnnudeln_schritt_2` | Teil die Teigrolle! |
| `mohnnudeln_schritt_3` | Roll kleine Nudeln! |
| `mohnnudeln_schritt_4` | Gib die Nudeln ins Wasser! |
| `mohnnudeln_schritt_5` | Schwenk die Nudeln im Mohn! |
| `mohnnudeln_schritt_6` | Streu Staubzucker drüber! |
| `mohnnudeln_fertig` | Mahlzeit! Poldi isst deine Mohnnudeln. |
| `mohnnudeln_karte_1` | Zerdrück gekochte Erdäpfel. Knet Mehl, Dotter, Grieß und Butter ein. |
| `mohnnudeln_karte_2` | Roll den Teig zu einer Stange. Teil sie in kleine Stücke. |
| `mohnnudeln_karte_3` | Roll sie mit den Händen zu Nudeln mit spitzen Enden. |
| `mohnnudeln_karte_4` | Kocht sie in Salzwasser, bis sie oben schwimmen. |
| `mohnnudeln_karte_5` | Schwenkt sie in Butter. Gebt geriebenen Mohn dazu. |
| `mohnnudeln_karte_6` | Streu Staubzucker drüber. Mahlzeit! |
| `stephaniebraten_schritt_1` | Knet das Faschierte! |
| `stephaniebraten_schritt_2` | Leg die Eier drauf! |
| `stephaniebraten_schritt_3` | Wickel die Eier ein! |
| `stephaniebraten_schritt_4` | Schieb den Braten ins Rohr! |
| `stephaniebraten_schritt_5` | Schneid den Braten auf! |
| `stephaniebraten_schritt_6` | Gieß den Saft drüber! |
| `stephaniebraten_fertig` | Mahlzeit! Poldi isst deinen Stephaniebraten. |
| `stephaniebraten_karte_1` | Knet Faschiertes, Ei, Brösel, Zwiebel und Salz. Danach Hände waschen! |
| `stephaniebraten_karte_2` | Drück das Fleisch flach. Leg Gurkerl und harte Eier drauf. |
| `stephaniebraten_karte_3` | Schlag das Fleisch drüber. Form einen Wecken und streich ihn glatt. |
| `stephaniebraten_karte_4` | Bratet ihn bei 210 Grad etwa 45 Minuten. |
| `stephaniebraten_karte_5` | Schneidet dicke Scheiben. In der Mitte ist das Ei! |
| `stephaniebraten_karte_6` | Gießt den Bratensaft drüber. Mahlzeit! |
| `blechpizza_schritt_1` | Knet den Germteig! |
| `blechpizza_schritt_2` | Zieh den Teig aufs Blech! |
| `blechpizza_schritt_3` | Streich die Sauce drauf! |
| `blechpizza_schritt_4` | Reib den Käse drüber! |
| `blechpizza_schritt_5` | Leg die Salami drauf! |
| `blechpizza_schritt_6` | Schieb die Pizza ins Rohr! |
| `blechpizza_fertig` | Mahlzeit! Poldi isst deine Blechpizza. |
| `blechpizza_karte_1` | Knet Mehl, Germ, Wasser, Öl und Salz. Lass den Teig warm rasten. |
| `blechpizza_karte_2` | Zieh oder roll den Teig so groß wie das Blech. |
| `blechpizza_karte_3` | Streich Paradeissauce dünn drauf. Der Rand bleibt frei. |
| `blechpizza_karte_4` | Reib viel Käse drüber. Pass auf deine Finger auf! |
| `blechpizza_karte_5` | Leg drauf, was du magst: Salami, Mais oder Paprika. |
| `blechpizza_karte_6` | Backt sie bei 240 Grad etwa 20 Minuten. Mahlzeit! |
| `spaghetti_bolognese_schritt_1` | Schneid die Karotten! |
| `spaghetti_bolognese_schritt_2` | Rühr das Faschierte um! |
| `spaghetti_bolognese_schritt_3` | Gieß die Paradeiser dazu! |
| `spaghetti_bolognese_schritt_4` | Gib die Spaghetti ins Wasser! |
| `spaghetti_bolognese_schritt_5` | Gib das Sugo drauf! |
| `spaghetti_bolognese_schritt_6` | Reib Parmesan drüber! |
| `spaghetti_bolognese_fertig` | Mahlzeit! Poldi isst deine Spaghetti. |
| `spaghetti_bolognese_karte_1` | Schält Karotten, Zwiebel und Sellerie. Schneidet alles klein. |
| `spaghetti_bolognese_karte_2` | Röstet das Gemüse in Öl. Dann röstet das Faschierte mit. |
| `spaghetti_bolognese_karte_3` | Gießt Paradeiser aus der Dose dazu. Dünstet das Sugo 30 Minuten. |
| `spaghetti_bolognese_karte_4` | Kocht die Spaghetti in viel Salzwasser. |
| `spaghetti_bolognese_karte_5` | Gib Spaghetti auf den Teller und Sugo drauf. |
| `spaghetti_bolognese_karte_6` | Reib Parmesan drüber. Pass auf deine Finger auf! Mahlzeit! |
| `lasagne_schritt_1` | Rühr die weiße Sauce! |
| `lasagne_schritt_2` | Streich Sugo in die Form! |
| `lasagne_schritt_3` | Leg die Nudelblätter drauf! |
| `lasagne_schritt_4` | Gieß die weiße Sauce drüber! |
| `lasagne_schritt_5` | Reib Parmesan drüber! |
| `lasagne_schritt_6` | Schieb die Lasagne ins Rohr! |
| `lasagne_fertig` | Mahlzeit! Poldi isst deine Lasagne. |
| `lasagne_karte_1` | Schmelzt Butter und rührt Mehl ein. Rührt mit Milch, bis es dick ist. |
| `lasagne_karte_2` | Koch ein Sugo wie bei den Spaghetti. Streich etwas in die Form. |
| `lasagne_karte_3` | Leg Nudelblätter drauf. Dann wieder Sugo, Sauce und Blätter. |
| `lasagne_karte_4` | Oben sind Nudelblätter. Gieß die weiße Sauce drüber. |
| `lasagne_karte_5` | Reib Parmesan drüber. Pass auf deine Finger auf! |
| `lasagne_karte_6` | Backt sie bei 200 Grad etwa 25 Minuten. Mahlzeit! |

Texte ändern: Die Sätze zu einem Gericht stehen in seiner Datei in `data/recipes/`, die übrigen in `scripts/data/phrases.gd`.

## 6. Neues Gericht

Mit vorhandenen Gesten braucht es keinen Code: Bilder nach `art/` legen, `data/recipes/schnittlauchbrot.tres` in Godot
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
| `stir` | rühren |
| `sprinkle` | streuen |
| `crack` | Eier aufschlagen: dreimal antippen, die Anzahl steht in `amount` |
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
| `bake` | backen: das Blech ins Rohr ziehen, der Rest geht von selbst |

Wird aus einer Schüssel gegessen, `in_bowl` einschalten. Dann isst Poldi nur den Inhalt und nicht das erste Bild.

## 7. Automatisch getestet und veröffentlicht

Nach jedem Push auf `main` testet GitHub das Spiel (**Actions > Testen und veröffentlichen**). Nur wenn alles besteht:

- **Browser:** https://kuenstl.github.io/cooking-app/
- **APK fürs Tablet:** im Lauf ganz unten unter **Artifacts** die Datei `kueche-apk` laden und entpacken.
- **Bilder von jedem Schritt und Protokolle:** daneben in `tests-und-bilder`, auch wenn ein Test durchfällt.

**Repo, Website und Artifacts sind öffentlich.** Deshalb stoppt `tests/check_private.sh`, sobald eine Aufnahme in `audio/voice/`
liegt oder ein Bild oder Geräusch neu oder geändert ist. Neue Dateien zuerst selbst anschauen, dann erlauben mit
`tests/check_private.sh --allow`. Im GitHub-Secret `PRIVATE_WORDS` können Wörter stehen (eines pro Zeile, etwa ein Name),
die nirgends vorkommen dürfen.

Alle APKs sind mit demselben Schlüssel aus dem GitHub-Secret `ANDROID_DEBUG_KEYSTORE` signiert. Mit einem anderen Schlüssel müsste
die App deinstalliert werden, und die Pickerl wären weg.

## Lizenz der Schrift

Die Schrift Andika von SIL International ist für Leseanfänger gemacht und steht unter der Open Font License (`fonts/OFL.txt`).
Alle Bilder und Geräusche wurden eigens für dieses Spiel gemacht.
