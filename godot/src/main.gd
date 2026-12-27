extends Node
# Menu, impostazioni, interfaccia e ciclo delle partite
const SCN:=[["somme_uk","La Somme","Impero britannico","1° luglio 1916, ore 7:30. Bosco di Thiepval, il primo assalto."],["somme_de","La Somme","Impero tedesco","1° luglio, sera. Schwaben Redoubt, il contrattacco."],["verdun_de","Verdun","Impero tedesco","21 febbraio 1916. Bosco di Caures, neve e fanteria d’assalto."],["verdun_fr","Verdun","Repubblica francese","24 ottobre 1916. Douaumont, fango e nebbia."]]
const DIF:={"somme_uk":"Impero tedesco","somme_de":"Impero britannico","verdun_de":"Repubblica francese","verdun_fr":"Impero tedesco"}
const QS:={"bassa":{"i":0,"splat":2048,"grass":7000,"att":24,"def":13,"lod":.6,"scale":.67,"part":.45,"dead":.6,"rag":90,"deb":45,"taa":false,"msaa":0},"media":{"i":1,"splat":4096,"grass":18000,"att":34,"def":17,"lod":.8,"scale":.8,"part":.75,"dead":1.0,"rag":140,"deb":80,"taa":true,"msaa":0},"alta":{"i":2,"splat":4096,"grass":36000,"att":44,"def":20,"lod":1.2,"scale":.77,"part":1.3,"dead":1.0,"rag":190,"deb":150,"taa":true,"msaa":0},"massima":{"i":3,"splat":4096,"grass":46000,"att":52,"def":22,"lod":1.7,"scale":.80,"part":1.6,"dead":1.6,"rag":240,"deb":210,"taa":true,"msaa":0},"cinema":{"i":3,"splat":4096,"grass":64000,"att":52,"def":22,"lod":2.2,"scale":1.0,"fsr":true,"part":1.6,"dead":1.6,"rag":240,"deb":210,"taa":true,"msaa":0,"cin":true}}
var g:Game
var snd:Snd
var qn:="alta"
var cls:="fante"
var arm:="shotgun"
var cur:Dictionary={}
var sid:=""
var ui:CanvasLayer
var post:ColorRect
var pm:ShaderMaterial
# l'effetto finale: intero (gas, ferite, stordimento sfocano lo schermo) e calmo, che non prepara le copie sfocate
var schermo:Array[Shader]=[null,null]
var calma:=0.0
var hud:Control
var L:={}
var scr:={}
var fade:=0.0
var fadeT:=0.0
var subT:=0.0
var hintT:=0.0
var idT:=0.0
var cap:=""
var kback:="menu"
var paused:=true
var god:=false # immortalita' del menu sviluppatore
var ammo:=false # munizioni che non calano
var frozen:=false # nemici che non si muovono
var tscale:=1.0
var carri:=true # carri armati in campo
var terza:=false # la propria morte vista da fuori
var hudon:=true # scritte sullo schermo
var salute:=0 # 0 quando serve, 1 sempre, 2 mai
var meteo:=true # tempo che cambia
var pioggia:=0 # 0 come quel giorno, 1 piove, 2 non piove mai
var acqua:=true # cerchi e schizzi nelle pozze
var noatt:=false # sviluppatore: comandante senza attese
var hx:Control
const Hudx:=preload("res://src/hudx.gd")
var test:=false
var epi:Control
var vol:=1.0
const CR:=Color("#e9e1cd")
const DM:=Color("#a0967f")
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	Keys.load_cfg()
	qn=Keys.cfg.get_value("gioco","q","alta")
	if not QS.has(qn):
		qn="alta"
	_avvio()
	cls=Keys.cfg.get_value("gioco","cls","fante")
	arm=Keys.cfg.get_value("gioco","arm","shotgun")
	vol=Keys.cfg.get_value("gioco","vol",1.0)
	carri=Keys.cfg.get_value("gioco","carri",true)
	terza=Keys.cfg.get_value("gioco","terza",false)
	hudon=Keys.cfg.get_value("gioco","hud",true)
	salute=Keys.cfg.get_value("gioco","salute",0)
	meteo=Keys.cfg.get_value("gioco","meteo",true)
	var pi=Keys.cfg.get_value("gioco","pioggia",0)
	pioggia=(0 if pi else 2) if pi is bool else int(pi)
	acqua=Keys.cfg.get_value("gioco","acqua",true)
	snd=Snd.new()
	add_child(snd)
	snd.process_mode=Node.PROCESS_MODE_PAUSABLE
	DisplayServer.window_set_title("1916")
	var pl:=CanvasLayer.new()
	pl.layer=1
	add_child(pl)
	post=ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pm=ShaderMaterial.new()
	schermo[0]=load("res://shaders/screen.gdshader")
	schermo[1]=Shader.new()
	schermo[1].code=schermo[0].code.replace("filter_linear_mipmap; // schermo","filter_linear;").replace("const bool CALMO=false;","const bool CALMO=true;")
	pm.shader=schermo[0]
	pm.set_shader_parameter("lb",load("res://tex/lens_blood.png"))
	pm.set_shader_parameter("lm",load("res://tex/lens_mud.png"))
	post.material=pm
	pl.add_child(post)
	post.visible=false
	ui=CanvasLayer.new()
	ui.layer=2
	add_child(ui)
	_theme()
	_hud()
	_screens()
	if not test and Keys.cfg.get_value("gioco","full",true):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	show_("menu")
var theme:Theme
func _theme()->void:
	theme=Theme.new()
	var f:=SystemFont.new()
	f.font_names=["Palatino Linotype","Book Antiqua","Palatino","Georgia","serif"]
	f.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
	theme.default_font=f
	theme.default_font_size=20
	theme.set_color("font_color","Label",Color("#d9d2c2"))
	var sb:=func(bg:Color,bo:Color)->StyleBoxFlat:
		var s:=StyleBoxFlat.new()
		s.bg_color=bg
		s.border_color=bo
		s.set_border_width_all(1)
		s.content_margin_left=20
		s.content_margin_right=20
		s.content_margin_top=11
		s.content_margin_bottom=11
		return s
	theme.set_stylebox("normal","Button",sb.call(Color(0,0,0,0),Color("#5a5140")))
	theme.set_stylebox("hover","Button",sb.call(Color("#2a251b"),Color("#a0906a")))
	theme.set_stylebox("pressed","Button",sb.call(Color("#d9d2c2"),Color("#d9d2c2")))
	theme.set_stylebox("hover_pressed","Button",sb.call(Color("#e9e1cd"),Color("#e9e1cd")))
	theme.set_stylebox("disabled","Button",sb.call(Color(0,0,0,0),Color("#3a352a")))
	theme.set_stylebox("focus","Button",sb.call(Color(0,0,0,0),Color("#d8b66a")))
	for k in ["font_color","font_hover_color","font_focus_color"]:
		theme.set_color(k,"Button",CR)
	for k in ["font_pressed_color","font_hover_pressed_color"]:
		theme.set_color(k,"Button",Color("#14120d"))
	theme.set_color("font_disabled_color","Button",DM)
