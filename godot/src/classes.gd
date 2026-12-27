class_name Cls
const C:={"fante":{"n":"Fanteria","d":"Fucile a ripetizione e baionetta. Preciso da lontano.","nades":3,"v":1.0},"assalto":{"n":"Assaltatore","d":"Arma automatica o a pompa, sei granate. Fatto per i camminamenti.","nades":6,"v":1.06},"fiamme":{"n":"Lanciafiamme","d":"Getto fino a 20 metri per 20 secondi in tutto. Lento, e il serbatoio può incendiarsi.","nades":1,"v":.86},"medico":{"n":"Medico","d":"Pistola e bende. Tieni premuto il tasto Usa accanto a un ferito per rimetterlo in piedi.","nades":1,"v":1.05},"comandante":{"n":"Comandante","d":"Pistola e telefono da campo. Chiede tiri d’artiglieria sulla carta. Due al massimo per fazione.","nades":1,"v":1.05},"artigliere":{"n":"Artigliere","d":"Dietro il fronte, al pezzo. Scegli il proietto, punti con gli strumenti e spari sugli ordini di comandante e fanti. Uno per fazione.","nades":0,"v":1.0}}
const A:={"shotgun":{"n":"Fucile a pompa","m":"Winchester M1897","y":1917},"smg":{"n":"Mitraglietta","m":"MP 18/I","y":1918},"lmg":{"n":"Fucile mitragliatore","m":"","y":1916}}
const LMG:={"uk":{"id":"lmg","mdl":"lewis","name":"Lewis","mag":47,"pool":141,"cd":.115,"rel":4.2,"sp":.040,"spA":.0068,"kick":.42,"lh":-.42,"ry":.0,"ly":-.012,"sy":.098,"fy":.098,"mz":-.93},"fr":{"id":"lmg","mdl":"chauchat","name":"Chauchat CSRG 1915","mag":20,"pool":140,"cd":.245,"rel":3.8,"sp":.044,"spA":.0095,"kick":.62,"lh":-.30,"ry":.0,"ly":-.02,"sy":.0480,"fy":.0409,"rz":.062,"mz":-.76}}
const PST:={"uk":{"mdl":"webley","name":"Webley Mk VI","mag":6,"pool":36,"cd":.42,"rel":3.4,"kick":.9,"sy":.108,"fy":.100,"mz":-.27},"fr":{"mdl":"ruby","name":"Pistola Ruby","mag":9,"pool":45,"cd":.24,"rel":2.2,"kick":.55,"sy":.076,"fy":.074,"mz":-.13},"de":{"mdl":"luger","name":"P08","mag":8,"pool":40,"cd":.22,"rel":2.0,"kick":.6,"sy":.082,"fy":.078,"mz":-.18}}
# il fucile mitragliatore esiste solo per chi lo aveva nel 1916
static func arms(kit:String)->Array:
	return ["shotgun","smg","lmg"] if LMG.has(kit) else ["shotgun","smg"]
# nome e classe di un'arma raccolta da terra
static func gname(sc:Dictionary,n:String)->String:
	var k:String=sc.att.kit
	for e in [["lewis","Lewis"],["chauchat","Chauchat"],["mp18","MP 18"],["m1897","Winchester M1897"],["webley","Webley Mk VI"],["ruby","Pistola Ruby"],["luger","P08"],["smle","Lee-Enfield"],["g98","Gewehr 98"],["lebel","Lebel"],["lance","Lanciafiamme"]]:
		if n==e[0]:
			return e[1]
	return n
# arma raccolta da terra, anche se e' quella del nemico
const RIF:={"smle":["Lee-Enfield SMLE Mk III",10,120,1.05,.82],"g98":["Gewehr 98",5,88,1.35,.95],"lebel":["Lebel Mle 1886 M93",8,88,1.35,.97]}
static func pickup(sc:Dictionary,n:String)->Dictionary:
	var k:String=sc.att.kit
	if RIF.has(n):
		var e:Array=RIF[n]
		return {"id":"rifle","gun":n,"mdl":n,"name":e[0],"mag":e[1],"pool":e[2],"cd":e[3],"auto":false,"cyc":true,"rel":0.0,"one":0.0,"sp":.022,"spA":.0012,"snd":"rifle","kick":1.0,"bay":true,"fuel":0.0,"lh":-.36,"ry":{"g98":.012,"smle":0.0,"lebel":.010}[n],"ly":{"g98":.012,"smle":.002,"lebel":.002}[n],"sy":{"g98":.0673,"smle":.058,"lebel":.0440}[n],"fy":{"g98":.0513,"smle":.0587,"lebel":.0350}[n],"mz":-e[4]}
	if n=="mp18":
		return weapon(sc,"assalto","smg")
	if n=="m1897":
		return weapon(sc,"assalto","shotgun")
	for q in ["uk","fr"]:
		if LMG.has(q) and LMG[q].mdl==n:
			var p:Dictionary=LMG[q].duplicate()
			p.merge({"auto":true,"cyc":false,"one":0.0,"snd":"mg","bay":false,"fuel":0.0,"pw":1.0})
			return p
	for q in ["uk","fr","de"]:
		if PST[q].mdl==n:
			var p:Dictionary=PST[q].duplicate()
			p.merge({"id":"pistol","auto":false,"cyc":false,"one":0.0,"sp":.030,"spA":.0085,"snd":"smg","bay":false,"fuel":0.0,"lh":-.05,"ry":0.0,"ly":0.0,"pw":.6})
			return p
	return {}
