extends APUChannel
class_name APUDMC

# $4010
var sample_end_interrupt: bool = false
var sample_loop_flag: bool = false
var playback_rate: int = 0
# 4011
var output: int = 0
# 4012
var sample_address: int = 0
# 4013
var sample_length: int = 0

var irq_interrupt_flag: bool = false
var output_shift_register: int = 0
var bits_remaining: int = 8
var silence_flag: bool = false
var timer: int = 0

var mem_read_address_counter: int = 0
var mem_read_bytes_remaining: int = 0
var mem_read_sample_buffer: int = 0

var sample_data: Dictionary[int, int] # actual data stored in memory that this channel reads from


func clock() -> void:
	timer -= 1
	if timer == 0:
		timer = playback_rate
		update_output()


func get_sample() -> int:
	return output


func update_output() -> void:
	var least_sig_bit: int = (output_shift_register & (1 << 0)) >> 0
	if not silence_flag:
		if least_sig_bit == 0:
			if output > 1: output -= 2
		elif least_sig_bit == 1:
			if output < 126: output += 2
	output_shift_register = output_shift_register >> 1
	
	bits_remaining -= 1
	if bits_remaining == 0:
		bits_remaining = 8
		output_shift_register = mem_read_sample_buffer
		read_sample_byte() # refill sample buffer


func determine_playback() -> void:
	if !enabled: mem_read_bytes_remaining = 0
	elif enabled and mem_read_bytes_remaining == 0: start_playback()


func start_playback() -> void:
	mem_read_address_counter = sample_address
	mem_read_bytes_remaining = sample_length

	if not silence_flag: read_sample_byte()


func read_sample_byte() -> void:
	# technically supposed to halt cpu for 1-4 cycles
	# then fill sample buffer with byte read
	if mem_read_bytes_remaining == 0:
		if sample_loop_flag: start_playback()
		else:
			if sample_end_interrupt: irq_interrupt_flag = true
			silence_flag = true
	
	if mem_read_bytes_remaining > 0:
		mem_read_sample_buffer = sample_data[mem_read_address_counter]
		mem_read_address_counter += 1
		if mem_read_address_counter > 0xffff: mem_read_address_counter = 0x8000
		mem_read_bytes_remaining -= 1
		silence_flag = false


func set_playback_rate(value: String) -> void:
	var val = BinOps.get_value_of_bits(value, 0, 3)
	# dmc is clocked every apu cycle
	# rate units are cpu cycles, so divide by 2 for apu cycles
	var rates: PackedInt32Array = [428/2, 380/2, 340/2, 320/2, 286/2, 254/2, 226/2, 214/2, 190/2, 160/2, 142/2, 128/2, 106/2, 84/2, 72/2, 54/2]
	playback_rate = rates[val]
	timer = playback_rate + 1


func set_sample_address(value: String) -> void:
	var write_value: int = BinOps.get_value_of_bits(value, 0, 7)
	sample_address = 0xc000 + (write_value * 64)


func set_sample_length(value: String) -> void:
	var write_value: int = BinOps.get_value_of_bits(value, 0, 7)
	sample_length = (write_value * 16) + 1
