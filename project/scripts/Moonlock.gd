class_name Moonlock extends Control
## The door in the cellar. Three moons go round the place where you stand, and one small lamp shines on all of them.
## A moon opposite the lamp is full, a moon beside it is dark. The outer moon is red and does not turn, whoever pulls at it:
## the only way to change its face is to move the light. After that, the second ring pulls the third.
signal done(ok)
const GOAL := [1,4,6]
const READ := ["stone_1","stone_4","stone_6"]
const STEP := TAU/8.0
const RUST := Color(.92,.26,.20)
var m := [3.0*STEP,1.0*STEP,2.0*STEP]     # where each moon stands
var sun := 6.0*STEP
var vis := [0.0,0.0,0.0]
var vsun := 0.0
var drag := -1                            # 0..2 a ring, 3 the lamp
var la := 0.0
var c := Vector2.ZERO
var R := [330.0,235.0,140.0]
var LR := 430.0
var k_ := 1.0
var solved := false
var sol := 0.0
var a := 0.0
var gl := [0.0,0.0,0.0]
var was := [false,false,false]
var acc := 0.0
var jam := 0.0                            # the red ring shakes when somebody pulls at it
var moved := false                        # the lamp has been touched
var br := 0.0
var word := ""
var word_t := 0.0
var help: Pz.Help
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for i in 3:
		vis[i] = m[i]
	vsun = sun
	var b := UI.Btn.new("Leave","",32)
	b.size = Vector2(190,72)
	add_child(b)
	b.position = Vector2(G.main.hud.sf.x+10,G.main.hud.sf.y+10)
	b.tapped.connect(func(): if not solved: done.emit(false))
	help = Pz.Help.new([func(): br = 1.0,
		func(): speak("The red one never moves." if not right(0) else "The second ring takes the third one with it."),
		func(): speak("Move the lamp." if not right(0) else "The second ring first. Then the small one.")],[24.0,50.0,80.0])
	if G.bot:
		(func(): await get_tree().create_timer(.3).timeout; solve()).call()
func solve() -> void:
	## for the test players
	sun = m[0]-GOAL[0]*STEP
	for i in [1,2]:
		m[i] = sun+GOAL[i]*STEP
	check()
func speak(s: String) -> void:
	word = s
	word_t = 7.0
	Snd.play("whisper_0",-6,.9)
func known(i: int) -> bool:
	return G.flag("read_"+READ[i])
func face(i: int) -> float:
	## 0 dark, 4 full: how the moon looks from the middle
	return fposmod((m[i]-sun)/STEP,8.0)
func right(i: int) -> bool:
	return known(i) and posmod(roundi((m[i]-sun)/STEP),8) == GOAL[i]
func pt(ang: float, r: float) -> Vector2:
	return c+Vector2.from_angle(ang-PI/2)*r
func back() -> void:
	if not solved:
		done.emit(false)
func _gui_input(e: InputEvent) -> void:
	if solved:
		return
	if e is InputEventMouseButton:
		if e.pressed:
			var d: float = e.position.distance_to(c)
			drag = -1
			if e.position.distance_to(pt(vsun,LR)) < 96*k_:
				drag = 3
				moved = true
				br = 0.0
				Snd.play("lamp",-9,1.2)
			else:
				for i in 3:
					if absf(d-R[i]) < 50*k_:
						drag = i
				if drag < 0 and absf(d-LR) < 60*k_:
					drag = 3
					moved = true
			la = (e.position-c).angle()
			acc = 0
			if drag == 0:
				stuck()
			elif drag > 0:
				FX.buzz(8,.25)
		elif drag >= 0:
			for i in [1,2]:
				m[i] = roundf(m[i]/STEP)*STEP
			sun = roundf(sun/STEP)*STEP
			if drag != 0:
				Snd.play("lever",-11,1.4)
			drag = -1
			tick()
			check()
	elif e is InputEventMouseMotion and drag >= 0:
		var n: float = (e.position-c).angle()
		var d := wrapf(n-la,-PI,PI)
		la = n
		acc += absf(d)
		match drag:
			0:
				if acc > .20:
					acc = 0
					stuck()
				return
			1:
				m[1] += d
				m[2] += d
			2:
				m[2] += d
			3:
				sun += d
		if acc > STEP*.5:
			acc = 0
			Snd.play("ring_turn",-9,1.3-drag*.12)
			FX.buzz(9,.3)
func stuck() -> void:
	jam = 1.0
	Snd.play("hit_stone_%d" % (randi()%3),-9,.6)
	FX.buzz(30,.6)
	if not moved:
		br = maxf(br,.7)
