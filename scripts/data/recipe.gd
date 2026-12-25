class_name Recipe
extends Resource
## A dish. Save it as a .tres file in res://data/recipes/ and it shows up in the kitchen.

## Never change the id later: the saved stickers use it.
@export var id := ""
@export var title := ""
## Only for dishes with different names in Austria. The recipe card shows them instead of the title.
@export var regions: Array[RecipeRegion] = []
## Position in the kitchen and the cookbook.
@export var order := 0
## The finished dish, from bottom to top.
@export var dish_images: PackedStringArray
## The first picture is a bowl or plate that must not be eaten.
@export var in_bowl := false
@export var sticker_image := ""
@export_multiline var finish_text := ""
@export var finish_voice := ""
## What the amounts are for, for example "für 4" or "für 8 Knödel".
@export var makes := ""
@export var ingredients: Array[RecipeIngredient] = []
@export var steps: Array[RecipeStep] = []
