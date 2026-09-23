extends AudioStreamPlayer

const sample_rate: int = 48000

var pulse_1_low_raw_period: String
var pulse_1_high_raw_period: String
var pulse_1_repeated: int = 0
var pulse_1_hz: float

var pulse_2_low_raw_period: String
var pulse_2_high_raw_period: String
var pulse_2_repeated: int = 0
var pulse_2_hz: float


func handle_apu_write(register_and_value: PackedStringArray):
	var register: String = register_and_value[0]
	var value: String = register_and_value[1]
	
	match register:
		"4000" : pass # pulse 1: duty cycle and volume
		"4002" : pulse_1_low_raw_period = value # pulse 1: low 8 bits of raw period 
		"4003" : pulse_1_high_raw_period = value # pulse 1: high 3 bits of raw period
		"4006" : pulse_2_low_raw_period = value # pulse 2: low 8 bits of raw period
		"4007" : pulse_2_high_raw_period = value # pulse 2: high 3 bits of raw period
 

func get_raw_period(low_raw_period: String, high_raw_period: String) -> int:
	var low: String = String.num_int64(low_raw_period.hex_to_int(), 2).pad_zeros(8)
	var high: String = String.num_int64(high_raw_period.hex_to_int(), 2).pad_zeros(8)
	var combined: String = high + low
	var excised: String = combined.substr(5) # first 5 high bits are unused
	return excised.bin_to_int()


func get_hz_from_raw_period(raw_period: int) -> float:
	return round(111860.8 / raw_period - 1)


func set_pulse_1_data() -> void:
	var raw_period: int = get_raw_period(pulse_1_low_raw_period, pulse_1_high_raw_period)
	var hz: float = get_hz_from_raw_period(raw_period)
	if hz == pulse_1_hz: pulse_1_repeated += 1 # we will pass this number in to create a smooth wave form when the pitch is the same as the previous frame
	else: pulse_1_repeated = 0
	pulse_1_hz = hz
	var pulse_1: AudioStream = stream.get_sync_stream(0)
	pulse_1.data += PulseWave.generate_pulse_wave_data(hz, 0.5, sample_rate, 1.0/60.0, pulse_1_repeated)


func set_pulse_2_data() -> void:
	var raw_period: int = get_raw_period(pulse_2_low_raw_period, pulse_2_high_raw_period)
	var hz: float = get_hz_from_raw_period(raw_period)
	if hz == pulse_2_hz: pulse_2_repeated += 1 # we will pass this number in to create a smooth wave form when the pitch is the same as the previous frame
	else: pulse_2_repeated = 0
	pulse_2_hz = hz
	var pulse_2: AudioStream = stream.get_sync_stream(1)
	pulse_2.data += PulseWave.generate_pulse_wave_data(hz, 0.5, sample_rate, 1.0/60.0, pulse_2_repeated)