func tick() -> void:
	## every moon that comes right says its note
	for i in 3:
		var r := right(i)
		if r and not was[i]:
			Snd.play("mbox_%d" % [4,5,3][i],-2,1.0,0.0)
			FX.buzz(26,.5)
			help.step()
		was[i] = r
func check() -> void:
	for i in 3:
		if not right(i):
			return
	solved = true
	Snd.play("jingle_item",-2)
	FX.buzz(90,.8)
	await get_tree().create_timer(.4 if G.bot else 1.9).timeout
	done.emit(true)
func _process(dt: float) -> void:
	a = minf(1,a+dt*3)
	k_ = minf(minf(size.y/1080.0,size.x/1700.0),1.25)
	c = Vector2(size.x*.46,size.y*.52)
	R = [330.0*k_,232.0*k_,134.0*k_]
	LR = 436.0*k_
	jam = maxf(0.0,jam-dt*3.2)
	br = maxf(0.0,br-dt*.02) if moved else br
	word_t = maxf(0.0,word_t-dt)
	for i in 3:
		vis[i] = lerpf(vis[i],m[i],1.0-exp(-dt*20))
		gl[i] = lerpf(gl[i],1.0 if right(i) and drag < 0 else 0.0,1.0-exp(-dt*6))
	vsun = lerpf(vsun,sun,1.0-exp(-dt*20))
	if solved:
		sol = minf(1,sol+dt*.8)
	elif drag < 0:
		help.run(dt)
	queue_redraw()
