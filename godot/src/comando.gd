extends RefCounted
# Rifugio del comandante, poco dietro l'ultima linea di ogni fazione, con l'osservatorio a periscopio accanto;
# piu' l'arredo minuto di tutti i ricoveri. Le posizioni nascono da un seme fisso: in rete ogni computer costruisce lo stesso campo
static func f_(a:float,b:float,r:RandomNumberGenerator)->float: return r.randf_range(a,b)
# --- scavo: si fa prima di disegnare il terreno
static func dig(w:World)->void:
	for tm in 2:
		var k:int=(3 if w.tr.has(3) else 2) if tm==0 else (-3 if w.tr.has(-3) else -2)
		var s:=1.0 if tm==0 else -1.0
		if not w.tr.has(k): continue
		var m=null
		for r in w.rooms: if signf(r.k)==signf(k) and r.t=="brande": m=r;break
		if m==null: continue
		var best=null
		var bs:=-1e9
		var hx:Dictionary=w.J.get("hqx",{})
		if hx.has(str(k)):
			# posto riservato quando il campo e' stato disegnato
			_carve(w,float(hx[str(k)]),w.tc(float(hx[str(k)]),k),k,s,m,tm)
			continue
		# prima al centro e con spazio, poi ci si accontenta
		for tol:float in [0.0,.5,1.0]:
			var x:=-50.0-tol*24
			while x<=50.0+tol*24:
				var z:=w.tc(x,k)
				var q:=_score(w,x,z,k,s,m,tol)
				if q>bs: bs=q;best=Vector2(x,z)
				x+=1.0
			if bs>-1e8: break
		if best==null or bs<-1e8: continue
		_carve(w,best.x,best.y,k,s,m,tm)
const ACC:=4.4 # lunghezza del camminamento fra la linea e i gradini
static func _score(w:World,x:float,z:float,k:int,s:float,m:Dictionary,tol:=0.0)->float:
	if w.steep(x,k,.9-.5*tol): return -1e9
	var L:float=absf(m.z2-m.z0)
	var zf:=z+s*(ACC+L+1.65+2.2)
	if absf(zf)>195.5: return -1e9
	for r in w.rooms: if absf(r.x-x)<r.w*.5+3.9 and absf(r.z-z)<16: return -1e9
	for l in w.J.get("nic",[]): if absf(l.x-x)<4.5 and absf(l.z-z)<8: return -1e9
	for e in w.mgx.get(k,[]): if absf(e-x)<5: return -1e9
	for n in w.nodes:
		var b:=(n.z-z)*s
		if b>1.6 and b<ACC+8 and absf(n.x-x)<4.9-tol*.9: return -1e9
	var f0:=w.h(x,z)
	var lo:=1e9
	for e in [[-2.8,ACC+L],[2.8,ACC+L],[-2.8,ACC+L+3.6],[2.8,ACC+L+3.6],[0.0,2.6]]: lo=minf(lo,w.h(x+e[0],z+s*e[1]))
	if lo-f0<1.15-tol*.7: return -1e9
	# dall'oculare si deve vedere la terra di nessuno
	var o:=Vector3(x+1.1*s,w.h(x+1.5,z+s*2.6)+1.15,z+s*2.6)
	var v:=0.0
	for d in [40.0,80.0,130.0,190.0,240.0,290.0]:
		for a in [-.35,0.0,.35]:
			var p:=Vector3(x+sin(a)*d,0,z-s*cos(a)*d)
			if absf(p.x)>95 or absf(p.z)>195: continue
			p.y=w.h(p.x,p.z)+1.2
			if w.los(o,p): v+=1.0
	return v*3.0-absf(x)*.03
