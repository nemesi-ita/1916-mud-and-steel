extends RefCounted
# Il tempo che cambia: ogni fronte ha i suoi cieli possibili, secondo stagione e ora. Si passa dall'uno all'altro in mezzo minuto.
# Non tocca posizione del sole ne' panorama: sposta luce, foschia, pioggia, neve, vento e quanto e' bagnato il suolo.
# In rete lo stato (st, prox, tr) va deciso dal server
# sole, cielo, foschia, saturazione, pioggia, neve, vento, temporale
const T:={
	"sereno":{"n":"","s":1.0,"b":1.0,"f":1.0,"c":1.0,"p":0.0,"v":0.0,"w":1.0,"n2":0,"l":0.0},
	"velato":{"n":"Il cielo si vela","s":.55,"b":0.98,"f":1.25,"c":.93,"p":0.0,"v":0.0,"w":1.1,"n2":0.3,"l":0.0},
	"coperto":{"n":"Le nuvole coprono il sole","s":.22,"b":1.08,"f":1.35,"c":.84,"p":0.0,"v":0.0,"w":1.5,"n2":0.8,"l":0.0},
	"foschia":{"n":"Sale la foschia","s":.62,"b":.95,"f":2.3,"c":.88,"p":0.0,"v":0.0,"w":.5,"n2":0.22,"l":0.0},
	"pioviggine":{"n":"Comincia a piovigginare","s":.30,"b":1.02,"f":1.5,"c":.84,"p":.42,"v":0.0,"w":1.2,"n2":0.95,"l":0.0},
	"pioggia":{"n":"Piove forte","s":.12,"b":0.96,"f":1.75,"c":.76,"p":1.0,"v":0.0,"w":1.9,"n2":1.0,"l":0.0},
	"temporale":{"n":"Scoppia il temporale","s":.06,"b":0.8,"f":1.7,"c":.74,"p":1.0,"v":0.0,"w":2.5,"n2":1.0,"l":1.0},
	"neve":{"n":"Riprende a nevicare","s":.85,"b":.95,"f":1.0,"c":1.0,"p":0.0,"v":.55,"w":1.0,"n2":0,"l":0.0},
	"bufera":{"n":"La neve cade fitta","s":.40,"b":.82,"f":1.55,"c":.90,"p":0.0,"v":1.0,"w":2.1,"n2":0,"l":0.0},
	"tregua":{"n":"Smette di nevicare","s":1.15,"b":1.06,"f":.70,"c":1.05,"p":0.0,"v":0.0,"w":.8,"n2":0,"l":0.0},
	"schiarita":{"n":"La nebbia si apre","s":1.35,"b":1.14,"f":.58,"c":1.08,"p":0.0,"v":0.0,"w":1.2,"n2":0,"l":0.0},
	"nebbia":{"n":"La nebbia si richiude","s":.80,"b":.96,"f":1.22,"c":.96,"p":.12,"v":0.0,"w":.5,"n2":0,"l":0.0}}
# probabilita' di partenza e passaggi plausibili. 1° luglio 1916: mattina serena dopo le nebbie dell'alba; Caures: neve a tratti;
# 24 ottobre 1916: nebbia fitta che si alza verso mezzogiorno
const F:={
	"somme_uk":{"ini":{"sereno":6,"foschia":2,"velato":2},"sereno":["velato","velato","coperto","foschia"],"velato":["sereno","sereno","coperto"],"foschia":["sereno","sereno","velato"],"coperto":["velato","sereno","pioviggine"],"pioviggine":["coperto","velato","pioggia"],"pioggia":["pioviggine","coperto"]},
	"somme_de":{"ini":{"sereno":5,"velato":3,"coperto":2},"sereno":["velato","coperto","foschia"],"velato":["sereno","coperto"],"foschia":["sereno","velato"],"coperto":["velato","pioviggine","temporale"],"pioviggine":["coperto","pioggia"],"pioggia":["pioviggine","temporale"],"temporale":["pioggia","coperto"]},
	"verdun_de":{"ini":{"neve":6,"tregua":3,"bufera":1},"neve":["tregua","bufera","tregua"],"bufera":["neve"],"tregua":["neve","neve","bufera"]},
	"verdun_fr":{"ini":{"nebbia":6,"pioviggine":3,"schiarita":1},"nebbia":["schiarita","pioviggine"],"schiarita":["nebbia","pioviggine"],"pioviggine":["nebbia","pioggia","nebbia"],"pioggia":["pioviggine","nebbia"]}}
