extends GestureBase
## Put in: drag several things into the pot, one after the other or with several fingers.

const ITEM_SIZE := Vector2(200, 200)
const GRAB_DISTANCE := 170.0
const TOLERANCE := 120.0

@export_range(1, 8) var default_amount := 4

var _pot: FoodStack
var _items: Array[TextureRect] = []
var _homes: PackedVector2Array = []
var _waiting: Array[int] = []
## Which item each finger holds.
var _held: Dictionary[int, int] = {}


func _build() -> void:
	_pot = _add_food(step.base_images, FOOD_RECT)
	var amount := step.amount if step.amount > 0 else default_amount
	var rows := ceili(amount / 2.0)
	for i in amount:
		var row := floori(i / 2.0)
		var home := Vector2(130 + 210 * (i % 2), 700 + (row - (rows - 1) / 2.0) * 215)
		_homes.append(home)
		_items.append(_add_picture(step.ingredient_image, ITEM_SIZE, home))
		_waiting.append(i)


func _touch_down(finger: int, at: Vector2) -> void:
	var best := -1
	for i in _waiting:
		if _held.values().has(i) or _homes[i].distance_to(at) > GRAB_DISTANCE:
			continue
		if best < 0 or _homes[i].distance_to(at) < _homes[best].distance_to(at):
			best = i
	if best < 0:
		for i in _waiting:
			_wiggle(_items[i])
		return
	_held[finger] = best
	Sfx.play("knopf")
	_items[best].z_index = 10
	_move_item(best, at)


func _touch_move(finger: int, _from: Vector2, to: Vector2) -> void:
	if _held.has(finger):
		_move_item(_held[finger], to)


func _touch_up(finger: int, at: Vector2) -> void:
	if not _held.has(finger):
		return
	var index := _held[finger]
	_held.erase(finger)
	if FOOD_RECT.grow(TOLERANCE).has_point(at):
		_put_in(index)
	else:
		var tween := _items[index].create_tween()
		tween.tween_property(_items[index], "position", _homes[index] - ITEM_SIZE / 2.0, 0.35) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _move_item(index: int, at: Vector2) -> void:
	_items[index].position = at - ITEM_SIZE / 2.0


func _put_in(index: int) -> void:
	_waiting.erase(index)
	Sfx.play("platsch" if step.sound.is_empty() else step.sound, 0.08)
	_items[index].z_index = 0
	var place := FOOD_RECT.get_center() + Vector2.from_angle(TAU * index / _items.size() + 0.7) * 130.0
	var tween := _items[index].create_tween().set_parallel()
	tween.tween_property(_items[index], "position", place - ITEM_SIZE / 2.0, 0.25)
	tween.tween_property(_items[index], "scale", Vector2(0.9, 0.9), 0.25)
	_set_progress(float(_items.size() - _waiting.size()) / _items.size())
	if _waiting.is_empty():
		_finish()


func _hint_points() -> PackedVector2Array:
	return [_homes[_waiting[0]], FOOD_RECT.get_center()]


func _play_finish() -> void:
	await _blend_into_result(_pot, _items)
