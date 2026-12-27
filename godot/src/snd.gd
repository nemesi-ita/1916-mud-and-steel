class_name Snd extends Node3D
# Audio posizionale: varianti casuali, ritardo del suono con la distanza, versione lontana degli spari, orecchie che fischiano
var pool:Array[AudioStreamPlayer3D]=[]
var pp:Array[AudioStreamPlayer]=[]
var lib:={}
var pend:Array=[]
var loops:={}
var i3:=0
var i2:=0
var lpf:AudioEffectLowPassFilter
var cam:Camera3D
var vol:=.85
var mem:={}
var played:={} # quante volte e' partito ogni suono: serve alle prove
# voce di ogni arma: ciascuna ha registrazioni da vicino (_n), a media distanza (_m), lontane (_f) e in prima persona (_p)
const GUN:={"smle":"smle","g98":"gew","lebel":"leb","mp18":"mp","m1897":"pump","lewis":"lew","chauchat":"cha","webley":"pis","ruby":"pis","luger":"pis","vickers":"vic","mg08":"max","hotchkiss":"hot"}
# pesca una variante che non si e' sentita da poco
func _var(n:String)->AudioStream:
	var L:Array=lib[n]
	if L.size()<3:
		return L.pick_random()
	var m:Array=mem.get(n,[])
	var i:=randi()%L.size()
	for q in 12:
		if not i in m:
			break
		i=randi()%L.size()
	m.append(i)
	if m.size()>L.size()*2/3:
		m.pop_front()
	mem[n]=m
	return L[i]
func _ready()->void:
	if AudioServer.get_bus_index("Mondo")<0:
		AudioServer.add_bus()
		var b:=AudioServer.bus_count-1
		AudioServer.set_bus_name(b,"Mondo")
		lpf=AudioEffectLowPassFilter.new()
		lpf.cutoff_hz=20000
		AudioServer.add_bus_effect(b,lpf)
		var r:=AudioEffectReverb.new()
		r.room_size=.55
		r.damping=.7
		r.wet=.09
		r.dry=1.0
		r.predelay_msec=40
		AudioServer.add_bus_effect(b,r)
		var c:=AudioEffectCompressor.new()
		c.threshold=-11
		c.ratio=3.2
		c.attack_us=300
		c.release_ms=160
		c.gain=2
		AudioServer.add_bus_effect(b,c)
		# niente distorsione quando sparano tutti insieme
		var l:=AudioEffectHardLimiter.new()
		l.ceiling_db=-.8
		AudioServer.add_bus_effect(0,l)
	else:
		lpf=AudioServer.get_bus_effect(AudioServer.get_bus_index("Mondo"),0)
	for f in ResourceLoader.list_directory("res://sfx"):
		if f.ends_with(".ogg"):
			var n:=f.get_basename()
			var k:=n.rstrip("0123456789")
			if not lib.has(k):
				lib[k]=[]
		else:
			continue
		lib[f.get_basename().rstrip("0123456789")].append(load("res://sfx/"+f))
	# il movimento della pompa ha un nome suo, altrimenti si confonde con lo sparo del Winchester
	lib["rack"]=lib["pump"]
	for i in 84:
		var p:=AudioStreamPlayer3D.new()
		p.bus="Mondo"
		p.max_db=5
		p.attenuation_filter_cutoff_hz=9000
		p.attenuation_filter_db=-18
		add_child(p)
		pool.append(p)
	for i in 14:
		var p:=AudioStreamPlayer.new()
		p.bus="Mondo"
		add_child(p)
		pp.append(p)
	for e in [["amb",-9.0],["front",-8.0],["ring",-80.0],["flame",-80.0],["fire",-80.0],["rain",-80.0],["flies",-80.0],["maskb",-80.0]]:
		var p:=AudioStreamPlayer.new()
		p.stream=lib[e[0]][0]
		p.volume_db=e[1]
		p.bus="Master" if e[0]=="ring" else "Mondo"
		add_child(p)
		loops[e[0]]=p
func start(rain:bool)->void:
	for k in loops:
		loops[k].play()
	loops.rain.volume_db=-13.0 if rain else -80.0
	rm=1.0
	room(0.0)