# con la pioggia esclusa dalle opzioni il cielo cambia lo stesso, ma non cade acqua
const BAGNATI:=["pioviggine","pioggia","temporale"]
var g:Game
var on:=true
var st:=""
var prox:=0.0 # secondi al prossimo cambio
var tr:=1.0 # avanzamento del passaggio
var dur:=30.0
var a:={}
var b:={}
var v:={}
var bag:=0.0 # quanto il suolo si e' inzuppato
var nev:=0.0
var R:=RandomNumberGenerator.new()
var base:={}
var ltT:=9.0
var lam:=0.0
var tu:=[]
var last:=-1.0
var cop:=0.0
func _init(game:Game,attivo:bool)->void:
	g=game
	on=attivo
	var E:Environment=g.env.env
	base={"fd":E.fog_density,"fe":E.fog_light_energy,"vd":E.volumetric_fog_density,"sat":E.adjustment_saturation,"sun":g.env.sun.light_energy,"vs":g.env.sun.light_volumetric_fog_energy,"wet":float(g.sc.ground.wet),"snow":float(g.sc.ground.snow)}
	R.randomize()
	var id:String=g.sc.id
	if on and F.has(id):
		var I:Dictionary=F[id].ini.duplicate()
		if g.ui.pioggia==2:
			for k in BAGNATI: I.erase(k)
		elif g.ui.pioggia==1: I={"pioggia":3,"pioviggine":2}
		var s:=0
		for k in I: s+=I[k]
		var u:=R.randi()%s
		for k in I:
			u-=I[k]
			if u<0: st=k;break
	else:
		st={"snow":"neve","drizzle":"pioviggine"}.get(g.sc.get("weather",""),"sereno")
		if g.ui.pioggia==1: st="pioggia"
		elif g.ui.pioggia==2 and st in BAGNATI: st="nebbia"
	a=T[st]
	b=T[st]
	v=a.duplicate()
	if not on and g.ui.pioggia!=1:
		# tempo fisso: esattamente la luce di sempre, con la precipitazione prevista per quel giorno
		for k in ["s","b","f","c","w"]: v[k]=1.0
		v.n2=0.0
		v.v=1.0 if st=="neve" else 0.0
	prox=R.randf_range(55,130)
	_apply(0.0)
func vai(n:String,sec:=30.0)->void:
	if not T.has(n): return
	a=v.duplicate()
	b=T[n]
	st=n
	tr=0.0
	dur=sec
	prox=R.randf_range(70,170)
	if b.n!="" and g.t>g.zero-26: g.ui.sub(b.n)
func vis()->float: return clampf(1.0+(float(v.f)-1.0)*.40+v.v*.12+v.p*.12,.85,1.7) # quanto si mira peggio
func update(dt:float)->void:
	if on:
		prox-=dt
		if prox<0 and tr>=1.0:
			var L:Array=F[g.sc.id].get(st,[])
			if g.ui.pioggia==1: L=["pioviggine","pioggia","pioggia","temporale"].filter(func(n):return n!=st)
			elif g.ui.pioggia==2:
				L=L.filter(func(n):return not n in BAGNATI)
				if L.is_empty(): prox=R.randf_range(40,90)
			if not L.is_empty(): vai(L[R.randi()%L.size()],R.randf_range(24,42))
	if on or tr<1.0:
		if tr<1.0:
			tr=minf(1.0,tr+dt/dur)
			var k:=smoothstep(0.0,1.0,tr)
			for q in ["s","b","f","c","p","v","w","l","n2"]: v[q]=lerpf(a[q],b[q],k)
	# scelta cambiata a partita in corso: comincia o smette in pochi secondi, anche con il tempo fisso
	if g.ui.pioggia==1 and not st in BAGNATI: vai("pioggia",8.0)
	if not on and g.ui.pioggia!=1 and st=="pioggia":
		var o:String={"snow":"neve","drizzle":"pioviggine"}.get(g.sc.get("weather",""),"sereno")
		vai("nebbia" if o in BAGNATI and g.ui.pioggia==2 else o,8.0)
		# si torna alla luce fissa di quel giorno
		b=b.duplicate()
		for k in ["s","b","f","c","w"]: b[k]=1.0
		b.n2=0.0
		b.v=1.0 if st=="neve" else 0.0
	if g.ui.pioggia==2:
		# spenta a partita in corso: smette in pochi secondi
		if st in BAGNATI: vai("nebbia" if g.sc.id=="verdun_fr" else "coperto",8.0)
		v.p=minf(v.p,maxf(0.0,1.0-tr)*float(a.get("p",0.0)))
		v.l=0.0
	if on or bag>0.0 or v.p>.5: bag=move_toward(bag,1.0 if v.p>.3 else 0.0,dt*(v.p/70.0 if v.p>.3 else 1.0/260.0))
	nev=move_toward(nev,1.0 if v.v>.8 else 0.0,dt/(140.0 if v.v>.8 else 500.0)) if base.snow>0 else 0.0
	_fulmini(dt)
	_apply(dt)
