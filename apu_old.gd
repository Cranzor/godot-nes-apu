extends AudioStreamPlayer

enum ChannelType {PULSE, TRIANGLE}
const SAMPLE_RATE: int = 48000
const CPU_FREQ: float = 1789773.0

var apu_clock_time: int = 420

var pulse_1_duty_cycle: String
var pulse_1_low_raw_period: String
var pulse_1_high_raw_period: String
var pulse_1_repeated: int = 0
var pulse_1_hz: float
var pulse_1_volume: float = 1.0
var pulse_1_phase: int = 0
var pulse_1_sequencer_timer: int = 0
var pulse_1_period: int = 0

var pulse_2_duty_cycle: String
var pulse_2_low_raw_period: String
var pulse_2_high_raw_period: String
var pulse_2_repeated: int = 0
var pulse_2_hz: float
var pulse_2_volume: float = 1.0
var pulse_2_phase: int = 0

var triangle_low_raw_period: String = "00"
var triangle_high_raw_period: String = "00"
var triangle_repeated: int = 0
var triangle_hz: float
var triangle_linear_counter_load: int
var triangle_linear_counter: int

var noise_period: int
var noise_volume: float = 1.0
var noise_length_counter: int = 0
@onready var noise: AudioStream = stream.get_sync_stream(3)
@onready var alt_pulse_1_stream: AudioStream = stream.get_sync_stream(0)


func handle_apu_write(register_and_value: PackedStringArray):
	var register: String = register_and_value[0].to_upper()
	var value: String = register_and_value[1]
	
	match register:
		"4000" :
			set_pulse_duty_cycle(value, 1) # pulse 1: duty cycle and volume
			set_pulse_volume(value, 1)
		"4002" :
			pulse_1_low_raw_period = value # pulse 1: low 8 bits of raw period
			set_pulse_1_period()
		"4003" :
			pulse_1_high_raw_period = value # pulse 1: high 3 bits of raw period
			pulse_1_phase = 0
			set_pulse_1_period()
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
		"400C" : set_noise_volume(value)
		"400E" :
			set_periodic_noise_mode(value)
			set_noise_period(value)
		"400F" : set_noise_length_counter(value)
 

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
	#pulse_1.data += PulseWave.generate_pulse_wave_data(hz, pulse_1_duty_cycle, SAMPLE_RATE, pulse_1_volume, 1.0/60.0, pulse_1_repeated)


func set_pulse_2_data() -> void:
	var raw_period: int = get_raw_period(pulse_2_low_raw_period, pulse_2_high_raw_period)
	var hz: float = get_hz_from_raw_period(raw_period, ChannelType.PULSE)
	if hz == pulse_2_hz: pulse_2_repeated += 1 # we will pass this number in to create a smooth wave form when the pitch is the same as the previous frame
	else: pulse_2_repeated = 0
	pulse_2_hz = hz
	var pulse_2: AudioStream = stream.get_sync_stream(1)
	#pulse_2.data += PulseWave.generate_pulse_wave_data(hz, pulse_2_duty_cycle, SAMPLE_RATE, pulse_2_volume, 1.0/60.0, pulse_2_repeated)


func set_pulse_duty_cycle(value: String, channel: int) -> void:
	var bin_value: String = String.num_int64(value.hex_to_int(), 2).substr(0, 2).pad_zeros(2)
	var duty_cycle: String
	match bin_value:
		"00" : duty_cycle = "01000000"
		"01" : duty_cycle = "01100000"
		"10" : duty_cycle = "01111000"
		"11" : duty_cycle = "10011111"
	
	if channel == 1: pulse_1_duty_cycle = duty_cycle
	else: pulse_2_duty_cycle = duty_cycle


func set_pulse_volume(value: String, channel: int) -> void:
	var bin_value: String = String.num_int64(value.hex_to_int(), 2).pad_zeros(8).substr(4, 4)
	var volume: int = bin_value.bin_to_int()
	var remapped_volume: float = remap(volume, 0, 15, 1, 0)
	if channel == 1: pulse_1_volume = remapped_volume
	else: pulse_2_volume = remapped_volume


func set_noise_volume(value: String) -> void:
	var bin_value: String = String.num_int64(value.hex_to_int(), 2).pad_zeros(8).substr(4, 4)
	var volume: int = bin_value.bin_to_int()
	var remapped_volume: float = remap(volume, 0, 15, 1, 0)
	noise_volume = remapped_volume