func lab(p:Node,t:String,s:=20,c:=Color("#d9d2c2"),wrap:=900)->Label:
	var l:=Label.new()
	l.text=t
	l.add_theme_font_size_override("font_size",s)
	l.add_theme_color_override("font_color",c)
	if wrap>0:
		l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x=wrap
	p.add_child(l)
	return l
func btn(p:Node,t:String,f:Callable,tog:=false)->Button:
	var b:=Button.new()
	b.text=t
	b.toggle_mode=tog
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(f)
	p.add_child(b)
	return b
func _screen(n:String)->VBoxContainer:
	var bg:=ColorRect.new()
	bg.color=Color("#0d0c0a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.theme=theme
	ui.add_child(bg)
	_sfondo(bg,n)
	var sc:=ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(sc)
	var m:=MarginContainer.new()
	for e in [["left",120],["right",80],["top",60],["bottom",50]]:
		m.add_theme_constant_override("margin_"+e[0],e[1])
	m.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	sc.add_child(m)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",14)
	m.add_child(v)
	bg.visible=false
	scr[n]=bg
	return v
# dietro ai testi il fronte stesso, scurito dove si legge
var bgt:Array[TextureRect]=[]
func _sfondo(bg:Control,n:String)->void:
	if n in ["pause","keys"]: return
	var t:=TextureRect.new()
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	t.modulate=Color(.78,.76,.72)
	bg.add_child(t)
	if n=="menu": t.texture=load("res://res/menu_verdun_fr.webp")
	else: bgt.append(t)
	var g:=Gradient.new()
	g.set_color(0,Color(.045,.042,.035,.90))
	g.set_color(1,Color(.045,.042,.035,.42))
	var gt:=GradientTexture2D.new()
	gt.gradient=g
	gt.fill_from=Vector2(.35,0)
	gt.fill_to=Vector2(1,.15)
	var v:=TextureRect.new()
	v.texture=gt
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	v.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bg.add_child(v)
func row(p:Node)->HBoxContainer:
	var h:=HBoxContainer.new()
	h.add_theme_constant_override("separation",10)
	p.add_child(h)
	return h
func show_(n:String)->void:
	for k in scr:
		scr[k].visible=k==n
	if n!="":
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func _screens()->void:
	var v:=_screen("menu")
	lab(v,"1916",130,CR,0)
	lab(v,"Non ci sono punti, medaglie o missioni. C’è una trincea davanti a voi: prendetela, poi svuotatela. Quando un uomo cade, tocca al successivo.",21)
	var gr:=GridContainer.new()
	gr.columns=2
	gr.add_theme_constant_override("h_separation",28)
	gr.add_theme_constant_override("v_separation",14)
	v.add_child(gr)
	# ogni campo si gioca da tutte e due le parti
	for s in SCN:
		var c:=VBoxContainer.new()
		c.add_theme_constant_override("separation",5)
		gr.add_child(c)
		lab(c,"%s. %s"%[s[1],s[3]],18,Color("#d9d2c2"),560)
		var h:=row(c)
		for e in [[s[0],s[2],"attacca"],[s[0]+"_r",DIF[s[0]],"difende"]]:
			var b:=btn(h,"%s\n%s"%[e[1],e[2]],func():brief(e[0]))
			b.custom_minimum_size=Vector2(275,66)
	var q:=row(v)
	lab(q,"Grafica",20,DM,0)
	for k in QS:
		var b:=btn(q,k.capitalize(),func():qn=k;_save();_marks(),true)
		b.set_meta("q",k)
	var wq:=btn(q,"",func():acqua=not acqua;_save();_terzatext(),true)
	wq.set_meta("opz","acqua")
	var r:=row(v)
	btn(r,"Comandi",func():_keys("menu"))
	btn(r,"Schermo intero o finestra",func():var f:=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN;DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if f else DisplayServer.WINDOW_MODE_FULLSCREEN);Keys.cfg.set_value("gioco","full",not f);Keys.save())
	btn(r,"Esci",func():get_tree().quit())
	L.leg=lab(v,"",17,DM,1140)
	lab(v,"Contiene violenza di guerra esplicita: mutilazioni, sangue, agonia. I nomi dei soldati sono inventati, luoghi e fatti sono reali. Consigliate le cuffie.",17,DM,1140)
	v=_screen("brief")
	L.bh=lab(v,"",54,CR,0)
	L.bs=lab(v,"",19,DM)
	L.bt=lab(v,"",21)
	lab(v,"Chi sei",27,CR,0)
	L.c1=VBoxContainer.new()
	v.add_child(L.c1)
	L.bu=lab(v,"",18,DM)
	r=row(v)
	L.car=btn(r,"",func():carri=not carri;_save();_cartext(),true)
	L.car.custom_minimum_size.x=270
	_terza(r)
	r=row(v)
	_opz(r)
	L.cart=lab(v,"",18,DM,1140)
	r=row(v)
	L.go=btn(r,"Scendi in trincea",start)
	btn(r,"Indietro",func():show_("menu"))
	v=_screen("pause")
	lab(v,"In pausa",54,CR,0)
	r=row(v)
	btn(r,"Riprendi",resume)
	btn(r,"Comandi",func():_keys("pause"))
	btn(r,"Abbandona il fronte",quit_)
	_terza(r)
	r=row(v)
	_opz(r)
	lab(v,"Sviluppatore",27,CR,0)
	lab(v,"Scorciatoie per provare il gioco. Restano attive fino a quando le spegni.",18,DM)
	var dv:=row(v)
	L.god=btn(dv,"",func():god=not god;_devtext(),true)
	L.ammo=btn(dv,"",func():ammo=not ammo;_devtext(),true)
	L.froz=btn(dv,"",func():frozen=not frozen;_devtext(),true)
	L.noat=btn(dv,"",func():noatt=not noatt;_devtext(),true)
	for b in [L.god,L.ammo,L.froz,L.noat]:
		b.custom_minimum_size.x=250
	var dv2:=row(v)
	btn(dv2,"Rifornisci subito",func():
		if g:
			g.pl.resupply()
			resume())
	btn(dv2,"Salta l’attesa",func():
		if g:
			g.zero=g.t+1.5
			resume())
	btn(dv2,"Svuota la trincea nemica",func():
		if g:
			g.dev_wipe()
			resume())
	btn(dv2,"Portami alla trincea nemica",func():
		if g:
			g.dev_jump()
			resume())
	btn(dv2,"Cambia subito personaggio",func():
		if g:
			resume()
			g.pl.cambia(cls,arm))
	var dv3:=row(v)
	lab(dv3,"Velocità del tempo",20,Color("#d9d2c2"),210)
	for k in [1.0,2.0,4.0]:
		var b:=btn(dv3,"×%d"%int(k),func():tscale=k;_devtext(),true)
		b.set_meta("ts",k)
	lab(v,"Il prossimo uomo",27,CR,0)
	lab(v,"La scelta vale da quando tocca al soldato successivo. Con “Cambia subito personaggio” ci passi adesso e il tuo uomo lo continua il gioco.",18,DM)
	L.c2=VBoxContainer.new()
	v.add_child(L.c2)
	v=_screen("keys")
	lab(v,"Comandi",54,CR,0)
	L.km=lab(v,"",19,DM,1100)
	L.kl=HBoxContainer.new()
	L.kl.add_theme_constant_override("separation",50)
	v.add_child(L.kl)
	for e in [["Sensibilità del mouse",.2,3.0,func():return Keys.sens,func(x):Keys.sens=x;Keys.save()],["Volume",0.0,1.5,func():return vol,func(x):vol=x;_save();if g: snd.master(vol*.9,.05)]]:
		r=row(v)
		lab(r,e[0],20,Color("#d9d2c2"),240)
		var s:=HSlider.new()
		s.min_value=e[1]
		s.max_value=e[2]
		s.step=.05
		s.custom_minimum_size=Vector2(260,30)
		s.value=e[3].call()
		s.value_changed.connect(e[4])
		r.add_child(s)
	r=row(v)
	btn(r,"Fatto",func():cap="";show_(kback);_legend())
	btn(r,"Ripristina i predefiniti",func():Keys.reset();L.km.text="Comandi predefiniti ripristinati.";_drawkeys())
	v=_screen("after")
	L.at=lab(v,"La trincea è presa",54,CR,0)
	L.ah=lab(v,"",19,DM)
	L.names=lab(v,"",19)
	L.tot=lab(v,"",21)
	L.af=lab(v,"",20)
	r=row(v)
	btn(r,"Di nuovo",func():brief(sid))
	btn(r,"Altro fronte",quit_)
	_marks()
	_devtext()
	_legend()
	v=_screen("load")
	lab(v,"1916",130,CR,0)
	L.ld=lab(v,"Preparo il campo di battaglia…",21)