func _apply(_dt:float)->void:
	var E:Environment=g.env.env
	# raffiche di nuvole: anche col sereno la luce non e' mai del tutto ferma
	var nu:=1.0
	if on and v.s>.35: nu=1.0-.16*smoothstep(.35,.75,.5+.5*sin(g.t*.061+1.3)*sin(g.t*.037))
	E.background_energy_multiplier=v.b*(1.0+2.2*lam)
	# le lenti del periscopio hanno il filtro giallo contro la foschia
	var fl:=.20 if g.w.lenk>0 else 1.0
	E.fog_density=base.fd*v.f*fl
	E.fog_light_energy=base.fe*lerpf(1.0,v.b,.85)*(1.0+1.4*lam)
	E.volumetric_fog_density=base.vd*lerpf(1.0,v.f,.7)*(fl if fl<1.0 else 1.0)
	E.adjustment_saturation=base.sat*v.c
	g.env.sun.light_energy=base.sun*v.s*nu
	g.env.sun.light_volumetric_fog_energy=base.vs*lerpf(.4,1.0,clampf(v.s,0,1))
	g.oz.piova=v.p
	# il panorama si ridisegna a piccoli passi: ogni volta il motore ricalcola i riflessi del cielo
	var cp:=snappedf(v.n2,.02)
	if cp!=cop:
		cop=cp
		g.env.cielo.set_shader_parameter("cop",cp)
	g.oz.neve=v.v
	# i parametri del suolo cambiano piano: si aggiornano solo quando serve
	var q:float=bag*1000.0+nev*77.0+v.p*9.0+v.w*3.0
	if absf(q-last)<4.0: return
	last=q
	var wt:=minf(1.0,base.wet+bag*.48*(1.0-base.wet*.6))
	g.w.tmat.set_shader_parameter("wet",wt)
	Env.riflessi(g.env.env,g.qi>1,wt)
	g.w.tmat.set_shader_parameter("rain",clampf(v.p*1.3,0,1))
	if base.snow>0: g.w.tmat.set_shader_parameter("snow",minf(.70,base.snow+nev*.20))
	for m in g.w.gmat:
		if m.get_meta("erba"): m.set_shader_parameter("vento",v.w)
		else: m.set_shader_parameter("wet",wt)
	for m in g.w.acque: m.set_shader_parameter("rain",clampf(v.p*1.4,0,1))
	for k in g.w.mats_kind:
		var mt=g.w.mats_kind[k]
		if mt is ShaderMaterial: mt.set_shader_parameter("wet",clampf(wt,0,.8))
# lampo, poi il tuono: tre secondi per ogni chilometro
func _fulmini(dt:float)->void:
	lam=maxf(0,lam-dt*4.5)
	for e in tu.duplicate():
		e[0]-=dt
		if e[0]<=0:
			tu.erase(e)
			g.snd.play("tuono",g.cam.global_position+e[1],e[2],R.randf_range(.88,1.08),240)
	if v.l<.4: return
	ltT-=dt
	if ltT<0:
		ltT=R.randf_range(6,19)
		var d:=R.randf_range(.5,3.2)
		lam=clampf(1.35-d*.32,.25,1.0)
		var an:=R.randf()*TAU
		tu.append([d*2.9,Vector3(sin(an),.4,cos(an))*180.0,clampf(1.5-d*.3,.5,1.4)])
