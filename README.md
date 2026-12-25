# Meine kleine Küche

Ein Kochspiel für ein Kind ab etwa 7 Jahren. Es lernt echte österreichische Gerichte mit Fingergesten.
Privat, ohne Internet, ohne Werbung, ohne Zeitdruck und ohne Verlieren.

Fertig ist das erste Gericht: **Schnittlauchbrot** (Tippen, Streichen, Schneiden, Streuen).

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

**Automatische Prüfung** (spielt das ganze Gericht einmal durch, dauert etwa eine halbe Minute):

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
| `butterstueck` | Butter auf der Rezeptkarte | |
| `murmel_froh`, `murmel_offen`, `murmel_kaut` | Murmeltier Murmel | Drei Bilder in gleicher Größe, damit nichts hüpft |
| `pickerl_schnittlauchbrot` | Pickerl fürs Kochbuch | |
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
| `schnittlauchbrot_schritt_1` | Leg das Brot aufs Brett! |
| `schnittlauchbrot_schritt_2` | Streich die Butter aufs Brot! |
| `schnittlauchbrot_schritt_3` | Schneid den Schnittlauch klein! |
| `schnittlauchbrot_schritt_4` | Streu den Schnittlauch aufs Brot! |
| `schnittlauchbrot_fertig` | Mahlzeit! Murmel isst dein Schnittlauchbrot. |
| `pickerl_bekommen` | Du hast ein Pickerl für dein Kochbuch bekommen! |
| `karte_einleitung` | So machst du es in echt. Hol dir einen Erwachsenen dazu! |
| `schnittlauchbrot_karte_1` | Leg ein Stück Schwarzbrot aufs Brett. |
| `schnittlauchbrot_karte_2` | Streich Butter aufs Brot. |
| `schnittlauchbrot_karte_3` | Schneidet den Schnittlauch zusammen klein. |
| `schnittlauchbrot_karte_4` | Streu den Schnittlauch drauf. Mahlzeit! |
| `kochbuch_offen` | Das ist dein Kochbuch! |

Texte ändern: Die Sätze zum Gericht stehen in `data/recipes/schnittlauchbrot.tres`, die übrigen in `scripts/data/phrases.gd`.

## 6. Neues Gericht

Mit vorhandenen Gesten braucht es keinen Code: Bilder nach `art/` legen, `data/recipes/schnittlauchbrot.tres` in Godot
duplizieren und im Inspektor ändern. Wichtig ist eine eigene `id`. Das Gericht erscheint von selbst in der Küche.

Vorhandene Gesten: `tap_place` (hinlegen), `spread` (streichen), `cut_swipe` (schneiden), `sprinkle` (streuen).

## Lizenz der Schrift

Die Schrift Andika von SIL International ist für Leseanfänger gemacht und steht unter der Open Font License (`fonts/OFL.txt`).
Alle Bilder und Geräusche wurden eigens für dieses Spiel gemacht.