# le ombre di contatto si accendono solo all'avvio di Godot e pesano anche da spente:
# in bassa e media si escludono con override.cfg, che vale dalla partenza successiva
func _avvio()->void:
	if test: return
	var p:=ProjectSettings.globalize_path("res://override.cfg") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("override.cfg")
	var lo:bool=QS[qn].i<2
	const T:="[rendering]\n\nlights_and_shadows/contact_shadow/enabled=false\n"
	if lo and not FileAccess.file_exists(p):
		var o:=FileAccess.open(p,FileAccess.WRITE)
		if o: o.store_string(T)
	elif not lo and FileAccess.file_exists(p) and FileAccess.get_file_as_string(p)==T:
		DirAccess.remove_absolute(p)
func _save()->void:
	_avvio()
	for e in [["q",qn],["cls",cls],["arm",arm],["vol",vol],["carri",carri],["terza",terza],["hud",hudon],["salute",salute],["meteo",meteo],["pioggia",pioggia],["acqua",acqua]]:
		Keys.cfg.set_value("gioco",e[0],e[1])
	Keys.save()
func _devtext()->void:
	for e in [[L.god,"Immortalità",god],[L.ammo,"Munizioni infinite",ammo],[L.froz,"Nemici fermi",frozen],[L.noat,"Comandante senza attese",noatt]]:
		e[0].text="%s: %s"%[e[1],"sì" if e[2] else "no"]
		e[0].set_pressed_no_signal(e[2])
	for b in ui.find_children("*","Button",true,false):
		if b.has_meta("ts"):
			b.set_pressed_no_signal(is_equal_approx(b.get_meta("ts"),tscale))
	Engine.time_scale=tscale
	Engine.max_physics_steps_per_frame=maxi(4,int(tscale*4)) # dopo un intoppo il gioco rallenta un attimo invece di balbettare per un secondo
	if g and god:
		g.pl.hp=maxf(g.pl.hp,100.0)
func _marks()->void:
	for b in ui.find_children("*","Button",true,false):
		if b.has_meta("q"):
			b.set_pressed_no_signal(b.get_meta("q")==qn)
func _legend()->void:
	var k:=Keys.key
	L.leg.text="%s %s %s %s muoviti   ·   %s corri   ·   %s salta o scavalca   ·   %s accovacciati   ·   %s sdraiati (in corsa ti tuffi)   ·   %s / %s sporgiti   ·   %s spara   ·   %s mira   ·   %s ricarica (tenuto premuto: conta i colpi)   ·   %s baionetta (di corsa: carica)   ·   %s coltello   ·   %s granata   ·   %s mitragliatrice   ·   %s fascia la ferita   ·   %s maschera antigas   ·   %s arrenditi (se sei sotto tiro)   ·   %s raccoglie armi e munizioni, usa cannoni e carri   ·   %s mostra dove sono le trincee   ·   %s carta del comandante   ·   %s artiglieria sul punto che guardi"%[k.call("fwd"),k.call("left"),k.call("back"),k.call("right"),k.call("run"),k.call("jump"),k.call("crouch"),k.call("prone"),k.call("leanl"),k.call("leanr"),k.call("fire"),k.call("aim"),k.call("reload"),k.call("melee"),k.call("knife"),k.call("nade"),k.call("use"),k.call("heal"),k.call("mask"),k.call("give"),k.call("use"),k.call("look"),k.call("map"),k.call("spot")]