func stop()->void:
	for k in loops:
		loops[k].stop()
func lv(n:String,x:float)->void:
	loops[n].volume_db=lerpf(loops[n].volume_db,linear_to_db(maxf(x,.0001)),.25)
# l'acqua si deve appena sentire, sotto le armi e i passi
const PIANO:={"acqua":.16,"tonfo":.22}
func play(n:String,p=null,v:=1.0,pitch:=1.0,ref:=8.0)->void:
	# le armi hanno solo registrazioni con suffisso (_n, _m, _f, _p): cercare il nome nudo le rendeva mute
	if not lib.has(n) and not lib.has(n+"_n"):
		return
	played[n]=int(played.get(n,0))+1
	v*=PIANO.get(n,1.0)
	var pt:=pitch*randf_range(.955,1.045)
	if lib.has(n+"_n"):
		pt=pitch*randf_range(.975,1.025)
		if p==null:
			n+="_p" if lib.has(n+"_p") else "_n"
		elif cam:
			# da lontano cambia il suono, non solo il volume: prima si perde lo schiocco, poi resta il tonfo
			var q:float=p.distance_to(cam.global_position)*randf_range(.92,1.08)
			var big:=n.begins_with("bm")
			n+="_n" if q<(70 if big else 55) else ("_m" if q<(210 if big else 165) else "_f")
			if q>150:
				ref*=1.35
	if p==null:
		var a:=pp[i2%pp.size()]
		i2+=1
		a.stream=_var(n)
		a.volume_db=linear_to_db(maxf(.001,v))
		a.pitch_scale=pt
		a.play()
		return
	var d:float=p.distance_to(cam.global_position) if cam else 0.0
	if d>ref*30:
		return
	if n=="rifle" and d>75:
		n="riflef"
	elif n=="boom" and d>62:
		n="boomm" if d<185 else "boomf"
		ref*=1.5
	pend.append([d/343.0,n,p,v,pt,ref,-1.0])
# granata in arrivo: il suono e' allineato perche' finisca nell'istante dell'impatto
func incoming(p:Vector3,v:float,pt:float,rem:float,n:="incb")->void:
	pend.append([0.0,n,p,v,pt,{"incc":26.0,"inca":13.0}.get(n,18.0),rem])
func _process(dt:float)->void:
	if pend.is_empty():
		return
	var k:=[]
	for e in pend:
		e[0]-=dt
		if e[0]>0:
			k.append(e)
			continue
		var a:=pool[i3%pool.size()]
		for q in 6:
			if a.playing:
				i3+=1
				a=pool[i3%pool.size()]
		i3+=1
		a.stream=_var(e[1])
		a.global_position=e[2]
		a.volume_db=linear_to_db(maxf(.001,e[3]))
		a.pitch_scale=e[4]
		a.unit_size=e[5]
		a.play(maxf(0,a.stream.get_length()-e[6]*e[4]) if e[6]>0 else 0.0)
	pend=k
# sotto terra: eco corta e fitta del legno, il fronte arriva ovattato. x va da 0 (aperto) a 1 (ricovero)
var rm:=0.0
func room(x:float)->void:
	if absf(x-rm)<.01 and not (x==0.0 and rm!=0.0): return
	rm=x
	var r:AudioEffectReverb=AudioServer.get_bus_effect(AudioServer.get_bus_index("Mondo"),1)
	r.room_size=lerpf(.55,.24,x)
	r.damping=lerpf(.7,.5,x)
	r.wet=lerpf(.09,.20,x)
	r.predelay_msec=lerpf(40,20,x)
	loops.amb.volume_db=lerpf(-9.0,-20.0,x)
	loops.front.volume_db=lerpf(-8.0,-15.0,x)
func deaf(x:float)->void:
	lpf.cutoff_hz=lerpf(20000.0,420.0,clampf(sqrt(x),0,1))
	lv("ring",x*.32)
func master(v:float,t:float)->void:
	var tw:=create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(func(q):AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0005,q))),db_to_linear(AudioServer.get_bus_volume_db(0)),v,t)
