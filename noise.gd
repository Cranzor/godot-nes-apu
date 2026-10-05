extends Node
class_name NoiseChannel

static var shift_register: int = 1
static var feedback_output: int
static var periodic_noise_mode: bool = false
static var clock: float


static func shift_register_clock() -> void:
	var shift_register_bin: String = String.num_int64(shift_register, 2).pad_zeros(15)

	var bit_0: String = shift_register_bin[-1]
	var bit_1: String = shift_register_bin[-2]
	var bit_6: String = shift_register_bin[-7]
	var feedback: String
	if periodic_noise_mode: feedback = String.num_int64(int(bit_0)^int(bit_6), 2)
	else: feedback = String.num_int64(int(bit_0)^int(bit_1), 2)
	feedback_output = feedback.bin_to_int()
	
	shift_register = shift_register>>1
	var new_shift_register_bin: String = String.num_int64(shift_register, 2).pad_zeros(15)
	new_shift_register_bin = feedback + new_shift_register_bin.erase(0, 1)
	shift_register = new_shift_register_bin.bin_to_int()


static func generate_noise_data(sample_rate: int, duration: float, period: int, volume_decrease: float = 1.0) -> PackedByteArray:
	var stream_data: PackedByteArray
	stream_data.resize(2)
	stream_data.fill(0)
	
	var val: float
	
	val = feedback_output
	val -= val * volume_decrease # multiply value by volume decrease amount. 0.0 = full volume, 1.0 = quiet
	val *= 32768 - 1 # remap each sample to the range [-32768, 32676]
	stream_data.encode_s16(0, val)
	
	return stream_data
