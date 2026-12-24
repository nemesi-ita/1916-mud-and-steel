# Strumento: registra le pose distese (godot/res/rests.bin) uccidendo soldati su terreno piano con la fisica vera.
# Va incollato in una scena di prova che abbia m = main.gd avviato e la funzione till().
func bake(v):
	# terreno piano, uomini uccisi in pose e direzioni diverse: si salvano le pose distese buone
	var g=m.g
	var W0=g.w
	g.art.bat=[]
	g.zero=1e9
	var cz=(W0.tc(0,1)+W0.tc(0,-1))*.5
	var Y=W0.h(0,cz)
	for s in g.sol.duplicate():
		g.sol.erase(s)
		s.b.queue_free()
	for r in g.rag: r.b.queue_free()
	g.rag.clear()
	for j in range(int((cz-26+200)*4),int((cz+26+200)*4)):
		for i in range(int((-26+100)*4),int((26+100)*4)): W0.H[j*801+i]=Y
	for k in W0.tiles: W0._tile_shape(k,W0.tiles[k])
	g.pl.set_physics_process(false)
	g.pl.set_process(false)
	SBody.rests=[]
	g.cam.position=Vector3(0,Y+3,cz)
	var out=[]
	var an=["idle","sprint","jog","crouch","aim","port"]
	for rd in int(v[0]):
		var L=[]
		for i in 12:
			var x=(i%4-1.5)*4.0
			var z=cz+(i/4-1)*4.0
			var s=g._mk(i%2,x,z,randf()*6.28)
			s.st="hold"
			s.b.play(an[(i+rd)%an.size()],0)
			s.b.ap.advance(randf())
			var a=randf()*6.28
			var d=Vector3(cos(a),0,sin(a))
			var r=g.kill(s,d*randf_range(.3,2.2)+Vector3(0,.2,0),0,0,1,d*randf_range(10,60))
			L.append(r)
		await till([6])
		if v.size()>1:
			g.pl.vm.visible=false
			g.pl.set_process(false)
			g.cam.position=Vector3(0,Y+5.5,cz+9)
			g.cam.look_at(Vector3(0,Y,cz))
			g.cam.fov=65
			await shot("bk%d"%rd)
		for r in L:
			if not is_instance_valid(r.b): continue
			var was=r.b.sim!=null
			if r.b.sim: r.b.freeze()
			if not r.b.lay_.is_empty(): continue
			var mx=0.0
			for b in SBody.RP: mx=maxf(mx,r.b.bone(b).origin.y-Y)
			var hp=r.b.bone(0).origin.y-Y
			var ch=r.b.bone(2).origin.y-Y
			var mn=9.0
			for b in SBody.RP: mn=minf(mn,r.b.bone(b).origin.y-Y)
			if v.size()>1: print("   sim %s bac %.2f bus %.2f testa %.2f max %.2f min %.2f gin %.2f %.2f"%[was,hp,ch,r.b.bone(4).origin.y-Y,mx,mn,r.b.bone(SBody.SHL).origin.y-Y,r.b.bone(SBody.SHR).origin.y-Y])
			if hp>.05 and hp<.24 and ch>.05 and ch<.26 and mx<.44 and mn>-.06: out.append(r.b.rest_data(Y))
			r.b.queue_free()
		g.rag.clear()
		for q in g.deb: q.queue_free()
		g.deb.clear()
		print("giro ",rd," pose buone ",out.size())
	var f=FileAccess.open("res://res/rests.bin",FileAccess.WRITE)
	f.store_var(out)
	f.close()