static func _carve(w:World,x:float,z:float,k:int,s:float,m:Dictionary,tm:int)->void:
	var f0:=w.h(x,z)
	for e in [[-3.0,ACC+3],[3.0,ACC+3],[-3.0,ACC+6],[3.0,ACC+6]]: f0=minf(f0,w.h(x+e[0],z+s*e[1])-1.62)
	var df:float=m.f0-m.f
	var L:float=absf(m.z2-m.z0)
	var z0:=z+s*ACC
	var z2:=z0+s*L
	var zc:=z2+s*1.65
	var wd:=5.0
	var dp:=3.3
	var line0:=w.h(x,z)
	var mk:int=maxi(1,w.in_trench(m.x,m.z))
	var set_:=func(px:float,pz:float,y:float)->void:
		var i:=roundi((px+100)*4)
		var j:=roundi((pz+200)*4)
		if i<1 or j<1 or i>=World.GX-1 or j>=World.GZ-1: return
		var o:=j*World.GX+i
		w.H[o]=minf(w.H[o],y)
		w.H0[o]=w.H[o]
		w.mask[o]=mk
	var u:=0.0
	while u<=ACC+L:
		var y:=lerpf(line0,f0,smoothstep(.3,ACC-.4,u)) if u<ACC else f0-df*(u-ACC)/L
		var a:=-.80
		while a<=.81:
			set_.call(x+a,z+s*u,y)
			a+=.125
		# nicchia dell'osservatorio, sul lato verso il centro
		if u>1.7 and u<3.6:
			a=.62
			while a<=1.95:
				set_.call(x+a*s,z+s*u,y+.12)
				a+=.125
		u+=.125
	var a:=-wd*.5-.22
	while a<=wd*.5+.23:
		var b:=-dp*.5-.22
		while b<=dp*.5+.23:
			set_.call(x+a,zc+b,f0-df)
			b+=.125
		a+=.125
	var r:={"x":x,"z":zc,"w":wd,"d":dp,"y":f0+1.62,"s":s,"k":k,"t":"comando","f":f0-df,"f0":f0,"steps":m.steps,"z0":z0,"z2":z2,"tm":tm}
	w.rooms.append(r)
	w.roofs.append({"x":x,"z":zc,"w":wd+.5,"d":dp+.4,"y":r.y})
	w.roofs.append({"x":x,"z":(z0+z2)*.5+s*.1,"w":1.7,"d":L,"y":r.y})
	var P:=Vector3(x+1.15*s,0,z+s*2.65)
	P.y=w.h(x+2.6*s,P.z)
	w.hq.append({"tm":tm,"r":r,"k":k,"s":s,"x":x,"z":z,"seat":Vector3(x+1.0*s,0,z+s*2.65),"peri":P,"table":Vector3(x,0,zc)})
	_nodes(w,x,z,s,[Vector3(x,k,z+s*1.9),Vector3(x+.7*s,k,z+s*2.65),Vector3(x,k,z0),Vector3(x,k,z2),Vector3(x,k,zc)])
# nuovi punti di passaggio in coda al piu' vicino della linea: la tabella dei percorsi si allarga
static func _nodes(w:World,x:float,z:float,s:float,N:Array)->void:
	var a:=w.node(x,z)
	if a<0: return
	var n:=w.nodes.size()
	var m:=N.size()
	var t:=n+m
	var out:=PackedByteArray()
	var par:=[a,n,n,n+2,n+3] # chi precede ogni nuovo punto
	var old:=w.nxt
	for i in n:
		out.append_array(old.slice(i*n*2,(i+1)*n*2))
		var ext:=PackedByteArray()
		ext.resize(m*2)
		var hop:=n if i==a else old.decode_s16((i*n+a)*2)
		for q in m: ext.encode_s16(q*2,hop)
		out.append_array(ext)
	for q in m:
		var row:=PackedByteArray()
		row.resize(t*2)
		for j in t: row.encode_s16(j*2,par[q])
		for j in m:
			# verso un altro punto nuovo: si scende se e' un discendente, altrimenti si risale
			var c:=n+j
			if j==q: row.encode_s16(c*2,c);continue
			var b:=c
			while b>=n and par[b-n]!=n+q: b=par[b-n]
			if b>=n: row.encode_s16(c*2,b)
		out.append_array(row)
	w.nxt=out
	for i in m:
		w.nodes.append(Vector3(N[i].x,N[i].y,N[i].z))
		var g:=Vector2i(floori(N[i].x/4),floori(N[i].z/4))
		if not w.grid.has(g): w.grid[g]=PackedInt32Array()
		w.grid[g].append(n+i)
# toglie cio' che chiudeva il passaggio nella parete della linea
static func clear(w:World)->void:
	for q in w.hq:
		for m in w.dyn:
			var hw:float={"wattle":1.18,"iron":1.15,"plank":.92}.get(m.kind,.80)
			for i in m.p.size():
				var p:Vector3=m.p[i]
				var b:float=(p.z-q.z)*q.s
				if absf(p.x-q.x)<hw and b>.25 and b<9.6 or absf(p.x-q.x-1.2*q.s)<1.1 and b>1.5 and b<3.9:
					var t:Transform3D=w.it(m,i)
					t.origin.y=-99
					m.p[i]=t.origin
					w.si(m,i,t)
# --- oggetti costruiti qui
static func _mesh(w:World,f:Forge,p:Vector3,ry:=0.0,far:=40.0)->MeshInstance3D:
	var i:=MeshInstance3D.new()
	i.mesh=f.done(Forge.mat(0,w.sc,-9.0))
	i.position=p
	i.rotation.y=ry
	i.visibility_range_end=far
	w.add_child(i)
	return i