func _classes()->void:
	if not Cls.arms(cur.att.kit if not cur.is_empty() else "uk").has(arm):
		arm="shotgun"
	for box in [L.c1,L.c2,L.c3]:
		for c in box.get_children():
			c.queue_free()
		var h:=row(box)
		for k in Cls.C:
			var b:=btn(h,"%s\n%s"%[Cls.C[k].n,Cls.C[k].d],func():cls=k;_pick(),true)
			b.custom_minimum_size=Vector2(212,176)
			b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			b.set_pressed_no_signal(k==cls)
		if cls=="assalto":
			h=row(box)
			for k in Cls.arms(cur.att.kit if not cur.is_empty() else "uk"):
				var b:=btn(h,"%s (%s)"%[Cls.A[k].n,Cls.A[k].m if k!="lmg" else Cls.LMG[cur.att.kit].name],func():arm=k;_pick(),true)
				b.set_pressed_no_signal(k==arm)
			lab(box,"Arma fuori epoca: arrivò al fronte solo nel %d."%Cls.A[arm].y if arm!="lmg" else "In servizio nel 1916.",18,DM)
	if not cur.is_empty():
		L.bu.text="%s. %s%s, %s, %s."%[cur.unit,Cls.weapon(cur,cls,arm).name," con baionetta" if cls=="fante" else "",cur.att.name,cur.att.knife]
const CARN:={"uk":["Mark I","15 settembre 1916"],"fr":["Schneider CA1","16 aprile 1917"],"deP":["A7V","21 marzo 1918"],"deS":["A7V","21 marzo 1918"]}
func _cartext()->void:
	L.car.text="Carri armati: %s"%("sì" if carri else "no")
	L.car.set_pressed_no_signal(carri)
	if cur.is_empty():
		return
	var a:Array=CARN[cur.att.kit]
	var b:Array=CARN[cur.def.kit]
	L.cart.text="Fuori epoca o fuori luogo: qui, quel giorno, non ce n’erano. I vostri %s combatterono per la prima volta il %s, i loro %s il %s. Nessuno dei tre portava un lanciafiamme."%[a[0],a[1],b[0],b[1]]
# la propria morte: dagli occhi del soldato o da fuori
func _terza(p:Node)->void:
	var b:=btn(p,"",func():pass,true)
	b.custom_minimum_size.x=330
	b.set_meta("terza",true)
	b.pressed.connect(func():
		terza=not terza
		_save()
		_terzatext())
	_terzatext()
# scelte della partita: scritte, salute, tempo
func _opz(p:Node)->void:
	for e in [["hud",func():hudon=not hudon],["salute",func():salute=(salute+1)%3],["meteo",func():meteo=not meteo],["pioggia",func():pioggia=(pioggia+1)%3],["acqua",func():acqua=not acqua]]:
		var f:Callable=e[1]
		var b:=btn(p,"",func():pass,true)
		b.custom_minimum_size.x=285
		b.set_meta("opz",e[0])
		b.pressed.connect(func():
			f.call()
			_save()
			_terzatext())
	_terzatext()
func _terzatext()->void:
	for b in ui.find_children("*","Button",true,false):
		if b.has_meta("opz"):
			match b.get_meta("opz"):
				"hud":
					b.text="Scritte sullo schermo: %s"%("sì" if hudon else "no")
					b.set_pressed_no_signal(hudon)
				"salute":
					b.text="Barra della salute: %s"%["quando serve","sempre","mai"][salute]
					b.set_pressed_no_signal(salute!=2)
				"meteo":
					b.text="Tempo che cambia: %s"%("sì" if meteo else "no")
					b.set_pressed_no_signal(meteo)
				"pioggia":
					b.text="Pioggia: %s"%["come quel giorno","sì","no"][pioggia]
					b.set_pressed_no_signal(pioggia!=2)
				"acqua":
					b.text="Acqua mossa: %s"%("sì" if acqua else "no")
					b.set_pressed_no_signal(acqua)
	for b in ui.find_children("*","Button",true,false):
		if b.has_meta("terza"):
			b.text="La tua morte: %s"%("vista da fuori" if terza else "dai tuoi occhi")
			b.set_pressed_no_signal(terza)
func _pick()->void:
	_save()
	_classes.call_deferred()
	if g:
		g.pl.set_class(cls,arm)
func brief(id:String)->void:
	sid=id
	for t in bgt: t.texture=load("res://res/menu_%s.webp"%World.base(id))
	cur=World.scheda(id)
	L.bh.text=cur.battle
	L.bs.text="%s, ore %d:%02d. %s."%[cur.date,cur.time[0],cur.time[1],cur.place]
	L.bt.text="\n".join(cur.brief)
	_classes()
	_cartext()
	show_("brief")
func start()->void:
	tot={}
	vr=0
	show_("load")
	await get_tree().process_frame
	await get_tree().process_frame
	await _monta(sid)
	g.zero=g.t+30
	g.gas.plan()
	snd.master(vol*.9,1.0)
	fade=0
	fadeT=1
	resume()
	if cls=="comandante": hint("Il tuo rifugio è qui accanto, con telefono e periscopio. %s apre la carta, %s guarda i pezzi che sparano, %s mostra cosa battere."%[Keys.key("map"),Keys.key("pezzo"),Keys.key("look")],12)
	elif g.rov: hint("Attaccano fra trenta secondi: prendi posto al parapetto. %s %s %s %s per muoverti, %s per accovacciarti, %s mostra dov’è la trincea da tenere."%[Keys.key("fwd"),Keys.key("left"),Keys.key("back"),Keys.key("right"),Keys.key("crouch"),Keys.key("look")],12)
	else: hint("Attendi il fischio. %s %s %s %s per muoverti, %s per correre, %s per accovacciarti, %s per sdraiarti."%[Keys.key("fwd"),Keys.key("left"),Keys.key("back"),Keys.key("right"),Keys.key("run"),Keys.key("crouch"),Keys.key("prone")],12)
