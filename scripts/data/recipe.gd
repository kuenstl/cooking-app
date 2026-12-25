class_name Recipe
extends Resource
## A dish. Save it as a .tres file in res://data/recipes/ and it shows up in the kitchen.

## Never change the id later: the saved stickers use it.
@export var id := ""
@export var title := ""
@export var title_voice := ""
## Position in the kitchen and the cookbook.
@export var order := 0
## The finished dish, from bottom to top.
@export var dish_images: PackedStringArray = []
@export var sticker_image := ""
@export_multiline var finish_text := ""
@export var finish_voice := ""
@export var ingredients: Array[RecipeIngredient] = []
@export var steps: Array[RecipeStep] = []
