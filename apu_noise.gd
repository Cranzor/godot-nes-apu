extends APUChannel
class_name APUNoise

var linear_feedback_shift_register: int = 1
var mode: int
var feedback_output: int


func get_sample() -> int:
	if length_counter <= 0: return 0
	
	var output_vol: int
	if constant_volume: output_vol = volume
	else: output_vol = envelope_decay_level_counter
	
	return feedback_output * output_vol


func set_mode(value: String) -> void:
	mode = BinOps.get_value_of_bits(value, 7, 7)


func set_noise_period(value: String) -> void:
	var val: int = BinOps.get_value_of_bits(value, 0, 3)
	var periods: PackedInt32Array = [4, 8, 16, 32, 64, 96, 128, 160, 202, 254, 380, 508, 762, 1016, 2034, 4068]
	period = periods[val]


func shift_register_clock() -> void:
	var shift_register_bin: String = String.num_int64(linear_feedback_shift_register, 2).pad_zeros(15)

	var bit_0: String = shift_register_bin[-1]
	var bit_1: String = shift_register_bin[-2]
	var bit_6: String = shift_register_bin[-7]
	var feedback: String
	if mode: feedback = String.num_int64(int(bit_0)^int(bit_6), 2)
	else: feedback = String.num_int64(int(bit_0)^int(bit_1), 2)
	feedback_output = feedback.bin_to_int()
	
	linear_feedback_shift_register = linear_feedback_shift_register>>1
	var new_shift_register_bin: String = String.num_int64(linear_feedback_shift_register, 2).pad_zeros(15)
	new_shift_register_bin = feedback + new_shift_register_bin.erase(0, 1)
	linear_feedback_shift_register = new_shift_register_bin.bin_to_int()