# carica un campo di battaglia (quello del fronte o una delle trincee nuove) e lo prepara, senza farlo partire
func _monta(campo:String)->void:
	_drop()
	# il campo di prima deve essere sparito davvero: le sonde dei riflessi hanno venti posti in tutto
	await get_tree().process_frame
	await get_tree().process_frame
	var q:Dictionary=QS[qn]
	var vp:=get_viewport()
	vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2 if q.taa and (q.scale<1 or q.get("fsr",false)) else (Viewport.SCALING_3D_MODE_FSR if q.scale<1 else Viewport.SCALING_3D_MODE_BILINEAR)
	vp.scaling_3d_scale=q.scale
	# trame viste di taglio e ombre di lampade e scoppi: in massima piu' fini
	vp.anisotropic_filtering_level=Viewport.ANISOTROPY_8X if q.i>2 else Viewport.ANISOTROPY_4X
	vp.positional_shadow_atlas_size=4096 if q.i>2 else 2048
	# quanti punti di errore si accettano prima di usare un modello piu' leggero
	vp.mesh_lod_threshold=[3.0,2.0,1.6,1.3][q.i] if not q.get("cin",false) else 1.0
	vp.use_taa=q.taa and q.scale>=1 and not q.get("fsr",false)
	# FSR2 e' gia' nitido: meno ripasso finale
	pm.set_shader_parameter("sharp",.55 if vp.use_taa or not q.taa else .28)
	vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if not q.taa else Viewport.SCREEN_SPACE_AA_DISABLED
	g=Game.new()
	g.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(g)
	move_child(g,0)
	g.setup(campo,q.i,q,snd,self,cls,arm)
	pm.set_shader_parameter("tint",Vector3(cur.look.tint[0],cur.look.tint[1],cur.look.tint[2]))
	post.visible=true
	snd.start(cur.get("weather","")=="drizzle")
	for q2 in ["lift","gain","gam"]:
		pm.set_shader_parameter(q2,g.env.grade[q2])
	g.warm()
	var ta:=0.0
	while ta<1.6 or ta<6 and Engine.get_frames_per_second()<18:
		await get_tree().process_frame
		ta+=get_process_delta_time()
# --- fine della battaglia: la trincea si ricostruisce, poi si decide se combattere ancora da li' o chiudere
var vr:=0 # quale tracciato: 0 quello storico, 1 e 2 scavati di nuovo sullo stesso terreno
var tot:={} # somma delle battaglie di questo scenario
var buio:ColorRect
var bul:Label
var scelta:Control
var lavori:=false
func _velo(a:float,sec:float)->void:
	if buio==null:
		buio=ColorRect.new()
		buio.color=Color(0,0,0,0)
		buio.set_anchors_preset(Control.PRESET_FULL_RECT)
		buio.mouse_filter=Control.MOUSE_FILTER_IGNORE
		buio.theme=theme
		ui.add_child(buio)
		bul=lab(buio,"",24,DM,0)
		bul.set_anchors_preset(Control.PRESET_FULL_RECT)
		bul.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		bul.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	buio.visible=true
	ui.move_child(buio,-1)
	var tw:=create_tween()
	tw.tween_property(buio,"color:a",a,sec)
	await tw.finished
	if a<=0.0: buio.visible=false
func nuova()->void:
	if lavori or g==null or g.over!=1: return
	lavori=true
	var persa:bool=g.lostg
	_somma()
	snd.master(.02,1.0)
	paused=true
	g.pl.key={}
	hud.visible=false
	await _velo(1.0,1.3)
	bul.text="Si scava per tutta la notte…"
	var chi:Dictionary=g.pl.id if g.pl.alive else {}
	vr=(vr+1)%3
	await get_tree().process_frame
	await get_tree().process_frame
	await _monta(sid if vr==0 or not FileAccess.file_exists("res://data/%s_%d.world"%[World.base(sid),vr]) else "%s_%d"%[sid,vr])
	if not chi.is_empty(): g.pl.id=chi
	# finche' non si sceglie nessuno esce dalla trincea
	g.zero=g.t+1e6
	fade=1
	fadeT=1
	hud.visible=false
	_scelta(persa)
	bul.text=""
	snd.master(vol*.55,1.5)
	await _velo(0.0,1.8)
	lavori=false
func _scelta(persa:bool)->void:
	if scelta==null:
		scelta=PanelContainer.new()
		scelta.theme=theme
		var st:=StyleBoxFlat.new()
		st.bg_color=Color(.03,.028,.024,.82)
		st.set_content_margin_all(26)
		scelta.add_theme_stylebox_override("panel",st)
		scelta.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		scelta.grow_horizontal=Control.GROW_DIRECTION_BOTH
		scelta.grow_vertical=Control.GROW_DIRECTION_BEGIN
		scelta.offset_bottom=-46
		ui.add_child(scelta)
		var v:=VBoxContainer.new()
		v.add_theme_constant_override("separation",14)
		scelta.add_child(v)
		L.sct=lab(v,"",38,CR,0)
		L.scs=lab(v,"",20,DM,860)
		var r:=row(v)
		L.sc1=btn(r,"",_da_qui)
		btn(r,"Concludi lo scenario",_concludi)
	L.sct.text="La nuova trincea è pronta"
	L.scs.text="Avete arretrato e scavato una linea nuova. Il nemico si è fermato di fronte e ha fatto lo stesso." if persa else "La linea conquistata è stata scavata di nuovo e rinforzata. Più avanti il nemico si è trincerato un’altra volta."
	L.sc1.text="Inizia da qui (%s)"%Keys.key("use")
	scelta.visible=true
	ui.move_child(scelta,-1)
	if buio: ui.move_child(buio,-1)
	if not test: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func _da_qui()->void:
	if scelta==null or not scelta.visible or g==null: return
	scelta.visible=false
	g.zero=g.t+30
	g.gas.plan()
	snd.master(vol*.9,1.0)
	resume()
	g.pl.gate=.4
	who(g.pl.id,true)
	hint("Attaccano di nuovo. Hai trenta secondi." if g.rov else "Un’altra battaglia, un altro fischio. Hai trenta secondi.",8)
func _concludi()->void:
	if scelta!=null: scelta.visible=false
	_chiudi()
# somma i conti della battaglia appena finita
func _somma()->void:
	if tot.is_empty(): tot={"n":0,"vinte":0,"lost":0,"killed":0,"presi":0,"fucilati":0,"fallen":[]}
	tot.n+=1
	tot.vinte+=int(not g.lostg)
	tot.persa=g.lostg
	tot.terza=g.w.ln.has(-3)
	tot.lost+=g.lost
	tot.killed+=g.killed
	tot.presi+=g.um.presi[0]
	tot.fucilati+=g.um.fucilati[0]
	tot.fallen.append_array(g.fallen)
	tot.vivo="%s, %d anni. Vivo, per ora"%[g.pl.id.n,g.pl.id.a] if g.pl.alive else ""
