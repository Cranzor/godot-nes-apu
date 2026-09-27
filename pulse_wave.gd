# adapted from: https://www.nayuki.io/res/band-limited-square-waves/generate-square-wave.py
# original comments marked with #-
extends AudioStreamPlayer
class_name PulseWave

const mode: int = BAND_LIMITED
static var stream_data: PackedByteArray
enum {BAND_LIMITED, NAIVE}


static func generate_pulse_wave_data(frequency: float, duty_cycle: float, sample_rate: int, volume_decrease: float, duration: float, continued_pitch_multiplier: int) -> PackedByteArray:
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
		
		# continued_pitch_multiplier lets the data pick up where it left off if the pitch is the same as the previous frame, creating a smooth wave form
		for i in range(numsamples * continued_pitch_multiplier, (numsamples) * (continued_pitch_multiplier + 1)):
			var temp: float = scaler * i
			var sum: float
			for j in coefficients.size():
				sum += coefficients[j] * cos(j * temp)
			val = sum
			val -= val * volume_decrease # multiply value by volume decrease amount. 0.0 = full volume, 1.0 = quiet
			val *= 32768 - 1 # remap each sample to the range [-32768, 32676]
			stream_data.encode_s16(offset, val)
			offset += 2

	
	elif mode == NAIVE:
		scaler = frequency / sample_rate
		var shift: float = duty_cycle / 2
		var offset: int = 0
		
		# continued_pitch_multiplier lets the data pick up where it left off if the pitch is the same as the previous frame, creating a smooth wave form
		for i in range(numsamples * continued_pitch_multiplier, (numsamples) * (continued_pitch_multiplier + 1)):
			if fmod(i * scaler + shift, 1) < duty_cycle: val = 0.5
			else: val = -0.5
			val -= val * volume_decrease # multiply value by volume decrease amount. 0.0 = full volume, 1.0 = quiet
			val *= 32768 - 1 # remap each sample to the range [-32768, 32676]
			stream_data.encode_s16(offset, val)
			offset += 2
		
	else:
		push_error("Error")
	
	return stream_data
