extends SceneTree
# 离线生成柚子摔倒时的落地闷响。
const RATE := 24000

func _initialize():
	make_sample()
	quit()

func make_sample():
	var rng:=RandomNumberGenerator.new()
	rng.seed=18839
	var pcm:=PackedByteArray()
	var filtered:=0.0
	var low:=0.0
	for i in int(RATE*0.51):
		var t:=float(i)/RATE
		var noise:=rng.randf_range(-1,1)
		filtered=lerpf(filtered,noise,0.53)
		low=lerpf(low,filtered,0.096)
		var sample:=sin(TAU*(62*t+1.27*(1-exp(-t*53))))*0.57*exp(-t*18)
		sample+=low*2.7*exp(-t*10)+filtered*0.42*exp(-t*46)
		if t>0.115:sample+=low*1.45*exp(-(t-0.115)*21)
		var v:=int(31000*tanh(sample)*minf(1,t*1250)*minf(1,(0.51-t)*80))
		pcm.append(v&255)
		pcm.append((v>>8)&255)
	var wave:=AudioStreamWAV.new()
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=RATE
	wave.data=pcm
	var result:=wave.save_to_wav("res://assets/audio/tumble.wav")
	assert(result==OK)
