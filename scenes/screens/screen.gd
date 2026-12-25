class_name Screen
extends Control
## Base of all screens. Screens only ask for another screen, main.gd switches.

signal navigate(screen: StringName, recipe: Recipe)

var recipe: Recipe


func go(screen: StringName, with_recipe: Recipe = null) -> void:
	navigate.emit(screen, with_recipe)
