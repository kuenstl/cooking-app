class_name RecipeStep
extends Resource
## One step of a recipe. Pictures are file names from res://art/ without folder and extension.

## Name of the gesture scene in res://scenes/gestures/, e.g. "tap_place" or "spread".
@export var gesture := ""
## Instruction shown on screen and read aloud.
@export_multiline var text := ""
## Voice file in res://audio/voice/ without extension.
@export var voice := ""
## Icon next to the text.
@export var icon := ""
## How many things to move, for gestures that count. 0 uses the default of the gesture.
@export_range(0, 8) var amount := 0
## Sound when something lands, only for "drag_into". Empty: a splash.
@export var sound := ""
## Shows "Mit Erwachsenen": sharp knife, stove or oven in real life.
@export var needs_adult := false

@export_group("Pictures")
## What already lies on the board, from bottom to top. The first picture sets the shape.
@export var base_images: PackedStringArray
## What this step works with (bread, butter layer, chives, bowl).
@export var ingredient_image := ""
## How the ingredient changes on the way, one picture for each stop. Only for "coat".
@export var stage_images: PackedStringArray
## What moves with the finger (knife, pinch of chives). Optional.
@export var tool_image := ""
## A single small bit: falling chives, a drop, a slice, a piece of peel. Optional.
@export var piece_image := ""
## What it looks like afterwards: the cut ingredient, or a new layer on the food.
@export var result_image := ""

@export_group("Recipe card")
## Picture on the recipe card, from bottom to top.
@export var card_images: PackedStringArray
## Text for cooking in real life. Empty: same as text.
@export_multiline var card_text := ""
@export var card_voice := ""
