extends SceneTree
# 离线生成三个短音效。只有落地闷响、吐气爆破和液滴的噪声与瞬态。
const RATE := 24000

func _initialize():
	for id in ["tumble","spit","splat"]:
		make_sample(id)
	quit()

func make_sample(id:String):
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
		var sample:=0.0
		match id:
			"tumble":
				sample=sin(TAU*(62*t+1.27*(1-exp(-t*53))))*0.57*exp(-t*18)
				sample+=low*2.7*exp(-t*10)+filtered*0.42*exp(-t*46)
				if t>0.115:sample+=low*1.45*exp(-(t-0.115)*21)
			"spit":
				var breath:=sin(PI*clampf(t/0.17,0,1))
				sample=breath*(filtered-low)*0.34
				# 前 180 毫秒蓄气，唇音与画面的发射时刻对齐。
				var u:=t-0.18
				if u>=0:
					sample+=(filtered-low)*1.23*exp(-u*26)
					sample+=sin(TAU*(150*u+2.3*(1-exp(-u*36))))*0.43*exp(-u*28)
					sample+=(noise-filtered)*0.43*exp(-u*12)
			"splat":
				sample=filtered*0.78*exp(-t*32)
				for j in 4:
					var u:float=t-[0.0,0.018,0.06,0.108][j]
					if u>0:
						sample+=0.40*sin(TAU*(314+142*j+2950*u)*u)*exp(-u*84)
		var v:=int(31000*tanh(sample)*minf(1,t*1250)*minf(1,(0.51-t)*80))
		pcm.append(v&255)
		pcm.append((v>>8)&255)
	var wave:=AudioStreamWAV.new()
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=RATE
	wave.data=pcm
	var result:=wave.save_to_wav("res://assets/audio/"+id+".wav")
	assert(result==OK)
