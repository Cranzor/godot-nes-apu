extends AudioStreamPlayer

enum ChannelType {PULSE, TRIANGLE}
const sample_rate: int = 48000

var apu_clock_time: int = 420

var pulse_1_duty_cycle: float = 0.5
var pulse_1_low_raw_period: String
var pulse_1_high_raw_period: String
var pulse_1_repeated: int = 0
var pulse_1_hz: float
var pulse_1_volume: float = 1.0

var pulse_2_duty_cycle: float = 0.5
var pulse_2_low_raw_period: String
var pulse_2_high_raw_period: String
var pulse_2_repeated: int = 0
var pulse_2_hz: float
var pulse_2_volume: float = 1.0

var triangle_low_raw_period: String = "00"
var triangle_high_raw_period: String = "00"
var triangle_repeated: int = 0
var triangle_hz: float
var triangle_linear_counter_load: int
var triangle_linear_counter: int


func handle_apu_write(register_and_value: PackedStringArray):
	var register: String = register_and_value[0].to_upper()
	var value: String = register_and_value[1]
	
	match register:
		"4000" :
			set_pulse_duty_cycle(value, 1) # pulse 1: duty cycle and volume
			set_pulse_volume(value, 1)
		"4002" : pulse_1_low_raw_period = value # pulse 1: low 8 bits of raw period 
		"4003" : pulse_1_high_raw_period = value # pulse 1: high 3 bits of raw period
		"4004" :
			set_pulse_duty_cycle(value, 2) # pulse 2: duty cycle and volume
			set_pulse_volume(value, 2)
		"4006" : pulse_2_low_raw_period = value # pulse 2: low 8 bits of raw period
		"4007" : pulse_2_high_raw_period = value # pulse 2: high 3 bits of raw period
		"4008" : set_triangle_linear_counter_load(value)
		"400A" : triangle_low_raw_period = value # triangle: low 8 bits of raw period
		"400B" :
			triangle_high_raw_period = value # triangle: high 3 bits of raw period
			# writing to $400B raises the reload flag
			# the linear counter is then set to the load value and begins counting down again
			triangle_linear_counter = triangle_linear_counter_load
 

func get_raw_period(low_raw_period: String, high_raw_period: String) -> int:
	var low: String = String.num_int64(low_raw_period.hex_to_int(), 2).pad_zeros(8)
	var high: String = String.num_int64(high_raw_period.hex_to_int(), 2).pad_zeros(8)
	var combined: String = high + low
	var excised: String = combined.substr(5) # first 5 high bits are unused
	return excised.bin_to_int()


func get_hz_from_raw_period(raw_period: int, channel_type: int) -> float:
	if raw_period == 0: return 0
	if channel_type == ChannelType.PULSE: return round(111860.8 / raw_period - 1)
	else: return round(55930.4 / raw_period - 1)


func set_pulse_1_data() -> void:
	var raw_period: int = get_raw_period(pulse_1_low_raw_period, pulse_1_high_raw_period)
	var hz: float = get_hz_from_raw_period(raw_period, ChannelType.PULSE)
	if hz == pulse_1_hz: pulse_1_repeated += 1 # we will pass this number in to create a smooth wave form when the pitch is the same as the previous frame
	else: pulse_1_repeated = 0
	pulse_1_hz = hz
	var pulse_1: AudioStream = stream.get_sync_stream(0)
	pulse_1.data += PulseWave.generate_pulse_wave_data(hz, pulse_1_duty_cycle, sample_rate, pulse_1_volume, 1.0/60.0, pulse_1_repeated)


func set_pulse_2_data() -> void:
	var raw_period: int = get_raw_period(pulse_2_low_raw_period, pulse_2_high_raw_period)
	var hz: float = get_hz_from_raw_period(raw_period, ChannelType.PULSE)
	if hz == pulse_2_hz: pulse_2_repeated += 1 # we will pass this number in to create a smooth wave form when the pitch is the same as the previous frame
	else: pulse_2_repeated = 0
	pulse_2_hz = hz
	var pulse_2: AudioStream = stream.get_sync_stream(1)
	pulse_2.data += PulseWave.generate_pulse_wave_data(hz, pulse_2_duty_cycle, sample_rate, pulse_2_volume, 1.0/60.0, pulse_2_repeated)


func set_pulse_duty_cycle(value: String, channel: int) -> void:
	var bin_value: String = String.num_int64(value.hex_to_int(), 2).substr(0, 2).pad_zeros(2)
	var duty_cycle: float
	match bin_value:
		"00" : duty_cycle = .125
		"01" : duty_cycle = 0.25
		"10" : duty_cycle = 0.5
		"11" : duty_cycle = 0.75
	
	if channel == 1: pulse_1_duty_cycle = duty_cycle
	else: pulse_2_duty_cycle = duty_cycle


func set_pulse_volume(value: String, channel: int) -> void:
	var bin_value: String = String.num_int64(value.hex_to_int(), 2).substr(4, 4).pad_zeros(4)
	var volume: int = bin_value.bin_to_int()
	var remapped_volume: float = remap(volume, 0, 15, 1, 0)
	if channel == 1: pulse_1_volume = remapped_volume
	else: pulse_2_volume = remapped_volume


func set_triangle_data() -> void:
	var raw_period: int = get_raw_period(triangle_low_raw_period, triangle_high_raw_period)
	var hz: float = get_hz_from_raw_period(raw_period, ChannelType.TRIANGLE)
	if hz == triangle_hz: triangle_repeated += 1 # we will pass this number in to create a smooth wave form when the pitch is the same as the previous frame
	else: triangle_repeated = 0
	triangle_hz = hz
	var triangle: AudioStream = stream.get_sync_stream(2)
	var mute: bool = false
	if triangle_linear_counter == 0: mute = true # when the linear counter finishes counting down, the channel is muted
	triangle.data += TriangleWave.generate_triangle_wave_data(hz, sample_rate, mute, 1.0/60.0, triangle_repeated)


func set_triangle_linear_counter_load(value: String) -> void:
	triangle_linear_counter_load = value.hex_to_int()


func clock() -> void:
	apu_clock_time -= 4
	triangle_linear_counter -= 4
	triangle_linear_counter = clampi(triangle_linear_counter, 0, triangle_linear_counter_load)
	
	if apu_clock_time <= 0: apu_clock_time = 240
