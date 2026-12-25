extends GestureBase
## Bend: pulling the ends of a dough roll down makes a crescent. "amount" is the number of rolls.

const ROLL_LENGTH := 350.0
const REACH := 200.0
## How far one half turns down, and how long the way of the finger is for it.
const TURN := 1.95
const PULL := 150.0
const STRIPS := 48

@export_range(1, 5) var default_amount := 3

var _places: PackedVector2Array = []
var _rolls: Array[Control] = []
## Two values for each roll, left and right: 0.0 is straight, 1.0 is bent.
var _bent: PackedFloat32Array = []
var _picture: Texture2D


func _build() -> void:
	_picture = Art.texture(step.ingredient_image)
	var amount := step.amount if step.amount > 0 else default_amount
	var gap := BOARD_RECT.size.x / amount
	for i in amount:
		var offset := 0.0 if amount == 1 else (-190.0 if i % 2 == 0 else 80.0)
		_places.append(Vector2(BOARD_RECT.position.x + gap * (i + 0.5), BOARD_RECT.get_center().y + offset))
		_bent.append_array([0.0, 0.0])
		var roll := Control.new()
		roll.position = _places[i]
		roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
		roll.draw.connect(_draw_roll.bind(i))
		add_child(roll)
		_rolls.append(roll)


## Draws the picture in narrow strips along the bent middle line, so it works with any picture.
func _draw_roll(index: int) -> void:
	var height := ROLL_LENGTH * _picture.get_height() / maxf(_picture.get_width(), 1.0)
	for side in 2:
		var direction := -1.0 if side == 0 else 1.0
		var at := Vector2.ZERO
		var length := ROLL_LENGTH / 2.0 / STRIPS
		# A thick roll has no room on the inside of the bend. It is squeezed there, so that the strips never cross.
		var bend_radius := ROLL_LENGTH / 2.0 / maxf(_bent[index * 2 + side] * TURN, 0.001)
		var inner := minf(height / 2.0, bend_radius * 0.9)
		for k in STRIPS:
			var first := _bent[index * 2 + side] * TURN * k / STRIPS
			var second := _bent[index * 2 + side] * TURN * (k + 1) / STRIPS
			var next := at + Vector2(direction * cos((first + second) / 2.0), sin((first + second) / 2.0)) * length
			var up_first := Vector2(direction * sin(first), -cos(first))
			var up_second := Vector2(direction * sin(second), -cos(second))
			var u_first := 0.5 + direction * 0.5 * k / STRIPS
			var u_second := 0.5 + direction * 0.5 * (k + 1) / STRIPS
			_rolls[index].draw_polygon([at + up_first * height / 2.0, next + up_second * height / 2.0,
					next - up_second * inner, at - up_first * inner], [Color.WHITE],
					[Vector2(u_first, 0), Vector2(u_second, 0), Vector2(u_second, 1), Vector2(u_first, 1)], _picture)
			at = next


func _end(index: int) -> Vector2:
	var side := -1.0 if index % 2 == 0 else 1.0
	return _places[floori(index / 2.0)] + Vector2(side * 125.0, 0)


## The closest end that is not bent yet.
func _nearest(at: Vector2) -> int:
	var best := -1
	for i in _bent.size():
		# Below the end there is more room, because that is where the finger goes.
		var distance := (_end(i) - at + Vector2(0, clampf(at.y - _end(i).y, 0.0, PULL))).length()
		if _bent[i] < 1.0 and distance < REACH and (best < 0 or _end(i).distance_to(at) < _end(best).distance_to(at)):
			best = i
	return best


func _touch_down(_finger: int, at: Vector2) -> void:
	Sfx.play("knopf")
	if _nearest(at) < 0:
		_wiggle(_rolls[floori(maxi(_first_open(), 0) / 2.0)])


func _touch_move(_finger: int, from: Vector2, to: Vector2) -> void:
	var index := _nearest(from)
	if index < 0:
		return
	# Down counts fully, any other direction a little.
	var way := maxf(to.y - from.y, 0.0) + absf(to.x - from.x) * 0.35
	_bent[index] = minf(_bent[index] + way / PULL, 1.0)
	_rolls[floori(index / 2.0)].queue_redraw()
	if _bent[index] >= 1.0:
		Sfx.play("plumps", 0.12)
	var total := 0.0
	for value in _bent:
		total += value
	_set_progress(total / _bent.size() * 0.999)
	if _first_open() < 0:
		_finish()


func _first_open() -> int:
	for i in _bent.size():
		if _bent[i] < 1.0:
			return i
	return -1


func _hint_points() -> PackedVector2Array:
	var end := _end(maxi(_first_open(), 0))
	return [end, end + Vector2(0, 170)]


func _play_finish() -> void:
	for roll in _rolls:
		var tween := roll.create_tween()
		tween.tween_property(roll, "scale", Vector2(1.12, 1.12), 0.12)
		tween.tween_property(roll, "scale", Vector2.ONE, 0.16)
	await create_tween().tween_interval(0.7).finished
