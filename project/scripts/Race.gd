class_name Race extends Node2D
## The old mill race, between the cellar and the crypt: a gangway of wet boards over black water.
## The first boards only creak. Then somebody knocks from below, three times, and the board he knocks on does not hold.
## Two stone piers stand still. Everything else does not wait.
const X0 := 78000.0
const X1 := 83700.0
const WATER := 250.0
const PIER := [[0.0,560.0],[2150.0,2470.0],[5060.0,5700.0]]      # where the ground is stone
# a run: from which pier, first and last board, how fast it falls apart behind her
const RUN := [[0,900.0,2150.0,330.0],[1,2470.0,5060.0,366.0]]
# boards that belong together: where they begin, how many, how high
const SPAN := [[556.0,4,-3.0],[1581.0,2,-3.0],[2466.0,4,-3.0],[3490.0,2,-58.0],[4058.0,2,-108.0],[4626.0,2,-40.0]]
var w: World
var alone := 0.0              # the whole stretch has fallen, and she is still on this side
var boards: Array = []
var run_ := -1                # which stretch is falling right now
var fx_ := 0.0                # how far it has fallen
var next_k := 0.0
var calm_ := 0.0
var set_: Set3
var turn_ := 0.0            # how far the wheel has turned
var done_ := [false,false]
func build() -> void:
	# the tunnel is one model (Set3): a vault over black water, the wheel, the sluice, thirteen mouths in the wall behind
	var V := Set3.put(w,"mill",X0,X1-X0)
	V.wall_z = -8.0
	V.pools = [[-.4,57.4,-2.5,-11.2,7.5,1.0]]
	set_ = V
	for q in PIER:
		w.ground("crypt",[Vector2(X0+q[0]-(60 if q[0] == 0.0 else 0),0),Vector2(X0+(q[0]+q[1])*.5,5),Vector2(X0+q[1]+(60 if q[1] > 5600.0 else 0),0)],q[0] > 0,q[1] < 5600.0,1.0,1500.0,true)
	for x in [-20.0,5720.0]:
		w.wall(X0+x,-1600,200)
	# what lies side by side lies level: she can run over it without a thought. Where a board is missing the next ones may be higher or lower,
	# and a full jump from the edge always finds wood
	for q in SPAN:
		for i in int(q[1]):
			var b := Board.new()
			b.r = self
			b.hw = 114.0
			b.k = boards.size()
			b.position = Vector2(X0+q[0]+114.0+i*228.0,q[2])
			w.add_child(b)
			boards.append(b)
	var wt := ColorRect.new()
	wt.position = Vector2(X0-60,WATER)
	wt.size = Vector2(5860,900)
	wt.z_index = 6
	wt.light_mask = 0
	wt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wt.material = FX.mat("water")
	w.add_child(wt)
	for q in [[262,-215,430,.75,-1.95],[2402,-190,470,.85,-2.72]]:
		V.light(X0+q[0],q[1],q[2],q[3],q[4],Color(1,.62,.32))
	for q in [[1385,-420,640,.60],[2760,-420,520,.35],[3705,-430,820,.80],[4660,-420,620,.55],[5560,-120,420,.70]]:
		w.lamp_light(X0+q[0],q[1],q[2],q[3],Color(.52,.68,1.0),false)
	for q in [[1385,-700,170,-4.7,.75],[3705,-720,370,-4.6,1.0],[4660,-700,160,-4.7,.6]]:
		V.cold_shaft(X0+q[0],q[1],q[2],q[3],q[4])
	V.web(X0+2,-560,190,1.0,-2.3)
	w.fogq(w,X0-100,X0+5800,215,170,.55,Color(.040,.058,.090),Color(.09,.13,.20),1.6,5)
	w.writing(X0+10,-330,"do not answer the knocking",30,-.02)
	V.pin(w.get_child(-1),-2.36)
	w.inter("raceout",Vector2(X0+5560,0),100,"Go down",func(): await out(),func(): return true)
	w.trig("race0",X0+850,X0+1300,func(): start(0),func(): return run_ < 0 and not done_[0] and w.pl.position.y > -200,false)
	w.trig("race1",X0+2560,X0+2900,func(): start(1),func(): return run_ < 0 and not done_[1] and w.pl.position.y > -200,false)
func enter() -> void:
	w.pl.place(Vector2(X0+130,-4))
	w.pl.face = 1.0
func start(i: int) -> void:
	run_ = i
	fx_ = X0+RUN[i][1]-240.0
	if i == 1:
		fx_ = X0+RUN[i][1]-60.0
	next_k = 0.0
	w.dread.silence(40.0)
	for q in 3:
		get_tree().create_timer(.18+q*.30).timeout.connect(func(): knock(w.pl.position.x-120.0,3.0))
	Snd.music("",.4)
	FX.buzz(60,.6)
	if i == 0:
		G.main.hud.big("Something knocks.")
	calm_ = 1.05
func knock(x: float, v: float) -> void:
	Snd.at("knock",Vector2(x,60),v,.8)
	FX.shake(.16)
	FX.buzz(22,.5)
	FX.burst("step",w.fxroot,Vector2(x+randf_range(-60,60),6),6,3)
func reset(all := false) -> void:
	## she was pulled out: the boards ahead are whole again, those behind her stay gone
	run_ = -1
	if all:
		done_ = [false,false]
	for b in boards:
		if b.position.x > w.pl.safe.x-60.0 or not done_[0]:
			b.mend()