static func disc(ci: CanvasItem, o: Vector2, r: float, ph: float, col: Color) -> void:
	## a moon with any face between new (0) and full (4), lit from the right while it grows
	ph = fposmod(ph,8.0)
	UI.dot(ci,o,r*2.1,Color(col.r,col.g,col.b,col.a*.22*(1.0-absf(ph-4.0)/4.0)))
	ci.draw_circle(o,r,Color(.035,.040,.066,col.a),true,-1,true)
	ci.draw_arc(o,r,0,TAU,44,Color(col.r,col.g,col.b,col.a*.45),1.6,true)
	if ph < .06 or ph > 7.94:
		return
	var k := cos(ph/8.0*TAU)
	var s := 1.0 if ph < 4.0 else -1.0
	var P := PackedVector2Array()
	for i in 25:
		var q := -PI/2+PI*i/24.0
		P.append(o+Vector2(s*cos(q)*r,sin(q)*r))
	for i in range(1,24):
		var q := PI/2-PI*i/24.0
		P.append(o+Vector2(s*k*cos(q)*r,sin(q)*r))
	UI.poly(ci,P,col)
	for q in [[-.25,-.3,.18],[.3,.1,.13],[-.05,.42,.16],[.35,-.45,.09]]:   # the seas, only where there is light
		var p := Vector2(q[0],q[1])
		var edge: float = s*k*sqrt(maxf(0.0,1.0-p.y*p.y))
		if (p.x-edge)*s > q[2]*.6:
			ci.draw_circle(o+p*r,q[2]*r,Color(0,0,0,.16*col.a),true,-1,true)
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(.006,.008,.018,.92*a))
	var S := Color(.82,.85,.95,a)
	var L := pt(vsun,LR)
	# the dial, and the light that falls across it
	UI.dot(self,c,LR*1.5,Color(.10,.13,.24,.55*a))
	draw_circle(c,R[0]+52*k_,Color(.040,.046,.074,a),true,-1,true)
	var ax := (c-L).normalized()
	var sd := ax.orthogonal()
	for q in [[.98,.10],[.62,.12],[.30,.12]]:
		var far: float = LR+R[0]+44*k_
		draw_polygon(PackedVector2Array([L,L+ax*far+sd*far*.46*q[0],L+ax*far-sd*far*.46*q[0]]),PackedColorArray([Color(1,.74,.42,q[1]*2.4*a),Color(1,.66,.36,.0),Color(1,.66,.36,.0)]))
	for i in 3:
		var w := 86.0*k_
		var sh: float = sin(FX.t*70.0)*.010*jam if i == 0 else 0.0
		var hot := 1.0 if drag == i else 0.0
		draw_arc(c,R[i],0,TAU,120,Color(.13,.075,.075,a*.8) if i == 0 else Color(.10,.12,.19,a*.8).lerp(Color(.17,.21,.34,a),hot),w,true)
		draw_arc(c,R[i]+w/2,0,TAU,120,Color(S.r,S.g,S.b,a*.30),2,true)
		draw_arc(c,R[i]-w/2,0,TAU,120,Color(S.r,S.g,S.b,a*.18),1.4,true)
		for q in 8:
			var an: float = q*STEP
			draw_circle(pt(an,R[i]-w*.40),2.4*k_,Color(S.r,S.g,S.b,a*.35),true,-1,true)
		if i == 0:   # rust has grown over this ring
			for q in 26:
				var an := q*TAU/26.0+sin(q*5.3)*.1
				draw_line(pt(an+sh,R[0]-w*(.44-.2*absf(sin(q*2.1)))),pt(an+.03+sh,R[0]+w*(.30+.16*sin(q*3.7))),Color(.42,.14,.10,a*(.28+.5*jam)),(2.0+2.0*absf(sin(q*1.9)))*k_,true)
		# scratches: which painting this ring belongs to
		for q in i+1:
			var an: float = vis[i]+.30+q*.07+sh
			draw_line(pt(an,R[i]-20*k_),pt(an+.02,R[i]+20*k_),Color(.86,.80,.78,a*.85),3.0*k_,true)
		var p := pt(vis[i]+sh,R[i])
		var on: float = gl[i]
		if known(i):
			disc(self,p,(36.0+3.0*on)*k_,fposmod((vis[i]-vsun)/STEP,8.0),(RUST if i == 0 else Color(.74,.82,1.0)).lerp(Color(1,.97,.92),on*.7)*Color(1,1,1,a))
			if on > .05:
				UI.dot(self,p,92*k_,Color(.70,.85,1,on*a*.35))
		else:
			draw_circle(p,36*k_,Color(.016,.018,.030,a),true,-1,true)
			draw_arc(p,36*k_,0,TAU,40,Color(.5,.52,.62,a*.35),1.5,true)
	# whoever stands in the middle is looking out
	var bl := clampf(absf(sin(FX.t*.45))*9.0,.12,1.0)
	draw_circle(c,58*k_,Color(.010,.012,.022,a),true,-1,true)
	var eye := PackedVector2Array()
	for i in 21:
		var u := i/20.0
		eye.append(c+Vector2(lerpf(-34,34,u),-17*sin(u*PI)*bl)*k_)
	for i in range(1,20):
		var u := 1.0-i/20.0
		eye.append(c+Vector2(lerpf(-34,34,u),17*sin(u*PI)*bl)*k_)
	UI.poly(self,eye,Color(.80,.87,1.0,a*.85))
	draw_circle(c+(L-c).normalized()*6*k_,9*k_*bl,Color(.01,.012,.03,a),true,-1,true)
	# the lamp
	var fl := 1.0+.05*sin(FX.t*11.0)+.03*sin(FX.t*23.0)
	var pu := br*(.5+.5*sin(FX.t*3.4))
	UI.dot(self,L,(150.0+90.0*pu)*k_*fl,Color(1,.62,.30,(.42+.35*pu)*a))
	UI.dot(self,L,74*k_*fl,Color(1,.82,.55,.75*a))
	UI.icon(self,"lantern",L,40*k_,Color(1,.93,.82,a))
	if sol > 0:
		UI.dot(self,c,(120+sol*1500)*k_,Color(.7,.85,1,(1-sol)*.6*a))
	# the paintings, as she remembers them
	var ox: float = minf(size.x-G.main.hud.sf.z-150*k_,c.x+LR+330*k_)
	for i in 3:
		var p := Vector2(ox,c.y+(i-1)*250*k_)
		var kn := known(i)
		var tex := FX.tex("portrait_moon_%d" % (i+1))
		var ts := tex.get_size()
		var h := 196.0*k_
		var r := Rect2(p-Vector2(h*ts.x/ts.y,h)*.5,Vector2(h*ts.x/ts.y,h))
		UI.dot(self,p,h*.95,Color(.60,.76,1.0,gl[i]*.55*a))
		draw_texture_rect(tex,r,false,Color(1,1,1,a).lerp(Color(1.25,1.25,1.3,a),gl[i]) if kn else Color(.05,.055,.08,a))
		for q in i+1:
			var x := r.position.x-34*k_-q*15*k_
			draw_line(Vector2(x,p.y-20*k_),Vector2(x+4*k_,p.y+20*k_),Color(.86,.80,.78,a*(.95 if kn else .5)),3.4*k_,true)
	if word_t > 0:
		var u := minf(1.0,word_t)*smoothstep(7.0,6.0,word_t)
		UI.txtc(self,UI.fi,Vector2(c.x,size.y-G.main.hud.sf.w-26),word,44,Color(.84,.90,1.0,u*a),10)