func _drop()->void:
	if ocu: optic(null)
	for q in hud.get_children(): if q.get("z") is Object: q.queue_free()
	if scelta!=null: scelta.visible=false
	if g:
		g.queue_free()
		g=null
		snd.stop()
		snd.cam=null
		snd.pend.clear()
	epi.visible=false
	post.visible=false
	get_tree().paused=false
func quit_()->void:
	tscale=1.0
	Engine.time_scale=1.0
	_drop()
	hud.visible=false
	paused=true
	show_("menu")
func resume()->void:
	show_("")
	hud.visible=true
	paused=false
	get_tree().paused=false
	if not test and not epi.visible:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
func pause()->void:
	if g==null or paused:
		return
	paused=true
	get_tree().paused=true
	g.pl.key={}
	_devtext()
	_classes()
	hud.visible=false
	show_("pause")
func _hud()->void:
	hud=Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.theme=theme
	ui.add_child(hud)
	hud.visible=false
	var mk:=func(n:String,s:int,pr:int,off:Vector2,al:int)->void:
		var l:=Label.new()
		l.add_theme_font_size_override("font_size",s)
		l.add_theme_color_override("font_shadow_color",Color(0,0,0,.85))
		l.add_theme_constant_override("shadow_outline_size",6)
		l.horizontal_alignment=al
		l.set_anchors_and_offsets_preset(pr)
		l.position+=off
		l.grow_horizontal=Control.GROW_DIRECTION_BOTH if al==1 else (Control.GROW_DIRECTION_BEGIN if al==2 else Control.GROW_DIRECTION_END)
		l.grow_vertical=Control.GROW_DIRECTION_BEGIN
		hud.add_child(l)
		L[n]=l
	mk.call("ot",25,Control.PRESET_TOP_LEFT,Vector2(32,58),0)
	mk.call("os",18,Control.PRESET_TOP_LEFT,Vector2(32,86),0)
	mk.call("ck",18,Control.PRESET_BOTTOM_LEFT,Vector2(32,-28),0)
	mk.call("wn",18,Control.PRESET_BOTTOM_RIGHT,Vector2(-32,-104),2)
	mk.call("am",38,Control.PRESET_BOTTOM_RIGHT,Vector2(-32,-54),2)
	mk.call("nd",18,Control.PRESET_BOTTOM_RIGHT,Vector2(-32,-28),2)
	mk.call("id",22,Control.PRESET_CENTER_TOP,Vector2(0,110),1)
	mk.call("sub",26,Control.PRESET_CENTER_BOTTOM,Vector2(0,-170),1)
	mk.call("hint",19,Control.PRESET_CENTER_BOTTOM,Vector2(0,-90),1)
	mk.call("pr",21,Control.PRESET_CENTER,Vector2(0,110),1)
	hx=Hudx.new()
	hx.ui=self
	hx.ft=theme.default_font
	hx.set_anchors_preset(Control.PRESET_FULL_RECT)
	hx.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(hx)
	epi=ColorRect.new()
	epi.color=Color("#060505")
	epi.set_anchors_preset(Control.PRESET_FULL_RECT)
	epi.theme=theme
	ui.add_child(epi)
	epi.visible=false
	var c:=CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	epi.add_child(c)
	var v:=VBoxContainer.new()
	c.add_child(v)
	L.en=lab(v,"",50,CR,760)
	L.ed=lab(v,"",21,Color("#d9d2c2"),760)
	for q in v.get_children():
		q.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	v.add_theme_constant_override("separation",16)
	var sp:=Control.new()
	sp.custom_minimum_size.y=26
	v.add_child(sp)
	lab(v,"Chi sarà il prossimo",24,CR,0)
	L.c3=VBoxContainer.new()
	v.add_child(L.c3)
	btn(v,"Manda avanti il prossimo uomo (o premi Salta)",func():
		if g and not g.pl.alive and g.pl.dead_shown:
			g.pl._respawn())
