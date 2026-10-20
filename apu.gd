extends AudioStreamPlayer
class_name APU

const SAMPLE_RATE: int = 48000
const CPU_FREQ: float = 1789773.0

var cycles_per_frame: int = round(CPU_FREQ / 60.0) # actual hardware is not exactly 60 fps, but we can round here
var sample_step_amount: int = round(CPU_FREQ / SAMPLE_RATE) # we will grab a sample not every cycle, but each cycle that falls on this number (to match our sample rate)
var sequence_step_1: int = round(cycles_per_frame / 4)
var sequence_step_2: int = round(cycles_per_frame / 4) * 2
var sequence_step_3: int = round(cycles_per_frame / 4) * 3
var sequence_step_4: int = round(cycles_per_frame / 4) * 4

var pulse_1: APUPulse = APUPulse.new()
var pulse_2: APUPulse = APUPulse.new()
var triangle: APUTriangle = APUTriangle.new()
var noise: APUNoise = APUNoise.new()
var dmc: APUDMC = APUDMC.new()

var is_apu_cycle: bool = true
var output_data: PackedByteArray


func _init() -> void:
	pulse_1.is_pulse_1 = true


func run_one_frame() -> void:
	var step_amount_counter: int = 0
	var noise_period_counter: int = 0
	var dmc_rate_counter: int = 0
	
	for i in cycles_per_frame:
		is_apu_cycle = !is_apu_cycle # apu cycle = every other cpu cycle
		var quarter_or_half: int = is_quarter_or_half_frame(i) # returns 1 if quarter, 2 if quarter and half
		
		triangle.clock() # triangle sequencer is clocked every cpu cycle
		
		if is_apu_cycle:
			pulse_1.clock()
			pulse_2.clock()
			noise.clock()
			dmc.clock()
		
		if quarter_or_half > 0: # quarter frame
			pulse_1.quarter_frame()
			pulse_2.quarter_frame()
			triangle.quarter_frame()
			noise.quarter_frame()
		
		if quarter_or_half == 2: # half frame
			pulse_1.half_frame()
			pulse_2.half_frame()
			triangle.half_frame()
			noise.half_frame()
		
		if noise_period_counter == noise.period - 1:
			noise_period_counter = 0
			noise.shift_register_clock()
		else: noise_period_counter += 1
		
		if step_amount_counter == sample_step_amount - 1: # grabs a sample every nth cycle, based on sample_step_amount
			step_amount_counter = 0
			mix(pulse_1.get_sample(), pulse_2.get_sample(), triangle.get_sample(), noise.get_sample(), dmc.get_sample())
		else: step_amount_counter += 1


func is_quarter_or_half_frame(cpu_cycle: int) -> int:
	var is_quarter: int = 0
	var is_half: int = 0
	
	if cpu_cycle == sequence_step_1: is_quarter = 1
	elif cpu_cycle == sequence_step_2:
		is_quarter = 1
		is_half = 1
	elif cpu_cycle == sequence_step_3: is_quarter = 1
	elif cpu_cycle == sequence_step_4:
		is_quarter = 1
		is_half = 1
	
	return is_quarter + is_half


func is_step_amount_cycle(cpu_cycle: int) -> bool:
	if cpu_cycle % sample_step_amount == 0: return true
	return false