static func phone(w:World,p:Vector3,ry:float)->void:
	# telefono da campo: cassetta di legno, manovella, cornetta sulla forcella, due fili
	var f:=Forge.new()
	f.col=Color(.20,.115,.05,0)
	f.box(Vector3(0,.10,0),Vector3(.26,.20,.13))
	f.col=Color(.05,.05,.048,0)
	f.tube(Vector3(.13,.11,0),Vector3(.165,.11,0),.010,.010,6)
	f.tube(Vector3(.165,.11,0),Vector3(.165,.155,0),.006,.006,6)
	f.tube(Vector3(-.09,.225,0),Vector3(.09,.225,0),.014,.014,8)
	for e in [-.095,.095]: f.tube(Vector3(e,.225,0),Vector3(e,.19,.045),.024,.030,10)
	f.col=Color(.45,.32,.12,.0)
	for e in [-.05,.05]: f.tube(Vector3(e,.18,.067),Vector3(e,.18,.082),.022,.022,10)
	w.liberi.append(_mesh(w,f,p,ry))
static func periscope(w:World,q:Dictionary)->void:
	var kit:String=(w.sc.def if q.tm else w.sc.att).kit
	var g:float=w.h(q.peri.x,q.peri.z)
	# oculare in trincea, obiettivo sopra tutto cio' che copre la vista nei primi metri
	var hi:float=q.peri.y+.45
	for i in 24:
		var u:=.8+i*.8
		hi=maxf(hi,w.h(q.peri.x,q.peri.z-q.s*u)+.62)
	# abbastanza alto da scoprire la linea nemica, non solo la terra di nessuno: si alza finche' il parapetto opposto
	# si vede da quasi tutto il settore
	var kn:=-1 if q.tm==0 else 1
	var best:=-1
	var ho:=hi
	for st in 13:
		var y2:=hi+st*.25
		if y2-g>6.6: break
		var n:=0
		for i in 13:
			var tx:float=clampf(q.x+(i-6)*9.0,-92,92)
			var tz:=w.tc(tx,kn)+(2.0 if kn<0 else -2.0)
			if w.los(Vector3(q.peri.x,y2,q.peri.z),Vector3(tx,w.h(tx,tz)+.55,tz)): n+=1
		if n>best+0: best=n;ho=y2
		if n>=11: break
	var top:float=clampf(ho-g,1.8,6.6)
	q.vede=best
	var f:=Forge.new()
	f.col=Color(.085,.092,.070,1)
	for a in 3: f.tube(Vector3(0,.78,0),Vector3(sin(a*TAU/3+.4)*.42,.02,cos(a*TAU/3+.4)*.42),.022,.016,8)
	f.tube(Vector3(0,.74,0),Vector3(0,.92,0),.055,.045,12)
	if kit.begins_with("de"):
		# Scherenfernrohr: due bracci verticali con gli obiettivi in cima
		for e in [-1.0,1.0]:
			f.tube(Vector3(e*.045,1.18,0),Vector3(e*.085,top,0),.040,.034,14)
			f.box(Vector3(e*.087,top+.03,.02),Vector3(.085,.10,.10))
			f.tube(Vector3(e*.045,1.30,-.02),Vector3(e*.045,1.33,-.15),.024,.028,12)
		f.box(Vector3(0,1.12,0),Vector3(.16,.16,.09))
	else:
		# periscopio a tubo unico, con impugnature
		f.tube(Vector3(0,.95,0),Vector3(0,top,0),.050,.042,16)
		f.tube(Vector3(0,top,0),Vector3(0,top+.12,0),.056,.050,16)
		f.tube(Vector3(0,1.30,-.02),Vector3(0,1.34,-.16),.026,.032,12)
		for e in [-1.0,1.0]: f.tube(Vector3(e*.05,1.12,0),Vector3(e*.17,1.10,-.02),.014,.016,8)
	f.col=Color(.32,.24,.10,0)
	f.tube(Vector3(0,.92,0),Vector3(0,.95,0),.085,.085,20)
	f.col=Color(.02,.03,.035,0)
	for e in ([-.087,.087] if kit.begins_with("de") else [0.0]): f.tube(Vector3(e,top+.045,.055),Vector3(e,top+.045,.075),.030,.030,14)
	var n:=_mesh(w,f,Vector3(q.peri.x,g,q.peri.z),PI if q.s>0 else 0.0,90)
	q.node=n
	q.eye=Vector3(q.peri.x,g+top+.06,q.peri.z)
	# frasche per nasconderlo, tavoletta di tiro e telefono nella nicchia
	phone(w,Vector3(q.x+1.62*q.s,g+.62,q.z+q.s*3.2),PI*.5)
	w._pb("legno",Vector3(q.x+1.62*q.s,g+.58,q.z+q.s*3.2),Vector3(.26,.05,.5))
	w._pb("legno",Vector3(q.x+1.70*q.s,g+.28,q.z+q.s*3.2),Vector3(.06,.56,.06))
