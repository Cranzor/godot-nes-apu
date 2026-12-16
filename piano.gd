extends Control

var pitches: PackedFloat64Array = [
27.50000, 29.13524, 30.86771, 32.70320, 34.64783, 36.70810, 38.89087, 41.20344, 43.65353, 46.24930, 48.99943, 51.91309, # 1-12
55.00000, 58.27047, 61.73541, 65.40639, 69.29566, 73.41619, 77.78175, 82.40689, 87.30706, 92.49861, 97.99886, 103.8262, # 13-24
110.0000, 116.5409, 123.4708, 130.8128, 138.5913, 146.8324, 155.5635, 164.8138, 174.6141, 184.9972, 195.9977, 207.6523, # 25-36
220.0000, 233.0819, 246.9417, 261.6256, 277.1826, 293.6648, 311.1270, 329.6276, 349.2282, 369.9944, 391.9954, 415.3047, # 37-48
440.0000, 466.1638, 493.8833, 523.2511, 554.3653, 587.3295, 622.2540, 659.2551, 698.4565, 739.9888, 783.9909, 830.6094, # 49-60
880.0000, 932.3275, 987.7666, 1046.502, 1108.731, 1174.659, 1244.508, 1318.510, 1396.913, 1479.978, 1567.982, 1661.219, # 61-72
1760.000, 1864.655, 1975.533, 2093.005, 2217.461, 2349.318, 2489.016, 2637.020, 2793.826, 2959.955, 3135.963, 3322.438, # 73-84
3520.000, 3729.310, 3951.066, 4186.009 # 85-88
]

var num_white_keys: int = 52
var num_black_keys: int = 36

var all_keys: Dictionary[int, PianoKey]
var pitch_to_key: Dictionary[float, int]

var key_presses_each_frame: Dictionary[int, Array]
var current_frame: int = 0
var start: bool = false

var white_key: PianoKey = PianoKey.new()
var black_key: PianoKey = PianoKey.new()
var dividing_line: ColorRect = ColorRect.new()

const WHITE_KEY_SIZE: Vector2 = Vector2(21.0, 80.0)
const BLACK_KEY_SIZE: Vector2 = Vector2(11.0, 45.0)

enum {PULSE_1, PULSE_2, TRIANGLE}
const channel_colors: Array[Color] = [Color("ff7085"), Color("ffbf66"), Color("57b3ff")]

@export var falling_notes: Control
@export var stars_cover: ColorRect
@export var world_environment: WorldEnvironment

var tween: Tween

var change_key_colors_instantly: bool = true

var hide_falling_notes: bool = false
var first_triangle_note_frame: int = 0

var hidden_notes: Array[Panel]


func _ready() -> void:
	Engine.time_scale = 1.00164666 # match nes frame rate of 60.0988. _physics_process() will tick 60.0988 times per second
	set_up_dividing_line()
	
	for i in num_white_keys + num_black_keys: # set each pitch to a piano key
		pitch_to_key[pitches[i]] = i + 1
	
	generate_piano_keys()


func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("reveal_hidden_notes"):
		var all_falling_notes = falling_notes.get_children()
		for note in all_falling_notes:
			note.show()
			
		var tween: Tween = get_tree().create_tween()
		tween.tween_property(stars_cover, "modulate", Color(1, 1, 1, 0), 0.1)
	
		tween = get_tree().create_tween()
		tween.tween_property(world_environment.environment, "glow_bloom", 0.175, 0.3)



func generate_piano_keys() -> void:
	var counter: int = 0
	var overall_count: int = 0
	var key_pos_x: int = 30
	
	for i in num_white_keys: # assign each white key to a numbered key value
		var new_white_key: PianoKey = white_key.duplicate()
		new_white_key.position.x = key_pos_x
		key_pos_x += WHITE_KEY_SIZE.x
		
		var new_div_line: ColorRect = dividing_line.duplicate()
		new_div_line.position.x = new_white_key.position.x - 1
		
		var black_key_numbers: PackedInt32Array = [2, 5, 7, 10, 12]
		counter += 1
		if counter in black_key_numbers: # add black key
			var new_black_key: PianoKey = black_key.duplicate()
			new_black_key.is_white_key = false
			new_black_key.position.x = new_white_key.position.x - BLACK_KEY_SIZE.x / 2
			new_black_key.position.y -= 1
			new_black_key.z_index = 1
			add_child(new_black_key)
			all_keys[counter + overall_count] = new_black_key
			counter += 1
			set_key_style_box(new_black_key, false)
		all_keys[counter + overall_count] = new_white_key
		if counter > 12:
			counter = 1
			overall_count += 12
		add_child(new_white_key)
		set_key_style_box(new_white_key)
		if i > 0: add_child(new_div_line)


func set_key_style_box(key: PianoKey, is_white: bool = true) -> void:
	var style_box: StyleBoxFlat = StyleBoxFlat.new()
	style_box.resource_local_to_scene = true
	style_box.corner_radius_bottom_left = 4
	style_box.corner_radius_bottom_right = 4
	
	# white key
	if is_white:
		style_box.bg_color = Color.WHITE
		key.size = WHITE_KEY_SIZE
		key.set("theme_override_styles/panel", style_box.duplicate())

	# black key
	else:
		style_box.bg_color = Color.BLACK
		key.size = BLACK_KEY_SIZE
		key.set("theme_override_styles/panel", style_box.duplicate())


func set_up_dividing_line() -> void:
	dividing_line.color = Color.DIM_GRAY
	dividing_line.size = Vector2(1, WHITE_KEY_SIZE.y - 2)


