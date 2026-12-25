extends SceneTree
## Looks into the exported game, because the export can lose data that is fine in the project.
## Started by run_all.sh with the exported pack.

func _initialize() -> void:
	var problems := 0
	# Loaded by path, because this script lies outside of the pack.
	var catalog := load("res://scripts/data/recipe_catalog.gd") as GDScript
	var recipes: Array = catalog.call("load_all")
	if recipes.is_empty():
		problems += 1
		printerr("FAILED: no recipes in the export")
	for recipe: Resource in recipes:
		var pictures: PackedStringArray = [recipe.get("sticker_image")]
		var dish: PackedStringArray = recipe.get("dish_images")
		var ingredients: Array = recipe.get("ingredients")
		if dish.is_empty() or ingredients.is_empty():
			problems += 1
			printerr("FAILED: dish pictures or ingredients got lost: ", recipe.get("id"))
		pictures.append_array(dish)
		for step: Resource in recipe.get("steps"):
			var card: PackedStringArray = step.get("card_images")
			if card.is_empty():
				problems += 1
				printerr("FAILED: card pictures got lost: ", step.get("text"))
			pictures.append_array(card)
			pictures.append_array(step.get("base_images"))
			var stages: PackedStringArray = step.get("stage_images")
			if stages.is_empty() and step.get("gesture") == "coat":
				problems += 1
				printerr("FAILED: stage pictures got lost: ", step.get("text"))
			pictures.append_array(stages)
		for picture in pictures:
			if not ResourceLoader.exists("res://art/%s.png" % picture):
				problems += 1
				printerr("FAILED: picture is missing in the export: ", picture)
	print("export: %d recipes, %d problems" % [recipes.size(), problems])
	quit(1 if problems > 0 else 0)