# carta del settore disegnata dal rilievo vero, spianato dalle buche: curve di livello pulite, trincee, reticoli e quadrettatura
static func sheet(w:World)->ImageTexture:
	const N:=100
	const M:=200
	var G:=PackedFloat32Array()
	G.resize((N+1)*(M+1))
	for j in M+1: for i in N+1: G[j*(N+1)+i]=w.h(clampf(i*2.0-100.0,-99,99),clampf(j*2.0-200.0,-199,199))
	# le buche sono rumore per chi disegna: tre passate di media le tolgono
	for q in 3:
		var A:=G.duplicate()
		for j in M+1: for i in N+1:
			var a:=0.0
			for y in range(-2,3): for x in range(-2,3): a+=G[clampi(j+y,0,M)*(N+1)+clampi(i+x,0,N)]
			A[j*(N+1)+i]=a/25.0
		G=A
	const WX:=512
	const WY:=768
	var I:=Image.create(WX,WY,true,Image.FORMAT_RGB8)
	var at:=func(x:float,z:float)->float:
		var u:=clampf((x+100.0)*.5,0,N-.01);var v:=clampf((z+200.0)*.5,0,M-.01);var i:=int(u);var j:=int(v);u-=i;v-=j
		return lerpf(lerpf(G[j*(N+1)+i],G[j*(N+1)+i+1],u),lerpf(G[(j+1)*(N+1)+i],G[(j+1)*(N+1)+i+1],u),v)
	var row:=PackedFloat32Array()
	var sx:=200.0/WX
	var sz:=400.0/WY
	for j in WY:
		var z:=j*sz-200.0
		for i in WX:
			var x:=i*sx-100.0
			var h0:float=at.call(x,z)
			var gx:float=(at.call(x+.8,z)-h0)/.8
			var gz:float=(at.call(x,z+.8)-h0)/.8
			var sl:=maxf(sqrt(gx*gx+gz*gz),.004)
			var c:=Color(.77,.70,.54)*(.96+.07*w.noise.get_noise_2d(i*.10,j*.10)+.03*w.noise.get_noise_2d(i*2.1,j*2.1))
			# distanza vera dalla curva, in metri: linea sottile e continua, quella ogni cinque piu' marcata
			var k:=h0/1.0
			var d:=absf(k-roundf(k))*1.0/sl
			var big:=posmod(roundi(k),5)==0
			c=c.lerp(Color(.46,.28,.14),clampf(1.0-(d-(.30 if big else .12))/.45,0,1)*(.75 if big else .42))
			var q:=minf(absf(fposmod(x+100.0+12.5,25.0)-12.5),absf(fposmod(z+200.0+12.5,25.0)-12.5))
			c=c.lerp(Color(.22,.18,.13),clampf(1.0-(q-.10)/.32,0,1)*.45)
			I.set_pixel(i,j,c)
	# trincee: tratto pieno a inchiostro, nemico in rosso e propria in blu, camminamenti piu' sottili
	var ink:=func(x:float,z:float,rr:float,c:Color)->void:
		var cx:=(x+100.0)/sx
		var cy:=(z+200.0)/sz
		for y in range(floori(cy-rr-1),ceili(cy+rr+1)+1): for a in range(floori(cx-rr-1),ceili(cx+rr+1)+1):
			if a<0 or y<0 or a>=WX or y>=WY: continue
			var e:=clampf(rr+.6-Vector2(a-cx,y-cy).length(),0,1)
			if e>0: I.set_pixel(a,y,I.get_pixel(a,y).lerp(c,e*.9))
	for i in w.nodes.size():
		var a:Vector3=w.nodes[i]
		var com:=int(a.y) in [5,6]
		var c:=Color(.07,.12,.38) if a.z>w.tc(a.x,1)-14.0 else Color(.55,.06,.04)
		var b:=w.near_links(i)
		for j in b:
			var B:Vector3=w.nodes[j]
			var n:=maxi(1,ceili(Vector2(B.x-a.x,B.z-a.z).length()/.3))
			for q in n: ink.call(lerpf(a.x,B.x,float(q)/n),lerpf(a.z,B.z,float(q)/n),.55 if com else 1.15,c)
	I.generate_mipmaps()
	return ImageTexture.create_from_image(I)
static func paper(w:World,t:Texture2D,p:Vector3,sz:Vector2,b:Basis,c:=Color(.80,.78,.74))->void:
	var q:=QuadMesh.new()
	q.size=sz
	var m:=StandardMaterial3D.new()
	m.albedo_texture=t
	m.albedo_color=c
	m.roughness=.95
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var i:=MeshInstance3D.new()
	i.mesh=q
	i.material_override=m
	i.transform=Transform3D(b,p)
	i.visibility_range_end=26
	i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(i)
	w.liberi.append(i)
