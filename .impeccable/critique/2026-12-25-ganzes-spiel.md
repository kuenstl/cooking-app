# Design critique: the whole game

Done by hand after the method on https://impeccable.style/docs/critique (design quality, usability, perspectives, priorities).
The Impeccable scanner was not run: it reads HTML and CSS, and this is a Godot game.
Basis: rendered screens at 1920x1200 of all four dishes, and the source. No child and no real tablet were involved.

## Strengths to keep
- One task per screen, big food in the middle, one short sentence.
- Warm outline style that is the same everywhere, and Poldi as host.
- No pressure: nothing can be lost, letting go is always harmless.

## Usability (0 to 4)
These numbers are only for the developer. The game itself never shows scores.

| Check | Before | After | Reason |
|---|---|---|---|
| She sees what is going on | 3 | 3 | Dots fill up while she works |
| Words and pictures from her world | 2 | 4 | Paprika step showed chives, potato step a cucumber |
| She can always go back | 4 | 4 | House button everywhere, Android back key |
| Same things look the same | 1 | 3 | White cards to tap looked like white boxes that do nothing |
| Mistakes are prevented | 4 | 4 | Generous areas, no failing |
| Seeing instead of remembering | 2 | 3 | Greeting could be heard but not read, nor heard again |
| Shortcuts for experts | n/a | n/a | |
| Nothing superfluous, good looks | 2 | 3 | Loud tablecloth, floating cards, half-empty cookbook |
| Getting unstuck | 3 | 3 | The hand shows the gesture after 5 seconds |
| Help | 3 | 4 | "Mit Erwachsenen" can now be tapped and is read aloud |
| **Total** | **24/36** | **31/36** | |

## Perspectives (assumptions, to be checked with her)
- **She, on her first day:** taps whatever looks thick or yellow, does not read small text, wants to touch the bear.
- **She, after the tenth time:** goes to the cookbook, wants to see what is still missing.
- **Parent at the stove:** reads the recipe card from an arm's length with flour on their hands.

## Priority issues, all fixed
1. **Kitchen:** cards floated over the scene and hid the window. Now the dishes stand on a shelf and on the counter.
2. **What can be tapped:** a thick lower edge or yellow now means "tap me", plain boxes are thin.
3. **Step icons:** neutral icons for peeling, cutting and sprinkling. Peeling has a real peeler in the hand.
4. **Recipe card:** step text 33 to 41 px (38 to 46 px with four steps), larger pictures, five steps are centred.
5. **Cookbook:** an open book with dashed places for missing stickers instead of a half-empty box.
6. **Tablecloth:** much paler, and titles no longer stand on the checks.

## Open questions
- Is 5 seconds too long until the hand shows a gesture she has never seen before?
- Does she understand that a pale sticker starts the cooking?
- Can the recipe card be read from an arm's length on the real tablet?