func _physics_process(delta: float) -> void:
	var played_this_frame: Array
	
	if start and current_frame < key_presses_each_frame[PULSE_1].size(): # set key value if a note is being played on this frame
		var pulse_1_key_press: int = key_presses_each_frame[PULSE_1][current_frame]
		var pulse_2_key_press: int = key_presses_each_frame[PULSE_2][current_frame]
		var triangle_key_press: int = key_presses_each_frame[TRIANGLE][current_frame]
		
		if pulse_1_key_press in all_keys: played_this_frame = handle_key_press_this_frame(pulse_1_key_press, channel_colors[PULSE_1], played_this_frame)
		if pulse_2_key_press in all_keys: played_this_frame = handle_key_press_this_frame(pulse_2_key_press, channel_colors[PULSE_2], played_this_frame)
		if triangle_key_press in all_keys: played_this_frame = handle_key_press_this_frame(triangle_key_press, channel_colors[TRIANGLE], played_this_frame)
		
		current_frame += 1
		falling_notes.position.y += 1
	
	for key_counter in all_keys:
		var key: PianoKey = all_keys[key_counter]
		if key.started_playing and key not in played_this_frame:
			reset_key_color(key)
			key.started_playing = false


func handle_key_press_this_frame(channel_key_press: int, color: Color, played_this_frame: Array) -> Array:
	var key: PianoKey = all_keys[channel_key_press]
	if not key.started_playing: set_key_color(key, color, false, change_key_colors_instantly)
	var new_played_this_frame: Array = played_this_frame.duplicate()
	new_played_this_frame.append(key)
	return new_played_this_frame


func get_piano_key_from_pitch(pitch: float) -> int:
	return(pitch_to_key[find_closest(pitch)])


func handle_frame_update(channel: int, pitch: float, muted: bool = false) -> void:
	var key_num: int = get_piano_key_from_pitch(pitch)
	if !key_presses_each_frame.has(channel): key_presses_each_frame[channel] = []
	if not muted: key_presses_each_frame[channel].append(key_num)
	else: key_presses_each_frame[channel].append(0)


func reset_display() -> void:
	falling_notes.position.y -= current_frame
	current_frame = 0

	stars_cover.modulate = Color.WHITE
	world_environment.environment.glow_bloom = 0
	for note in hidden_notes:note.visible = false


func create_channel_falling_notes(channel: int, color: Color) -> void:
	var last_key_num: int
	var consecutive: int = 1
	var screen_height: int = get_viewport_rect().size.y
	
	for key_index in key_presses_each_frame[channel].size():
		if first_triangle_note_frame > 0 and key_index > first_triangle_note_frame: hide_falling_notes = true
		else: hide_falling_notes = false
		
		var key_num: int = key_presses_each_frame[channel][key_index]
		if key_num == last_key_num: consecutive += 1
		else:
			if last_key_num in all_keys: # if not 0 or above 88
				var key: PianoKey = all_keys[last_key_num]
				var note: Panel = Panel.new()
				note.position = Vector2(key.position.x, -key_index + screen_height - WHITE_KEY_SIZE.y)
				note.size = Vector2(key.size.x, consecutive)
				var note_style_box: StyleBoxFlat = StyleBoxFlat.new()
				note_style_box.bg_color = color
				note_style_box.corner_radius_top_left = 2
				note_style_box.corner_radius_top_right = 2
				note_style_box.corner_radius_bottom_left = 2
				note_style_box.corner_radius_bottom_right = 2
				note.set("theme_override_styles/panel", note_style_box)
				if hide_falling_notes or channel == TRIANGLE:
					note.visible = false
					hidden_notes.append(note)
				falling_notes.add_child(note)
			consecutive = 1
		last_key_num = key_num


func generate_falling_notes() -> void:
	create_channel_falling_notes(TRIANGLE, channel_colors[TRIANGLE])
	
	for i in key_presses_each_frame[TRIANGLE].size():
		var value = key_presses_each_frame[TRIANGLE][i]
		if value != 0:
			first_triangle_note_frame = i
			break
	
	print(first_triangle_note_frame)
	
	create_channel_falling_notes(PULSE_1, channel_colors[PULSE_1])
	create_channel_falling_notes(PULSE_2, channel_colors[PULSE_2])


func find_closest(val: float): # adapted from https://www.geeksforgeeks.org/dsa/find-closest-number-array/
	var res: float = pitches[0]
	var lo: int = 0
	var hi: int = pitches.size() - 1
	var mid: int

	while lo <= hi:
		mid = lo + (hi - lo) / 2

		if abs(pitches[mid] - val) < abs(res - val):
			res = pitches[mid]

		elif abs(pitches[mid] - val) == abs(res - val):
			res = max(res, pitches[mid])

		if pitches[mid] == val:
			return pitches[mid]
		elif pitches[mid] < val:
			lo = mid + 1
		else:
			hi = mid - 1

	return res


func set_key_color(key: PianoKey, color: Color, reset: bool, instant: bool = false) -> void:
	var style_box: StyleBoxFlat = key.get("theme_override_styles/panel")
	
	if instant: style_box.bg_color = color
	else:
		var time: float = 0.05
		tween = create_tween()
		tween.tween_property(style_box, "bg_color", color, time)

	if not reset: key.started_playing = true


func reset_key_color(key: PianoKey) -> void:
	if key.is_white_key: set_key_color(key, Color.WHITE, true, change_key_colors_instantly)
	else: set_key_color(key, Color.BLACK, true, change_key_colors_instantly)