# cartello di assi con la scritta che ci sta sempre dentro: la tavola si allunga sul testo, il testo si stringe se non basta
static func board(w:World,p:Vector3,ry:float,t:String,mx:=1.5,hh:=.19)->Node3D:
	var fo:=ThemeDB.fallback_font
	var fs:=64
	var tw:=fo.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	var px:=hh*.62/fs
	var bw:=tw*px+.14
	if bw>mx: px*=(mx-.14)/(tw*px);bw=mx
	var i:=MeshInstance3D.new()
	var b:=BoxMesh.new()
	b.size=Vector3(maxf(bw,.42),hh,.025)
	i.mesh=b
	i.material_override=w._surf("interno")
	i.position=p
	i.rotation=Vector3(0,ry,w.noise.get_noise_2d(p.x*3.0,p.z*3.0)*.03)
	i.visibility_range_end=50
	w.add_child(i)
	# faccia: una sola asse, senza le fessure che tagliavano le lettere
	var F:=ImmediateMesh.new()
	F.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx:=b.size.x*.5
	var hy:=hh*.5
	for e in [[-1,1],[1,1],[1,-1],[-1,1],[1,-1],[-1,-1]]:
		F.surface_set_normal(Vector3.BACK)
		F.surface_set_uv(Vector2(.070+(e[1]*.5+.5)*.088,e[0]*hx*.6+p.x*.37))
		F.surface_add_vertex(Vector3(e[0]*hx,e[1]*hy,.0132))
	F.surface_end()
	var fm:=StandardMaterial3D.new()
	fm.albedo_texture=w._t("weathered_planks_d")
	fm.albedo_color=Color(1.35,1.22,1.02)
	fm.roughness=.9
	var fi:=MeshInstance3D.new()
	fi.mesh=F
	fi.material_override=fm
	fi.visibility_range_end=50
	i.add_child(fi)
	var l:=Label3D.new()
	l.text=t
	l.font=fo
	l.font_size=fs
	l.pixel_size=px
	l.outline_size=0
	l.modulate=Color(.05,.035,.02)
	l.shaded=true
	l.double_sided=false
	l.visibility_range_end=32
	l.position.z=.0145
	i.add_child(l)
	w.boards.append({"n":i,"p":p})
	return i
static func sign_(w:World,p:Vector3,ry:float,t:String)->void: board(w,p,ry,t)
# cartelli agli imbocchi: inchiodati alla parete piu' vicina che esiste davvero, con il loro palo piantato nel fondo
static func signs(w:World)->void:
	for q in w.J.signs:
		var k:int=int(q.k)
		var s:=signf(k)
		for dx:float in [1.7,-1.7,2.2,-2.2,2.8,-2.8,3.4,-3.4,4.0,-4.0]:
			var x:float=q.x+dx
			if w.steep(x,k,.8): continue
			var c:=w.tc(x,k)
			var f:=w.h(x,c)
			var ok:=true
			for e in [-.7,-.35,0.0,.35,.7]:
				if w.h(x+e,c+s*1.75)-f<1.25 or w.in_trench(x+e,c+s*1.75)>0 or absf(w.h(x+e,c+s*.7)-f)>.3: ok=false
			for r in w.rooms: if absf(r.x-x)<2.2 and absf(r.z0-c)<3: ok=false
			for r in w.J.get("nic",[]): if absf(r.x-x)<2.4 and absf(r.z-c)<3: ok=false
			for b in w.boards: if Vector2(b.p.x-x,b.p.z-c).length()<3: ok=false
			if not ok: continue
			var z:=c+s*.99
			board(w,Vector3(x,f+1.42,z),PI if s>0 else 0.0,q.t,1.15)
			w._pb("legno",Vector3(x,f+.78,z+s*.045),Vector3(.075,1.62,.055))
			break
