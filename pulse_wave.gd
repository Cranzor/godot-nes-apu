# adapted from: https://www.nayuki.io/res/band-limited-square-waves/generate-square-wave.py
# original comments marked with #-
extends AudioStreamPlayer

const sample_rate: int = 48000
const mode: int = BAND_LIMITED
var stream_data: PackedByteArray
enum {BAND_LIMITED, NAIVE}


func _ready() -> void:
	generate_square_wave(659.25, 0.5, 0.25)
	generate_square_wave(622.25, 0.5, 0.25)
	generate_square_wave(659.25, 0.5, 0.25)
	generate_square_wave(622.25, 0.5, 0.25)
	generate_square_wave(659.25, 0.5, 0.25)
	generate_square_wave(493.88, 0.5, 0.25)
	generate_square_wave(587.33, 0.5, 0.25)
	generate_square_wave(523.25, 0.5, 0.25)
	generate_square_wave(440, 0.5, 1.0)

	play()

func generate_square_wave(frequency: float, duty_cycle: float, duration: float) -> void:
	stream.mix_rate = sample_rate
	
	#- Check value ranges
	if frequency <= 0: push_error("Frequency must be positive")
	if not (duty_cycle >= 0 and duty_cycle <= 1): push_error("Duty cycle must be between 0 and 1")
	if sample_rate <= 0: push_error("Sample rate must be positive")
	if duration < 0: push_error("Duration must be non-negative")
	if mode != BAND_LIMITED and mode != NAIVE: push_error("Invalid mode specification")
	
	#- Start writing file data
	var numsamples: int = int(round(duration * sample_rate))
	stream_data.resize(numsamples * 2) # two bytes for each sample
	stream_data.fill(0)
		
	var scaler: float
	var val: float
	
	if mode == BAND_LIMITED:
		#- Calculate harmonic amplitudes
		var coefficients: PackedFloat32Array = [duty_cycle - 0.5]  #- Start with DC coefficient
		var numharmonics: int = int(sample_rate / (frequency * 2))
		for i in range(1, numharmonics + 1):
			coefficients.append(sin(i * duty_cycle * PI) * 2 / (i * PI))
		
		#- Generate audio samples
		scaler = frequency * PI * 2 / sample_rate
		var offset: int = 0
		for i in range(numsamples):
			var temp: float = scaler * i
			var sum: float
			for j in coefficients.size():
				sum += coefficients[j] * cos(j * temp)
			val = sum
			stream_data.encode_half(offset, val)
			offset += 2

	
	elif mode == NAIVE:
		scaler = frequency / sample_rate
		var shift: float = duty_cycle / 2
		var offset: int = 0
		for i in range(numsamples):
			if fmod(i * scaler + shift, 1) < duty_cycle: val = 0.5
			else: val = -0.5
			stream_data.encode_half(offset, val)
			offset += 2
		
	else:
		push_error("Error")
	
	stream.data += stream_data