func set_triangle_data() -> void:
	var raw_period: int = get_raw_period(triangle_low_raw_period, triangle_high_raw_period)
	var hz: float = get_hz_from_raw_period(raw_period, ChannelType.TRIANGLE)
	if hz == triangle_hz: triangle_repeated += 1 # we will pass this number in to create a smooth wave form when the pitch is the same as the previous frame
	else: triangle_repeated = 0
	triangle_hz = hz
	var triangle: AudioStream = stream.get_sync_stream(2)
	var mute: bool = false
	if triangle_linear_counter == 0: mute = true # when the linear counter finishes counting down, the channel is muted
	triangle.data += TriangleWave.generate_triangle_wave_data(hz, SAMPLE_RATE, mute, 1.0/60.0, triangle_repeated)


func set_triangle_linear_counter_load(value: String) -> void:
	triangle_linear_counter_load = value.hex_to_int()


func set_periodic_noise_mode(value: String) -> void:
	var bin_value: String = String.num_int64(value.hex_to_int(), 2).pad_zeros(8)[0]
	if bin_value == "1": NoiseChannel.periodic_noise_mode = true
	else: NoiseChannel.periodic_noise_mode = false


func set_noise_period(value: String) -> void:
	var bin_value: String = String.num_int64(value.hex_to_int(), 2).pad_zeros(8).substr(4, 4)
	var val: int = bin_value.bin_to_int()
	var periods: PackedInt32Array = [4, 8, 16, 32, 64, 96, 128, 160, 202, 254, 380, 508, 762, 1016, 2034, 4068]
	noise_period = periods[val]


func set_noise_data() -> PackedByteArray:
	var volume: float = noise_volume
	if noise_length_counter <= 0: volume = 1.0
	return NoiseChannel.generate_noise_data(SAMPLE_RATE, 1.0/60.0, noise_period, volume)
	

func set_noise_length_counter(value: String) -> void:
	#var noise_length_counter_index = String.num_int64(value.hex_to_int(), 2).pad_zeros(8).substr(0, 5).bin_to_int()
	#var noise_length_counter_table: Array = [10, 254, 20, 2, 40, 4, 80, 6, 160, 8, 60, 10, 14, 12, 26, 14, 12, 16, 24, 18, 48, 20, 96, 22, 192, 24, 72, 26, 16, 28, 32, 30]
	#noise_length_counter = noise_length_counter_table[noise_length_counter_index]
	noise_length_counter = String.num_int64(value.hex_to_int(), 2).pad_zeros(8).substr(0, 5).bin_to_int()


func set_pulse_1_period() -> void:
	var prev_period: int = pulse_1_period
	pulse_1_period = get_raw_period(pulse_1_low_raw_period, pulse_1_high_raw_period)
	
	if pulse_1_period != prev_period: pulse_1_phase = 0
	
	pulse_1_sequencer_timer = pulse_1_period + 1


func clock() -> void:
	apu_clock_time -= 4
	triangle_linear_counter -= 4
	triangle_linear_counter = clampi(triangle_linear_counter, 0, triangle_linear_counter_load)
	
	noise_length_counter -= 2
	noise_length_counter = clampi(noise_length_counter, 0, 254)
	
	if apu_clock_time <= 0: apu_clock_time = 240
	
	var cycles_per_frame: int = round(CPU_FREQ / 60.0) # actual hardware is not exactly 60 fps, but we can round here
	var adjusted_rate: int = round(CPU_FREQ / SAMPLE_RATE) # we will grab a sample not every cycle, but each cycle that falls on this number (to match our sample rate)

	var pulse_stream_data: PackedByteArray
	var noise_stream_data: PackedByteArray
	for i in cycles_per_frame:
		if i:
			if i % 2 != 0:
				pulse_1_sequencer_timer -= 1
				if pulse_1_sequencer_timer < 0:
					pulse_1_sequencer_timer = pulse_1_period
					pulse_1_phase += 1
					if pulse_1_phase > 7: pulse_1_phase = 0
			
			if noise_period and i % noise_period == 0: NoiseChannel.shift_register_clock() # this happens every CPU cycle
			if i % adjusted_rate == 0:
				noise_stream_data.append_array(set_noise_data()) # grab sample every nth cycle (to match our sample rate)
				var temp_array: PackedByteArray
				temp_array.resize(2)
				if pulse_1_period > 0:
					var val: int = int(pulse_1_duty_cycle[pulse_1_phase])
					val *= 32768 - 1
					temp_array.encode_s16(0, val)
				else: temp_array.encode_s16(0, 0)
				pulse_stream_data.append_array(temp_array)
	
	noise.data += noise_stream_data
	alt_pulse_1_stream.data += pulse_stream_data

	# misc. notes
	# cpu_freq = 1789773.0, fps = 60
	# cycles_per_frame = cpu_freq / fps = 29829.55 (round to 29830)
	# cpu_freq / sample rate (48000) = 37.29 (round to 37)
	# each clock, do for loop until cycles_per_frame is reached
	# also run NoiseChannel.shift_register_clock() every noise_period cycle (meaning if noise_period is 4, run it every 4th cycle)
	# within loop, if clock % 37 == 0, grab a sample