const SIGN:={"uk":{"comando":"BATTALION H.Q.","brande":"DUGOUT 14 MEN","cucina":"COOKHOUSE","infermeria":"FIRST AID","piccolo":"DUGOUT 4 MEN"},"fr":{"comando":"P. C. BATAILLON","brande":"ABRI 14 HOMMES","cucina":"CUISINE","infermeria":"POSTE DE SECOURS","piccolo":"ABRI 4 HOMMES"},"de":{"comando":"GEFECHTSSTAND","brande":"UNTERSTAND 14 MANN","cucina":"KÜCHE","infermeria":"SANITÄTS-UNTERSTAND","piccolo":"UNTERSTAND 4 MANN"}}
# --- arredo minuto di ogni ricovero: L converte coordinate della stanza in coordinate del mondo
static func dress(w:World,r:Dictionary,ty:String)->void:
	var R:=RandomNumberGenerator.new()
	R.seed=hash(Vector2i(roundi(r.x*10),roundi(r.z*10)))
	var s:float=r.s
	var f:float=r.f
	var hw:float=r.w*.5-.32
	var hd:float=r.d*.5-.3
	var q:float=0.0 if s>0 else PI
	var L:=func(a:float,y:float,b:float)->Vector3: return Vector3(r.x+a,f+y,r.z+b*s)
	var kit:String=(w.sc.def if r.k<0 else w.sc.att).kit
	# puntelli e trave di spina che reggono il solaio, zeppe comprese
	for e in ([] if ty=="piccolo" else [-.98,.98]):
		w._pb("interno",L.call(e,.96,-.10),Vector3(.13,1.92,.13),R.randf_range(-.05,.05))
		w._pb("interno",L.call(e,1.86,-.10),Vector3(.34,.07,.20))
	if ty!="piccolo": w._pb("interno",L.call(0,1.93,-.10),Vector3(r.w*.96,.10,.16))
	# pedane sul fondo umido
	for i in 9: w._pb("interno",L.call(R.randf_range(-.02,.02),.035,-hd+.16+i*(hd*2-.2)/8.0),Vector3(1.12,.03,.115),R.randf_range(-.05,.05))
	# cartello sulla trave dell'ingresso, rivolto al corridoio
	sign_(w,Vector3(r.x,r.hu+.11,r.z0-s*.44),(PI if s>0 else 0.0),SIGN["de" if kit.begins_with("de") else kit].get(ty,""))
	# pastrani e tascapani appesi ai chiodi, con l'elmo sopra
	for i in 2:
		var a:float=(-1.0 if i else 1.0)*(hw+.18)
		var b:=R.randf_range(-.15,.55)
		if ty=="piccolo" or ty in ["brande","infermeria"] and i==1: continue
		w._pb("panno",L.call(a,1.12,b),Vector3(.13,.88,.40),0,0,R.randf_range(-.05,.05))
		w._pb("panno",L.call(a*.985,1.05,b+.20),Vector3(.10,.60,.12),R.randf_range(-.2,.2))
		w._pb("ferro",L.call(a,1.60,b),Vector3(.10,.02,.02))
	# mensola con scatolette, tazze, candela
	var sb:float=hd+.16
	if ty!="cucina":
		w._pb("interno",L.call(-.62,1.36,sb),Vector3(.95,.03,.20))
		for i in 4: w._pm("can_rusted",L.call(-1.0+i*.17+R.randf_range(-.02,.02),1.375,sb+R.randf_range(-.03,.03)),R.randf()*6,.8)
		w._pm("wooden_candlestick",L.call(-.24,1.375,sb),R.randf()*6,.62)
		w.wicks.append(L.call(-.24,1.515,sb))
	# lettere e fotografie inchiodate alle assi
	for i in 5: w._pb("carta",L.call(R.randf_range(-.2,1.3),R.randf_range(1.15,1.6),hd+.262),Vector3(R.randf_range(.07,.13),R.randf_range(.09,.17),.004),0,0,R.randf_range(-.15,.15))
	match ty:
		"brande":
			for i in 5: w._pb("carta",L.call(.1+R.randf_range(-.13,.13),.447,hd-.35+R.randf_range(-.10,.10)),Vector3(.055,.002,.085),R.randf()*6)
			w._pm("pouch",L.call(-.75,1.62,.8),R.randf()*6,1.3)
			w._pm("metal_jug",L.call(.62,0,hd-.10),R.randf()*6,.8)
			# calze ad asciugare su uno spago
			w._pb("nastro",L.call(0,1.74,.32),Vector3(1.75,.006,.006),0,0,.02)
			for i in 5: w._pb("panno",L.call(-.66+i*.30,1.63,.32),Vector3(.07,.20,.015),0,0,R.randf_range(-.08,.08))
			w._pm("street_rat",L.call(R.randf_range(-.8,.8),0,-hd+.1),R.randf()*6,1.5)
		"cucina":
			for i in 14: w._pb("tronchi_v",L.call(hw-.35+R.randf_range(-.18,.18),.05+.085*(i/5),-hd+.95+(i%5)*.10),Vector3(.55,.08,.08),R.randf_range(-.06,.06))
			for i in 3: w._pm("pot_enamel_01",L.call(-hw+.1+i*.34,1.50,sb-.02),R.randf()*6,.75)
			w._pb("interno",L.call(-hw+.44,1.46,sb),Vector3(1.05,.03,.24))
			for i in 4: w._pb("pane",L.call(-.72+i*.13,.83,hd-.55),Vector3(.11,.075,.22),R.randf_range(-.3,.3))
			w._pm("metal_jug",L.call(-hw+.2,0,-hd+.2),1,.95)
		"infermeria":
			for i in 7: w._pb("vetro",L.call(-1.02+i*.12,1.43,sb-.03),Vector3(.045,.10+.03*(i%3),.045),R.randf())
			w._pb("panno",L.call(-.1,.02,.35),Vector3(.42,.05,.30),R.randf()*3)
			for i in 4: w.stq.append([r.x+R.randf_range(-.9,.9),r.z+R.randf_range(-.6,.6),R.randf_range(.15,.4),R.randf()*6,0,.8,0,1])
			w._pm("wooden_bucket_01",L.call(-.15,0,hd-.1),R.randf()*6,.7)
		"comando":
			_hq_room(w,r,L,q,hw,hd,sb,kit,R)
