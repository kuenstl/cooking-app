class_name RecipeCatalog
extends RefCounted
## Finds all recipes in res://data/recipes/.

const FOLDER := "res://data/recipes/"

static func load_all() -> Array[Recipe]:
	var recipes: Array[Recipe] = []
	# list_directory() also works in the exported app, where DirAccess would only see converted files.
	for file in ResourceLoader.list_directory(FOLDER):
		if not (file.ends_with(".tres") or file.ends_with(".res")):
			continue
		var recipe := ResourceLoader.load(FOLDER + file) as Recipe
		if recipe == null or recipe.id.is_empty() or recipe.steps.is_empty():
			push_warning("Kein gültiges Rezept: " + file)
			continue
		recipes.append(recipe)
	recipes.sort_custom(func(a: Recipe, b: Recipe) -> bool: return a.order < b.order)
	return recipes
