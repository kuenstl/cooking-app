# Meine kleine Küche

A private 2D cooking game for one 7-year-old girl. She learns real dishes with finger gestures:
mostly Austrian ones, and Italian ones that are at home in Austrian kitchens (pizza, spaghetti, lasagne).
Godot 4.8, GDScript only (no C#). One target device: Samsung Galaxy Tab A11+ (11", 1920x1200, landscape, no S Pen).
The developer works on Ubuntu.

## Hard rules
- No ads, in-app purchases, analytics, accounts, external links or third-party SDKs.
- Fully offline. The Android export preset must not request INTERNET or any other permission.
- No timers, no failing, no daily rewards or streaks. No scores or stars to compare either.
- Original art only. No existing characters or brands.

## Design for age 7
- All player-facing text is simple **Austrian** German (Erdäpfel, Paradeiser, Schlagobers, Topfen, Pickerl),
  also in the Italian dishes.
- The look is **Austrian, not Bavarian**: red-white-red, green and wood. No blue-and-white checks, cloths or dishes.
- Everything she can tap has a thick lower edge or is yellow (`BigButton`, `SignLabel`). Plain boxes have a thin border.
- Every step has an icon and is read aloud. Step icons show the movement and never one certain ingredient.
- Voice: a file from `audio/voice/` if present, otherwise German text-to-speech, otherwise silence. Never crash.
  The files are made by `tools/make_voices.py` (Azure, German voice Klaus). After changing a sentence, delete its file
  and run the tool. It costs a little money, so ask first.
- Touch targets at least 160 px. Generous gesture tolerance. Instant picture and sound feedback.
- If she makes no progress for a few seconds, an animated hand shows the gesture.
- `needs_adult` on a step shows the "Mit Erwachsenen" symbol. Use it for a sharp knife, stove or oven in real life.

## Technical rules
- Compatibility renderer, 1920x1200 viewport, stretch `canvas_items`, aspect `expand`.
- Godot 4 syntax only. Check the 4.8 docs when unsure
  (class docs: `https://raw.githubusercontent.com/godotengine/godot/4.8-stable/doc/classes/<Class>.xml`).
- Statically typed GDScript, tabs, no script warnings.
- Gestures read only `InputEventScreenTouch` / `InputEventScreenDrag`. The mouse is turned into touch by
  `emulate_touch_from_mouse`, so everything can be tested on Ubuntu.
- Progress is saved in `user://` only.

## How it fits together
- `scenes/main.gd` switches screens. Screens emit `navigate(screen, recipe)` and never load each other.
- `data/recipes/*.tres` are `Recipe` resources made of `RecipeStep`s. `RecipeCatalog` finds them on its own.
- `scenes/screens/cooking.gd` loads `scenes/gestures/<step.gesture>.tscn` for each step.
- Every gesture extends `GestureBase`: `setup(step)`, `start()`, `show_hint()`, signals `progress(value)` and
  `completed`. Subclasses override only the `_build`, `_touch_*`, `_hint_points` and `_play_finish` hooks.
- Pictures are named without folder or extension (`"brot"` is `res://art/brot.png`) and loaded through `Art`.
  Code must cope with any picture size and shape, because placeholders get replaced by scanned drawings.
- Gestures: `tap_place`, `drag_into`, `spread`, `cut_swipe`, `peel`, `grate`, `pour`, `stir`, `sprinkle`,
  `crack`, `separate` (extends `crack`), `flip`, `roll`, `shape`, `whisk` (extends `stir`), `tear`, `shake`, `pound`, `coat` (uses `stage_images`),
  `wrap`, `knead`, `bend`, `stretch`, `bake`, `braid`. Cutting and peeling share `SwipeSections`. Bowl dishes stack `<name>_in_schuessel` pictures (640x640) on `schuessel`.
- The character is Poldi, a male bear with a red-white-red scarf (`baer_*`).
- The kitchen background has a counter, and `regal` is the shelf above it. Dishes stand on both, so `kitchen.gd` and the
  pictures share their heights. One-line names go through `FitText`, because names get long.
- Nothing is ever cut off at an edge. Kitchen (6 dishes), cookbook (8) and recipe card (6 steps) have pages with arrows.
- Dishes open one after the other: `RecipeCatalog.open_dishes` keeps three uncooked ones open, and every new sticker
  opens the next. The next dish waits under a cover (`glocke`). A dish with a sticker is never covered again.
- A dish starts with its raw ingredients. No dough or cut onion appears ready-made.
- A dish with other names in other states has `regions` (`RecipeRegion`): the recipe card shows them with flags.
  Kasnocken is the only one: Kasnocken (Salzburg), Kasspatzln (Tirol), Käsknöpfle or Kässpätzle (Vorarlberg).
- Amounts (`amount`, `makes`) stand only on the recipe card. Count things or spoons where possible, otherwise g, l or ml, no cups.
- `FoodStack` draws layers on top of a base picture and clips them to its shape.

## Adding a dish
1. Add the pictures to `art/`.
2. Copy a file in `data/recipes/` and edit it. Give it a new `id`.
3. Only if a gesture is missing: add `scenes/gestures/<name>.gd` and `.tscn` extending `GestureBase`.
4. A new gesture also needs a case in `_play_step` in `tests/run_tests.gd`, and in `NEEDS`, `_do_right`, `_do_sloppy` and
   `_do_wrong` in `tests/more_tests.gd`.
5. New pictures and sounds block publishing until the developer has looked at them: `tests/check_private.sh --allow`.
   Never run this for scanned drawings or recordings without asking, because repo and website are public.
6. Recipes from a cookbook: the ingredients and the method may be used, but write the texts in own words, draw own pictures,
   and never commit photos of the book.
7. Add the texts and pictures to the tables in `README.md`, then run the tests.

Done: Liptauer, Erdäpfelsalat, Palatschinken, Frittatensuppe, Grießnockerlsuppe,
Kaiserschmarrn, Kasnocken, Wiener Schnitzel, Marillenknödel, Vanillekipferl, Apfelstrudel, Semmelknödel, Gulasch,
Mohnnudeln, Stephaniebraten, Blechpizza, Spaghetti Bolognese, Lasagne, Striezel.
This was the whole list. Schnittlauchbrot and Gurkensalat were removed on purpose. **Do not build another dish until asked.**

## Design review
`.impeccable/critique/` holds the last design critique with open points.

## Commands
```bash
godot --headless --import                                 # import, shows script errors
tests/run_all.sh /path/to/godot                           # all checks, a full play-through, and the exported pack
godot --headless --fixed-fps 60 res://tests/more_tests.tscn -- --part=touch:liptauer   # one part, see more_tests.gd
godot --headless --export-debug "Android" build/kueche.apk
godot --headless --export-release "Web" build/web/index.html
```
`.github/workflows/build.yml` tests every push to `main`, then publishes the web build and builds the signed APK.
Never weaken a test to make it pass.

## Android and export traps
- Godot adds INTERNET by itself for one-click deploy with "Remote Debug". Install the exported APK with
  `adb install -r` instead, and check it with `aapt2 dump permissions`.
- `addons/android_manifest` adds the text-to-speech `<queries>` entry that Android 11+ asks for. It only works
  with the Gradle build, so keep `use_gradle_build` on.
- **Never write `@export var x: PackedStringArray = []`** (or any other Packed*Array). Godot 4.8 then silently drops the
  values during export, while everything looks fine in the editor. Leave out the `= []`. `tests/check_export.gd` checks it.
- Every text-to-speech call runs in the worker thread of `voice.gd`. A speech service that does not answer blocks its
  caller, so one call on the main thread is enough to freeze the game. Only the website has no threads and calls it directly.
- Network voices are skipped in `voice.gd`, because the tablet may be offline.

## Working style
- Commit in small steps. Stop after the agreed milestone.
- Say plainly what could not be tested.
