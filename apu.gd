extends AudioStreamPlayer
class_name APU

const SAMPLE_RATE: int = 48000
const CPU_FREQ: float = 1789773.0

var cycles_per_frame: int = round(CPU_FREQ / 60.0) # actual hardware is not exactly 60 fps, but we can round here
var sample_step_amount: int = round(CPU_FREQ / SAMPLE_RATE) # we will grab a sample not every cycle, but each cycle that falls on this number (to match our sample rate)

var pulse_1: APUPulse = APUPulse.new()
var pulse_2: APUPulse = APUPulse.new()
var triangle: APUTriangle = APUTriangle.new()
var noise: APUNoise = APUNoise.new()

var output: PackedByteArray


func clock() -> void:
	pass


func run_one_frame() -> void:
	for i in cycles_per_frame:
		if i: # avoid modulo by 0 errors
			if is_apu_cycle(i): # apu cycle = every other cpu cycle
				pulse_1.clock()
				pulse_2.clock()
			
			if is_step_amount_cycle(i):
				mix(pulse_1.get_sample(), pulse_2.get_sample())


func is_apu_cycle(cpu_cycle: int) -> bool:
	if cpu_cycle % 2 != 0: return true
	return false


func is_step_amount_cycle(cpu_cycle: int) -> bool:
	if cpu_cycle % sample_step_amount == 0: return true
	return false


func handle_apu_write(register_and_value: PackedStringArray):
	var register: String = register_and_value[0].to_upper()
	var value: String = register_and_value[1]
	
	match register:
		"4000" :
			pulse_1.set_duty_cycle(value)
			pulse_1.set_volume(value)
		"4002" :
			pulse_1.timer_low = value
			pulse_1.set_period()
		"4003" :
			pulse_1.timer_high = value
			pulse_1.phase = 0
			pulse_1.set_period()
		"4004" :
			pulse_2.set_duty_cycle(value)
			pulse_2.set_volume(value)
		"4006" :
			pulse_2.timer_low = value
			pulse_2.set_period()
		"4007" :
			pulse_2.timer_high = value
			pulse_2.phase = 0
			pulse_2.set_period()


func mix(pulse_1_sample: int, pulse_2_sample: int) -> void:
	var data: PackedByteArray
	data.resize(2)
	
	var pulse_out: float = 95.88 / (8128.0 / (pulse_1_sample + pulse_2_sample)) + 100
	
	pulse_out *= 32768 - 1
	data.encode_s16(0, pulse_out)
	
	output.append_array(data)