static func from_gun(sc:Dictionary,n:String)->Dictionary:
	var k:String=sc.att.kit
	if n==sc.att.gun:
		return {"cls":"fante","arm":"shotgun"}
	if n=="mp18":
		return {"cls":"assalto","arm":"smg"}
	if n=="m1897":
		return {"cls":"assalto","arm":"shotgun"}
	if LMG.has(k) and n==LMG[k].mdl:
		return {"cls":"assalto","arm":"lmg"}
	if n in ["webley","ruby","luger"]:
		return {"cls":"medico","arm":"shotgun"}
	return {}
static func weapon(sc:Dictionary,cls:String,arm:String)->Dictionary:
	var a:Dictionary=sc.att
	var k:String=a.kit
	if cls=="fiamme":
		return {"id":"flame","mdl":"lance","name":"Kleinflammenwerfer" if k.begins_with("de") else ("Lanciafiamme Schilt" if k=="fr" else "Lanciafiamme portatile"),"mag":0,"pool":0,"cd":.1,"auto":false,"cyc":false,"rel":0.0,"one":0.0,"sp":0.0,"spA":0.0,"snd":"","kick":.1,"bay":false,"fuel":20.0,"lh":-.37,"ry":.03,"ly":0.0,"sy":.075,"fy":.075,"mz":-.87}
	if cls in ["medico","comandante","artigliere"]:
		var p:Dictionary=PST["de" if k.begins_with("de") else k].duplicate()
		p.merge({"id":"pistol","auto":false,"cyc":false,"one":0.0,"sp":.030,"spA":.0085,"snd":"smg","bay":false,"fuel":0.0,"lh":-.05,"ry":0.0,"ly":0.0,"pw":.6})
		return p
	if cls=="assalto" and arm=="lmg" and LMG.has(k):
		var p:Dictionary=LMG[k].duplicate()
		p.merge({"auto":true,"cyc":false,"one":0.0,"snd":"mg","bay":false,"fuel":0.0,"pw":1.0})
		return p
	if cls=="assalto":
		return {"id":"smg","mdl":"mp18","name":"MP 18/I","mag":32,"pool":192,"cd":.133,"auto":true,"cyc":false,"rel":3.2,"one":0.0,"sp":.030,"spA":.0075,"snd":"smg","kick":.34,"bay":false,"fuel":0.0,"lh":-.27,"ry":-.013,"ly":0.0,"sy":.047,"fy":.045,"mz":-.54} if arm=="smg" else {"id":"shotgun","mdl":"m1897","name":"Winchester M1897","mag":6,"pool":48,"cd":.74,"auto":false,"cyc":true,"rel":0.0,"one":.55,"sp":.034,"spA":.029,"snd":"buck","kick":1.7,"bay":true,"fuel":0.0,"lh":-.40,"ry":.008,"ly":-.010,"sy":.040,"fy":.030,"mz":-.70}
	var g:String=a.gun
	return {"id":"rifle","gun":g,"mdl":g,"name":a.rifle,"mag":a.mag,"pool":120 if g=="smle" else 88,"cd":1.05 if g=="smle" else 1.35,"auto":false,"cyc":true,"rel":0.0,"one":0.0,"sp":.022,"spA":.0012,"snd":"rifle","kick":1.0,"bay":true,"fuel":0.0,"lh":-.36,"ry":{"g98":.012,"smle":0.0,"lebel":.010}[g],"ly":{"g98":.012,"smle":.002,"lebel":.002}[g],"sy":{"g98":.0673,"smle":.058,"lebel":.0440}[g],"fy":{"g98":.0513,"smle":.0587,"lebel":.0350}[g],"mz":{"g98":-.95,"smle":-.82,"lebel":-.97}[g]}
