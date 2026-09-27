# adapted from: https://michaelkrzyzaniak.com/AudioSynthesis/2_Audio_Synthesis/1_Basic_Waveforms/4_Triangle_Wave/
extends AudioStreamPlayer
class_name TriangleWave

static var stream_data: PackedByteArray

static func generate_triangle_wave_data(frequency: float, sample_rate: int, volume_decrease: float, duration: float, continued_pitch_multiplier: int) -> PackedByteArray:
	var numsamples: int = int(round(duration * sample_rate))
	stream_data.resize(numsamples * 2) # two bytes for each sample
	stream_data.fill(0)
	
	var half_wavelength: int = sample_rate / (2 * frequency)
	var next_sample: float = -1
	var increment_amount: float = -2.0 / (half_wavelength+1)
	
	var offset: int = 0
	
	for i in numsamples:
		var remapped_sample: int = next_sample * (32768 - 1) # remap each sample to the range [-32768, 32676]
		stream_data.encode_s16(offset, remapped_sample)
		if (i % half_wavelength == 0): increment_amount *= -1
		next_sample += increment_amount
		offset += 2
	
	return stream_data