# oculare del periscopio: campo tondo, reticolo in millesimi, dati del punto al centro
class Oculare extends Control:
	var p=null
	var ft:Font
	func _draw()->void:
		if p==null: return
		var s:=size
		var R:=s.y*.46
		var c:=s*.5
		draw_arc(c,R+s.x*.5,0,TAU,128,Color(.008,.008,.007),s.x)
		draw_arc(c,R,0,TAU,96,Color(.02,.02,.018),6,true)
		draw_arc(c,R*.985,0,TAU,96,Color(0,0,0,.35),R*.05,true)
		var ink:=Color(.03,.03,.025,.9)
		var fov:float=deg_to_rad(p.g.cam.fov)
		var mil:=s.y/(fov*1000.0) # pixel per millesimo
		draw_line(c-Vector2(R*.9,0),c-Vector2(8,0),ink,1.4,true)
		draw_line(c+Vector2(8,0),c+Vector2(R*.9,0),ink,1.4,true)
		draw_line(c-Vector2(0,R*.9),c-Vector2(0,8),ink,1.4,true)
		draw_line(c+Vector2(0,8),c+Vector2(0,R*.9),ink,1.4,true)
		for i in range(-10,11):
			if i==0: continue
			var x:=i*5*mil
			if absf(x)>R*.88: continue
			var l:=10.0 if i%2==0 else 5.0
			draw_line(c+Vector2(x,-l),c+Vector2(x,l),ink,1.4,true)
			draw_line(c+Vector2(-l,x),c+Vector2(l,x),ink,1.4,true)
			if i%2==0: draw_string(ft,c+Vector2(x-9,26),str(absi(i*5)),HORIZONTAL_ALIGNMENT_LEFT,-1,13,ink)
		var g=p.g
		var o:Vector3=g.cam.global_position
		var d:Vector3=-g.cam.global_basis.z
		var q:float=g.w.ground_ray(o,d,420)
		var cr:=Color("#e9e1cd")
		var t:Dictionary=Cmd.T[g.cm.sel]
		var x0:=c.x+R+34
		draw_string(ft,Vector2(x0,c.y-70),"%s"%t.n,HORIZONTAL_ALIGNMENT_LEFT,s.x-x0-10,19,cr)
		draw_string(ft,Vector2(x0,c.y-46),"colpi rimasti alla batteria: %d"%g.cm.left(0,g.cm.sel),HORIZONTAL_ALIGNMENT_LEFT,s.x-x0-10,15,Color("#a0967f"))
		draw_string(ft,Vector2(x0,c.y-14),"distanza %s"%("—" if q<0 else "%d m"%roundi(q)),HORIZONTAL_ALIGNMENT_LEFT,-1,17,cr)
		if q>0: draw_string(ft,Vector2(x0,c.y+10),"quadrato %s"%Cmd._grid(o.x+d.x*q,o.z+d.z*q),HORIZONTAL_ALIGNMENT_LEFT,-1,17,cr)
		if g.cm.wait[0]>0 and not g.ui.noatt: draw_string(ft,Vector2(x0,c.y+40),"linea occupata: %d s"%ceili(g.cm.wait[0]),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#d8663a"))
var ocu:Oculare=null
func optic(p)->void:
	if ocu==null:
		ocu=Oculare.new()
		ocu.set_anchors_preset(Control.PRESET_FULL_RECT)
		ocu.mouse_filter=Control.MOUSE_FILTER_IGNORE
		ocu.ft=theme.default_font
		hud.add_child(ocu)
		hud.move_child(ocu,0)
	ocu.p=p
	ocu.visible=p!=null
	if p!=null: ocu.queue_redraw()
# --- chiamate dal gioco
func sub(t:String,big:=false)->void:
	L.sub.text=t
	L.sub.add_theme_font_size_override("font_size",42 if big else 25)
	subT=3.5 if big else 2.4
func hint(t:String,s:float)->void:
	L.hint.text=t
	hintT=s
func go()->void:
	hint("Su, oltre il parapetto. %s per arrampicarti."%Keys.key("jump"),9)
func dying()->void:
	fadeT=0
func alive()->void:
	epi.visible=false
	if not test:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	fade=0
	fadeT=1
func who(p:Dictionary,first:bool)->void:
	L.id.text="%s, %d anni, %s. %s."%[p.n,p.a,p.m,p.c]
	idT=7
	if not first:
		hint("Tocca a te. Seconda ondata, terza, quarta: non fa differenza.",5)
func epitaph(p:Dictionary)->void:
	epi.visible=true
	_classes()
	if not test:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	L.en.text=p.n
	L.ed.text="%d anni, %s, di %s. %s alle %s, a %d metri dalla trincea nemica."%[p.a,p.m,p.c,p.get("how","Ucciso"),p.t,maxi(0,roundi(g.pl.z-g.w.tc(g.pl.x,-1)))]
func clock()->String:
	var s:float=cur.time[0]*3600+cur.time[1]*60+g.t-g.zero
	return "%02d:%02d"%[int(s/3600),int(s/60)%60]
# se il contrattacco riesce: che cosa accadde davvero
const LOST:={"somme_uk":"Qui i tedeschi hanno ripreso tutto. Andò così anche nella realtà: la sera del 1° luglio l’Ulster, senza munizioni e con i fianchi scoperti, dovette lasciare la Schwaben Redoubt.",
"somme_de":"Qui i britannici hanno ripreso tutto. Nella realtà la ridotta tornò tedesca quella notte e resistette fino a ottobre.",
"verdun_de":"Qui i cacciatori hanno ripreso tutto. Nella realtà gli uomini di Driant contrattaccarono e ripresero qualche posto, ma il bosco cadde il giorno dopo.",
"verdun_fr":"Qui i tedeschi hanno ripreso tutto. Nella realtà, attorno a Douaumont, i loro contrattacchi dei giorni seguenti furono respinti e il forte rimase francese."}
func _presi()->String:
	var t:=""
	if tot.presi>0: t+="Prigionieri fatti: %d. "%tot.presi
	if tot.fucilati>0: t+="Uccisi dopo che si erano arresi: %d."%tot.fucilati
	return t
func end()->void:
	_somma()
	_chiudi()
func _chiudi()->void:
	paused=true
	get_tree().paused=true
	hud.visible=false
	L.ah.text="%s, %s"%[cur.battle,cur.date]
	L.at.text="La trincea è perduta" if tot.persa else ("Tre linee prese" if tot.terza else "Due linee prese e tenute")
	if tot.n>1: L.ah.text+=". Battaglie combattute: %d, vinte: %d"%[tot.n,tot.vinte]
	var t:=[]
	for f in tot.fallen.slice(-14):
		t.append("%s, %d anni. %s alle %s"%[f.n,f.a,f.get("how","Ucciso"),f.t])
	if tot.vivo!="": t.append(tot.vivo)
	L.names.text="\n".join(t)
	L.tot.text="Attorno a te, in questi pochi metri: %d caduti fra i tuoi, %d fra i loro. %s"%[tot.lost,tot.killed,_presi()]
	L.af.text="\n".join(cur.after) if not tot.persa else cur.get("persa",LOST.get(cur.id,""))
	show_("after")
	snd.master(.12,1)
# --- comandi
func _keys(from:String)->void:
	kback=from
	cap=""
	L.km.text="Scegli un comando, poi premi il tasto o il pulsante del mouse che preferisci."
	_drawkeys()
	show_("keys")
func _drawkeys()->void:
	for c in L.kl.get_children():
		c.queue_free()
	for gr in Keys.ACT:
		var v:=VBoxContainer.new()
		L.kl.add_child(v)
		lab(v,gr[0],24,CR,0)
		for a in gr[1]:
			var h:=row(v)
			lab(h,a[1],18,Color("#d9d2c2"),215)
			var b:=btn(h,"Premi un tasto…" if cap==a[0] else Keys.key(a[0]),func():cap=a[0];L.km.text="Premi il nuovo tasto per \"%s\". Esc per annullare."%a[1];_drawkeys.call_deferred())
			b.custom_minimum_size.x=170
			b.add_theme_font_size_override("font_size",17)
func _input(e:InputEvent)->void:
	if cap!="" and (e is InputEventKey or e is InputEventMouseButton) and e.is_pressed():
		get_viewport().set_input_as_handled()
		var i:=cap
		cap=""
		if e is InputEventKey and e.keycode==KEY_ESCAPE:
			L.km.text="Nessuna modifica."
		else:
			var c:=Keys.code(e)
			var o:=Keys.bind(i,c)
			L.km.text="%s era già usato: ora \"%s\" è su %s."%[Keys.cname(c),Keys.label(o),Keys.key(o)] if o!="" else "\"%s\" è su %s."%[Keys.label(i),Keys.cname(c)]
		_drawkeys.call_deferred()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE and g:
		if paused and scr.pause.visible:
			resume()
		elif not paused:
			pause()
		return
	if scelta!=null and scelta.visible and not lavori and e.is_pressed() and not e.is_echo() and Keys.action(Keys.code(e))=="use" and Keys.map.use!="M1":
		_da_qui()
		return
	if g==null or paused:
		return
	if g.over==1 and g.ot>2.5 and e.is_pressed() and Keys.action(Keys.code(e))=="use":
		nuova()
		return
	if e is InputEventMouseMotion and (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or test):
		var p:=g.pl
		if p.sheet!=null:
			p.sheet.move(e.relative*Keys.sens)
			return
		var k:=.0021*(1-.45*p.ads)*Keys.sens*(.7 if p.mg!=null and not p.guarda else 1.0)*(.38 if p.szoom and p.peri==null else 1.0)*(.22 if p.chg>0 else 1.0)*((.10 if p.szoom else .2) if p.peri!=null and not p.guarda else 1.0)
		var d:Vector2=e.relative*k
		p.yaw-=d.x
		p.dyaw+=d.x
		p.pitch=clampf(p.pitch-d.y,-1.45,1.45)
		p.dpit-=d.y
		return
	if e is InputEventKey and e.echo:
		return
	if e is InputEventMouseButton and g.pl.sheet!=null and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if e.pressed: g.pl.sheet.zoom(1.0 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1.0)
		return
	if e is InputEventKey and e.pressed and g.pl.sheet!=null and e.keycode in [KEY_1,KEY_2,KEY_3]:
		g.cm.sel=e.keycode-KEY_1
		return
	var a:=Keys.action(Keys.code(e))
	if a=="":
		return
	if a=="hud":
		if e.is_pressed():
			hudon=not hudon
			_save()
			_terzatext()
			sub("Scritte sullo schermo: %s"%("sì" if hudon else "no"))
		return
	# chi e' morto o sta entrando in scena non accumula comandi
	if not g.pl.alive:
		if e.is_pressed():
			g.pl.input(a)
		return
	g.pl.key[a]=e.is_pressed()
	if e.is_pressed():
		if a=="fire" and g.pl.gate<=0:
			g.pl.clickq=true
	if e.is_pressed():
		g.pl.input(a)
	elif a=="nade":
		g.pl.held=false
	elif a in ["reload","use"]:
		g.pl.input_up(a)
func _notification(n:int)->void:
	if n==NOTIFICATION_APPLICATION_FOCUS_OUT and g and not paused and not test:
		pause()
func _process(dt:float)->void:
	if g==null:
		return
	var p:=g.pl
	fade=lerpf(fade,fadeT,minf(1,dt*1.8))
	# da fuori la scena resta pulita: niente sangue sugli occhi
	var fu:=.22 if p.outside() else 1.0
	for e in [["hurt",smoothstep(75,10,p.hp)*.85 if p.alive else (.42+.5*pow(p.dy.t/p.dy.max,2) if p.dy!=null else minf(1,.7+p.deadT*.1))*fu],["shock",p.shock*fu],["supp",p.supp],["dirt",p.dirt if fu==1.0 else 0.0],["lens",p.lens if fu==1.0 else 0.0],["seed",randf()],["heat",1.0 if p.burn>0 else 0.0],["mask",p.maskT],["gas",clampf(p.gasd*.42+(p.gasc*.35 if not p.mask else 0.0),0,1) if p.alive or p.dy!=null else 0.0],["fade",fade if p.alive else maxf(fade,1-maxf(0,p.deadT-2.6)/1.8)]]:
		pm.set_shader_parameter(e[0],e[1])
		if e[0] in ["shock","supp","gas"] and e[1]>.03: calma=0.0
	if p.lens>.002 or p.dirt>.052: calma=0.0 # lo sporco di fondo, .05, non disegna niente
	calma+=dt
	var sh:Shader=schermo[1 if calma>1.0 else 0]
	if pm.shader!=sh: pm.shader=sh
	# pioggia e neve sull'immagine finale: solo all'aperto e con gli occhi del soldato
	var ap:=1.0-clampf(g.env["in"]*3.0,0,1)
	pm.set_shader_parameter("piova",g.mt.v.p*ap)
	pm.set_shader_parameter("neve",g.mt.v.v*ap)
	pm.set_shader_parameter("vento",g.mt.v.w)
	var cr3:Vector3=g.cam.rotation
	pm.set_shader_parameter("testa",Vector2(-cr3.y*1.1,-cr3.x*1.1))
	var fc:=Color(cur.look.fog)
	var lu:=clampf(float(g.mt.v.b)*(.98 if g.mt.v.v>.05 else .80),.35,1.0)
	pm.set_shader_parameter("tprec",Vector3(fc.r,fc.g,fc.b).lerp(Vector3.ONE,.35 if g.mt.v.v<.05 else .75)*lu)
	if paused:
		return
	var h:=p.hud()
	L.am.text=h[0]+(" "+h[1] if h[1]!="" else "")
	L.wn.text=h[2]
	L.nd.text="granate %d"%p.nades_+(", maschera indosso" if p.mask else "")
	L.ck.text=clock()
	L.ot.text=g.obj[0]
	L.os.text=g.obj[1]
	L.pr.text=p.prompt.replace("% per",Keys.key("use")+" per") if p.prompt!=null else ""
	for k in ["am","wn","nd","ck"]:
		L[k].visible=hudon and p.alive and p.peri==null and not p.guarda and p.sheet==null and not (p.bt!=null and p.bt.sit and k!="ck")
	for k in ["ot","os","id","hint"]: L[k].visible=hudon
	# la carta e la batteria hanno le loro scritte
	for k in ["ot","os"]: L[k].visible=hudon and p.sheet==null and not (p.guarda and p.oss.seg!=null)
	L.pr.visible=p.sheet==null and not p.guarda
	if g.over==1 and g.ot>2.5:
		L.pr.text="%s per ricostruire la trincea"%Keys.key("use")
		L.pr.visible=true
	if p.guarda: L.id.visible=false
	if ocu and ocu.visible and (p.peri==null or p.guarda or not p.alive): optic(null)
	subT-=dt
	hintT-=dt
	idT-=dt
	for e in [["sub",subT],["hint",hintT],["id",idT if p.alive else 0.0]]:
		L[e[0]].modulate.a=clampf(e[1]*2.5,0,1)
	if p.alive and p.band<=0 and hintT<0 and (p.hp<55 and p.bleed>0 or p.leg_+p.arm_>0):
		hint(("Stai perdendo sangue. " if p.bleed>0 and p.hp<55 else ("La gamba cede. " if p.leg_>0 else "Il braccio trema. "))+("%s per fasciarti, fasce: %d."%[Keys.key("heal"),p.fasce] if p.fasce>0 else "Fasce finite: serve l’infermeria."),2)