func out() -> void:
	w.lock()
	G.set_flag("race")
	await Pz.tell("race_out")
	await w.go_crypt()
func _process(dt: float) -> void:
	if w.pl == null or w.zone != "mill":
		return
	turn_ += dt*(.05+(.5 if run_ >= 0 else 0.0))*sin(FX.t*.6)
	set_.turn("wheel",Vector3(37.0,.75,0),turn_)
	var p := w.pl
	if p.position.y > WATER+20.0 and p.st != "dead" and not G.main.busy:
		Snd.play("splash",0,.8)
		run_ = -1
		p.fall_out()
		return
	if run_ < 0:
		return
	FX.fear = maxf(FX.fear,.30)
	Snd.threat(.85)
	if G.main.busy or p.st == "dead":
		return
	calm_ -= dt
	if calm_ > 0:
		return
	var R: Array = RUN[run_]
	var px: float = p.position.x
	# it stays close, and never so close that nobody could do anything about it
	var sp: float = R[3]+clampf((px-fx_-420.0)*.8,0.0,330.0)
	fx_ += sp*dt
	next_k -= dt
	if next_k < 0:
		next_k = .34
		knock(fx_+70.0,0.0)
		if randf() < .5:
			w.hand(fx_-60.0,WATER-30.0)
	for b in boards:
		if b.st == 0 and b.position.x+b.hw*.4 < fx_:
			b.go()
	if fx_ > X0+R[2]+40.0 or px > X0+R[2]+110.0:
		if px < X0+R[2]-30.0 and p.is_on_floor() and p.position.y < 60.0:
			# she went back to the stone and watched it fall. The water gives the wood back, and she may try again
			alone += dt
			if alone > 2.0:
				alone = 0.0
				Snd.at("splash",Vector2(px+300.0,WATER),-2,.6)
				reset()
				for q in boards:
					if q.position.x > px-40.0:
						q.rise()
			return
		alone = 0.0
		if px > X0+R[2]-30.0 and p.is_on_floor():
			var i := run_
			run_ = -1
			done_[i] = true
			for b in boards:
				if b.st == 0 and b.position.x < X0+R[2]:
					b.late = randf_range(.1,.9)
			w.dread.silence(30.0)
			Snd.cur = "x"
			Snd.music(World.ZN["mill"].mus,3.0)
			G.shard("race%d" % i)
class Board extends World.Plat:
	## three planks nailed together a long time ago
	var r: Race
	var k := 0
	var st := 0               # 0 holds, 1 breaks, 2 gone
	var t := 0.0
	var late := -1.0
	var v := 0.0
	var a := 0.0
	var load__ := 0.0
	var bent := 0.0
	var up_ := 0.0
	func _ready() -> void:
		super()
		spr = r.w.prop("p_wood",0,2,.82,0,k%2 == 0,0.0,1.5,true,self)
		spr.material.set_shader_parameter("rimk",.6)
	func mend() -> void:
		st = 0
		late = -1.0
		v = 0.0
		a = 0.0
		load__ = 0.0
		spr.position = Vector2.ZERO
		spr.rotation = 0.0
		spr.modulate.a = 1.0
		(get_child(0) as CollisionShape2D).set_deferred("disabled",false)
	func rise() -> void:
		spr.position.y = WATER+20.0-position.y
		up_ = 1.0
	func go() -> void:
		if st != 0:
			return
		st = 1
		t = 0.0
		Snd.at("ice_crack",position,-6,.55)
	func stood(_p) -> void:
		on = .1
	func _process(dt: float) -> void:
		if r.w.zone != "mill":
			return
		on -= dt
		var there := on > 0 and st == 0
		if there and load__ <= 0.0:
			Snd.at("creak",position,-10,randf_range(1.2,1.6))
		load__ = load__+dt if there else maxf(0.0,load__-dt*.5)
		bent = lerpf(bent,1.0 if there else 0.0,1.0-exp(-dt*9.0))
		if late > 0:
			late -= dt
			if late <= 0:
				go()
		match st:
			0:
				up_ = maxf(0.0,up_-dt*.9)
				spr.position = Vector2(0,([0.0,2.0,-2.0,3.0,-1.0][k%5])+bent*7.0+sin(FX.t*1.1+k)*1.0+(WATER+20.0-position.y)*smoothstep(0.0,1.0,up_))
				# rotten: nobody stands on one of these for long
				if load__ > (3.2 if r.run_ < 0 else 1.6):
					go()
			1:
				t += dt
				spr.position.x = sin(FX.t*70.0)*3.0
				if t > .26:
					st = 2
					t = 0.0
					v = -160.0
					(get_child(0) as CollisionShape2D).set_deferred("disabled",true)
					Snd.at("trap",position,-4,.6)
					Blade.bits(r.w,position,0.0,6,"stone",.7)
					FX.burst("step",r.w.fxroot,position,6,8)
			2:
				t += dt
				v += 1900.0*dt
				spr.position.y += v*dt
				spr.rotation += dt*(1.4 if k%2 else -1.2)
				if spr.position.y > 330.0 and spr.modulate.a > 0.9:
					Snd.at("splash",position+Vector2(0,250),-6,.8)
					spr.modulate.a = .89
				if spr.position.y > 330.0:
					spr.modulate.a = maxf(0.0,spr.modulate.a-dt*2.0)