func handle_apu_write(register_and_value: PackedStringArray):
	var register: String = register_and_value[0].to_upper()
	var value: String = register_and_value[1]
	
	match register:
		"4000" :
			pulse_1.set_duty_cycle(value)
			pulse_1.set_length_counter_halt(value)
			pulse_1.set_constant_volume(value)
			pulse_1.set_volume(value)
		"4001" : pulse_1.set_sweep(value)
		"4002" :
			pulse_1.timer_low = value
			pulse_1.set_period()
		"4003" :
			pulse_1.set_length_counter(value)
			pulse_1.timer_high = value
			pulse_1.phase = 0
			pulse_1.set_period()
			pulse_1.envelope_start_flag = true
		"4004" :
			pulse_2.set_duty_cycle(value)
			pulse_2.set_length_counter_halt(value)
			pulse_2.set_constant_volume(value)
			pulse_2.set_volume(value)
		"4005" : pulse_2.set_sweep(value)
		"4006" :
			pulse_2.timer_low = value
			pulse_2.set_period()
		"4007" :
			pulse_2.set_length_counter(value)
			pulse_2.timer_high = value
			pulse_2.phase = 0
			pulse_2.set_period()
			pulse_2.envelope_start_flag = true
		"4008" :
			triangle.set_length_counter_halt(value)
			triangle.set_linear_counter_load(value)
		"400A" :
			triangle.timer_low = value
			triangle.set_period()
		"400B" :
			triangle.set_length_counter(value)
			triangle.timer_high = value
			triangle.set_period()
			triangle.linear_counter_reload_flag = true
		"400C" :
			noise.set_length_counter_halt(value)
			noise.set_constant_volume(value)
			noise.set_volume(value)
		"400E" :
			noise.set_mode(value)
			noise.set_noise_period(value)
		"400F" :
			noise.set_length_counter(value)
			noise.envelope_start_flag = true
		"4010" :
			dmc.sample_end_interrupt = BinOps.get_value_of_bits(value, 7, 7)
			dmc.irq_interrupt_flag = dmc.sample_end_interrupt
			dmc.sample_loop_flag = BinOps.get_value_of_bits(value, 6, 6)
			dmc.set_playback_rate(value)
		"4011" : dmc.counter = BinOps.get_value_of_bits(value, 0, 6)
		"4012" : dmc.set_sample_address(value)
		"4013" : dmc.set_sample_length(value)
		"4015" :
			dmc.enabled = BinOps.get_value_of_bits(value, 4, 4)
			noise.enabled = BinOps.get_value_of_bits(value, 3, 3)
			triangle.enabled = BinOps.get_value_of_bits(value, 2, 2)
			pulse_2.enabled = BinOps.get_value_of_bits(value, 1, 1)
			pulse_1.enabled = BinOps.get_value_of_bits(value, 0, 0)
			
			noise.reset_length_counter()
			triangle.reset_length_counter()
			pulse_2.reset_length_counter()
			pulse_1.reset_length_counter()
			
			dmc.irq_interrupt_flag = false
			dmc.determine_playback()


# this is necessary because we need to know what was written so far
# otherwise, there could be issues. only setting values that have caused issues for now
func set_initial_state(state: Dictionary):
	pulse_1.length_counter_halt = state["apu.square1.envelope.lengthCounter.halt"]
	pulse_2.length_counter_halt = state["apu.square2.envelope.lengthCounter.halt"]
	triangle.length_counter_halt = state["apu.triangle.lengthCounter.halt"]
	noise.length_counter_halt = state["apu.noise.envelope.lengthCounter.halt"]

	triangle.linear_counter = state["apu.triangle.linearCounter"]
	triangle.linear_counter_load = state["apu.triangle.linearCounterReload"]
	
	pulse_1.sweep_clock_counter = state["apu.square1.sweepDivider"]
	pulse_1.sweep_enabled = state["apu.square1.sweepEnabled"]
	pulse_1.sweep_negate = state["apu.square1.sweepNegate"]
	pulse_1.sweep_period = state["apu.square1.sweepPeriod"]
	pulse_1.sweep_shift = state["apu.square1.sweepShift"]
	
	pulse_1.constant_volume = state["apu.square1.envelope.constantVolume"]
	pulse_2.constant_volume = state["apu.square2.envelope.constantVolume"]
	noise.constant_volume = state["apu.noise.envelope.constantVolume"]
	
	dmc.sample_address = state["apu.dmc.sampleAddr"]
	dmc.sample_length = state["apu.dmc.sampleLength"]
	dmc.mem_read_address_counter = state["apu.dmc.currentAddr"]
	dmc.timer = state["apu.dmc.timer.period"]
	dmc.silence_flag = state["apu.dmc.silenceFlag"]
	dmc.mem_read_bytes_remaining = state["apu.dmc.bytesRemaining"]
	dmc.output = state["apu.dmc.outputLevel"]
	dmc.bits_remaining = state["apu.dmc.bitsRemaining"]


func mix(pulse_1_sample: int, pulse_2_sample: int, triangle_sample: int, noise_sample: int, dmc_sample: int) -> void:
	var data: PackedByteArray
	data.resize(2)
	
	var pulse_out: float = 95.88 / (8128.0 / (pulse_1_sample + pulse_2_sample)) + 100
	var other_channels: float = (float(triangle_sample) / 8227.0) + (float(noise_sample) / 12241.0) + (float(dmc_sample) / 22638.0)
	var tnd_out: float = 0
	if other_channels != 0: tnd_out = 159.79 / (1 / other_channels + 100)
	var output: float = pulse_out + tnd_out
	
	output *= 32768 - 1
	data.encode_s16(0, output)
	
	output_data.append_array(data)