static func _hq_room(w:World,r:Dictionary,L:Callable,q:float,hw:float,hd:float,sb:float,kit:String,R:RandomNumberGenerator)->void:
	var t:=w.hq_map
	if t==null:
		t=sheet(w)
		w.hq_map=t
	# tavolo con la carta del settore, lumi, telefono, cannocchiale, squadre
	# il tavolo misura 1,30 x 0,81 e il piano sta a 0,92: tutto cio' che ci sta sopra resta dentro il bordo
	w._pm("wooden_table_02",L.call(.35,0,.22),q,1.15)
	var ty:=.922
	paper(w,t,L.call(.38,ty+.004,.20),Vector2(.50,.75),Basis(Vector3.UP,PI*.5+q+.04)*Basis(Vector3.RIGHT,-PI*.5))
	phone(w,L.call(-.13,ty,.46),q+.25)
	w._pm("vintage_oil_lamp",L.call(.88,ty,.47),0,.75)
	w.lamps.append(L.call(.88,ty+.30,.47))
	for i in 3: w._pb("interno",L.call(.2+i*.18,ty+.010,.06+R.randf_range(0,.22)),Vector3(.17,.006,.012),R.randf()*3)
	# una bottiglia sul tavolo, le altre a terra contro la parete
	_bottiglie(w,L.call(.60,ty,.55),q,1)
	_bottiglie(w,L.call(1.62,.0,hd+.12),q,3)
	# carta grande alla parete con le puntine e il filo delle linee telefoniche
	# una carta sola, rivolta alla stanza e staccata dalla tavola: due facce nello stesso punto sfarfallavano
	w._pb("interno",L.call(.45,1.22,hd+.255),Vector3(1.02,1.02,.02))
	paper(w,t,L.call(.45,1.22,hd+.232),Vector2(.62,.93),Basis(Vector3.UP,PI if s_(r)>0 else 0.0))
	for e in [[-.30,.455],[.30,.455],[-.30,-.455],[.30,-.455]]: w._pb("ferro",L.call(.45+e[0],1.22+e[1],hd+.228),Vector3(.014,.014,.006))
	for i in 8: w._pb("carta",L.call(1.15+R.randf_range(-.06,.30),R.randf_range(1.0,1.62),hd+.262),Vector3(.11,.15,.003),0,0,R.randf_range(-.1,.1))
	# branda, coperta, stufa, sedie, registri, cassa dei documenti
	w._pb("interno",L.call(-hw+.24,.36,-.15),Vector3(.70,.05,1.85))
	for e in [-.92,.72]: w._pb("interno",L.call(-hw+.24,.18,e),Vector3(.66,.36,.07))
	w._pb("coperta",L.call(-hw+.24,.44,-.05),Vector3(.68,.10,1.5))
	w._pb("panno",L.call(-hw+.24,.46,-.88),Vector3(.44,.10,.26))
	w._pm("wooden_stool_01",L.call(.35,0,-.42),1.0,1.0)
	w._pm("folding_wooden_stool",L.call(1.35,0,.1),q+1.3,.8)
	w._pm("barrel_stove",L.call(hw-.12,0,-hd+.30),q-PI*.5,.72)
	w._pb("ferro",L.call(hw-.12,1.35,-hd+.30),Vector3(.09,1.3,.09))
	w.fires.append(L.call(hw-.12,2.35,-hd+.30))
	w._pm("wooden_military_crate",L.call(-.55,0,hd-.02),q,.6)
	for i in 6: w._pb("carta" if i%3==0 else "panno",L.call(-.98+i*.055,1.49,sb+.02),Vector3(.04,.21,.15),0,0,R.randf_range(-.04,.04))
	w._pb("panno",L.call(.82,ty+.006,.02),Vector3(.22,.012,.18),.3)
	# doppino del telefono: dal tavolo alla parete, lungo lo spigolo del soffitto e fuori dalla scala, fissato con i chiodi
	_doppino(w,r,L,hw,hd,ty)
