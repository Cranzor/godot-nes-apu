extends HBoxContainer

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

@export var white_key: ColorRect

var all_keys: Dictionary[int, ColorRect]
var pitch_to_key: Dictionary[float, int]

var pulse_1_key_press_each_frame: Array
var pulse_2_key_press_each_frame: Array
var triangle_key_press_each_frame: Array
var current_frame: int = 0
var start: bool = false


func _ready() -> void:
	Engine.time_scale = 1.00164666 # match nes frame rate of 60.0988. _physics_process() will tick 60.0988 times per second
	
	for i in num_white_keys + num_black_keys: # set each pitch to a piano key
		pitch_to_key[pitches[i]] = i + 1
	
	var counter: int = 0
	var multiplier: int = 0
	
	for i in num_white_keys: # assign each white key to a numbered key value
		var new_key: ColorRect = white_key.duplicate()
		add_child(new_key)
		
		var black_keys: PackedInt32Array = [2, 5, 7, 10, 12]
		counter += 1
		if counter in black_keys: counter += 1
		all_keys[counter + multiplier] = new_key
		if counter > 12:
			counter = 1
			multiplier += 12


func _physics_process(delta: float) -> void:
	for key in all_keys: # set all keys to white
		set_key_color(all_keys[key], Color.WHITE)
	
	if start and current_frame < pulse_1_key_press_each_frame.size(): # set key value if a note is being played on this frame
		if pulse_1_key_press_each_frame[current_frame] in all_keys: set_key_color(all_keys[pulse_1_key_press_each_frame[current_frame]], Color.BLUE)
		if pulse_2_key_press_each_frame[current_frame] in all_keys: set_key_color(all_keys[pulse_2_key_press_each_frame[current_frame]], Color.PURPLE)
		if triangle_key_press_each_frame[current_frame] in all_keys: set_key_color(all_keys[triangle_key_press_each_frame[current_frame]], Color.GREEN)
		current_frame += 1


func get_piano_key_from_pitch(pitch: float) -> int:
	return(pitch_to_key[find_closest(pitch)])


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


func set_key_color(key: ColorRect, color: Color) -> void:
	key.color = color