static func s_(r:Dictionary)->float: return r.s
# singole bottiglie prese dal modello, che ne contiene quattro in fila
static func _bottiglie(w:World,p:Vector3,q:float,n:int)->void:
	var E:=World.model_mesh("wine_bottles_01")
	for i in n:
		var e=E[(i+1)%E.size()]
		var B:AABB=e[1]*e[0].get_aabb()
		var c:=B.get_center()
		var m:=MeshInstance3D.new()
		m.mesh=e[0]
		m.transform=Transform3D(Basis(Vector3.UP,q+i*1.7),p+Vector3(i*.10,0,0))*Transform3D(Basis(),Vector3(-c.x,-B.position.y,-c.z))*(e[1] as Transform3D)
		m.visibility_range_end=26
		w.add_child(m)
		w.liberi.append(m)
static func _doppino(w:World,r:Dictionary,L:Callable,hw:float,hd:float,ty:float)->void:
	var f:=Forge.new()
	f.col=Color(.018,.016,.014,0)
	var top:float=float(r.und)-float(r.f)-.05
	var sx:float=-r.w*.5+.045
	# punti in coordinate della stanza: altezza dal pavimento, b positivo verso il fondo
	var zd:float=-(r.d*.5)+.045
	var P:=[Vector3(-.13,ty+.02,.52),Vector3(-.13,ty-.04,.64),Vector3(-.16,.20,.80),Vector3(-.40,.02,hd+.20),Vector3(-1.30,.02,hd+.22),Vector3(sx,.04,hd+.18),Vector3(sx,top,hd+.18),Vector3(sx,top-.015,.4),Vector3(sx,top,-.5),Vector3(sx,top,zd),Vector3(-.70,top-.01,zd)]
	var U:=[]
	for e in P: U.append(L.call(e.x,e.y,e.z))
	# scala: sotto le travi, contro il fianco
	var hy:float=r.hu-.05
	U.append(Vector3(r.x-.615,U[-1].y,r.z2-r.dr*.02))
	U.append(Vector3(r.x-.615,hy,r.z2-r.dr*.10))
	U.append(Vector3(r.x-.615,hy-.012,(r.z0+r.z2)*.5))
	U.append(Vector3(r.x-.615,hy,r.z0-r.dr*.20))
	var o:Vector3=U[0]
	for i in U.size()-1:
		for e in [Vector3.ZERO,Vector3(0,.012,0)]: f.tube(U[i]-o+e,U[i+1]-o+e,.0032,.0032,5,false)
		if i>4:
			var c:Vector3=U[i]-o
			f.box(c+Vector3(0,.006,0),Vector3(.014,.030,.014))
	r.filo=_mesh(w,f,o,0.0,30)
# --- osservatorio: assi, pedana, sacchi e periscopio
static func post(w:World)->void:
	for q in w.hq:
		var s:float=q.s
		for lv in 6:
			for i in 9:
				var u:=.95+i*.44
				var y:float=w.h(q.x,q.z+s*u)+.13+lv*.235
				if y>w.h(q.x-1.2,q.z+s*u)-.05: continue
				w._pb("legno",Vector3(q.x-.66,y,q.z+s*u),Vector3(.46,.225,.04),PI*.5)
				if u<1.6 or u>3.7: w._pb("legno",Vector3(q.x+.66,y,q.z+s*u),Vector3(.46,.225,.04),PI*.5)
			for i in 4:
				w._pb("legno",Vector3(q.x+1.80*s,w.h(q.x+1.4*s,q.z+s*2.65)+.13+lv*.235,q.z+s*(1.95+i*.46)),Vector3(.46,.225,.04),PI*.5)
		for i in 12: w._pb("legno",Vector3(q.x,w.h(q.x,q.z+s*(.8+i*.30))+.04,q.z+s*(.8+i*.30)),Vector3(.95,.03,.13))
		for i in 6: w._pb("legno",Vector3(q.x+(.72+i*.18)*s,w.h(q.x+1.2*s,q.z+s*2.65)+.04,q.z+s*2.65),Vector3(.13,.03,1.35))
		for e in [-.66,.66]:
			var y:float=w.h(q.x,q.z+s*.9)
			w._pb("legno",Vector3(q.x+e,y+.85,q.z+s*.88),Vector3(.10,1.75,.10))
		# corona di sacchi attorno all'obiettivo, con la feritoia verso il nemico
		for l in 2:
			for i in 7:
				var a:=(i-3)*.52+(.26 if l else 0.0)
				if absf(a)<.35: continue
				var p:=Vector3(q.peri.x+sin(a)*1.05,0,q.peri.z-s*cos(a)*.95)
				p.y=w.h(p.x,p.z)+.10+l*.20
				if w.in_trench(p.x,p.z)==0: w._bagt.append(Transform3D(Basis(Vector3.UP,-a*s+.05),p))
		periscope(w,q)
