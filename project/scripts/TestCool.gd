extends Node
## The long evening: a phone that is hot or too slow gets an easier picture step by step and gets it back; what the hand has chosen is
## never touched; a hundred and twenty is offered only after it was measured.  --test=cool
var t
var c: Cool
const HOLDS := -1.0
const OK_ := {"state":0,"headroom":.3}
func feed(ms: float, late: float, heat: Dictionary, secs: float) -> void:
	## so many seconds of play with frames like these. HOLDS: a rested phone that holds the beat it is asked for, also after the beat has changed
	c.heat = heat
	c.heat_t = 1e9
	var s := 0.0
	while s < secs:
		var one := c.beat() if ms == HOLDS else ms
		c.med = one
		c.p95 = one*(1.05 if ms == HOLDS else 1.4)
		c.late = late
		c.decide(4.0)
		s += 4.0
func run() -> void:
	var m = t.m
	c = m.cool
	await t.start(t.state("wood"))
	c.set_process(false)
	c.trial_done = true
	G.cfg.fps = 60
	m.set_quality(3)
	t.ok("a level chosen by hand switches the adaptation off",not G.cfg.cool and not G.cfg.auto)
	var size0: Vector2i = m.vp.size
	feed(30.0,.8,{"state":3,"headroom":1.1},120.0)
	t.ok("and then nothing is changed, however slow and hot it is",c.rung == 0 and Q.n() == 3 and int(G.cfg.quality) == 3 and m.vp.size == size0 and c.fps() == 60,[c.rung,Q.n(),m.vp.size])
	# switched on: softer first, a level lower behind a curtain, fewer pictures last
	G.cfg.cool = true
	c.fresh_start()
	m.resize()
	feed(17.0,.05,OK_,40.0)
	t.ok("sixty that are held stay as they are",c.rung == 0)
	feed(24.0,.4,OK_,8.0)
	t.ok("too slow: first the picture gets softer",c.rung == 1 and m.vp.size.y < size0.y and Q.n() == 3 and c.fps() == 60,[c.rung,m.vp.size])
	feed(24.0,.4,OK_,16.0)
	var before := Q.n()
	await m.arrive()
	await t.frames(3)
	t.ok("then one level lower, behind a curtain",c.rung == 3 and before == 3 and Q.n() == 2 and int(G.cfg.quality) == 3,[c.rung,before,Q.n()])
	feed(24.0,.4,OK_,40.0)
	t.ok("at last steady thirty",c.rung == Cool.STEPS.size()-1 and c.fps() == 30 and Engine.max_fps == 30,[c.rung,Engine.max_fps])
	t.ok("the setting is what it was",int(G.cfg.quality) == 3 and int(G.cfg.fps) == 60)
	feed(HOLDS,.0,{"state":0,"headroom":.4},100.0)
	t.ok("it comes back when the phone has rested",c.rung == Cool.STEPS.size()-2,c.rung)
	feed(24.0,.5,OK_,12.0)
	t.ok("too early: the next try waits twice as long",c.rung == Cool.STEPS.size()-1 and c.rest >= 180.0,[c.rung,c.rest])
	c.rest = 90.0
	feed(HOLDS,.0,OK_,900.0)
	await m.arrive()
	t.ok("after a long rest everything is as it was set",c.rung == 0 and Q.n() == 3 and m.vp.size == size0,[c.rung,Q.n(),m.vp.size])
	# heat alone: one step after half a minute, not two
	c.fresh_start()
	feed(16.6,.0,{"state":2,"headroom":-1.0},40.0)
	t.ok("heat alone is enough, where the phone tells it",c.rung == 1,c.rung)
	c.fresh_start()
	feed(16.6,.0,{"state":-1,"headroom":-1.0},200.0)
	t.ok("a phone that tells nothing is judged by its frames only",c.rung == 0)
	# the game's own choice may learn
	G.cfg.auto = true
	c.fresh_start()
	feed(26.0,.5,OK_,400.0)
	t.ok("where the game has chosen the level, it learns from a whole evening",int(G.cfg.quality) < 3 and G.cfg.auto,G.cfg.quality)
	# A frame-rate choice restores the configured picture even after adaptive cooling.
	G.cfg.cool = true
	G.cfg.quality = 3
	c.rung = 3
	Q.ease = 1
	m.cool_k = .80
	m.set_fps(30)
	t.ok("changing fps clears temporary quality and scale reduction",Q.ease == 0 and Q.n() == 3 and c.rung == 0 and is_equal_approx(m.cool_k,1.0) and int(G.cfg.fps) == 30 and G.cfg.cool)
	c.trial_t = 5.0
	c.F.append(8.3)
	m.set_fps(60)
	t.ok("changing fps cancels an in-flight high refresh trial",c.trial_t == 0.0 and c.F.is_empty() and int(G.cfg.fps) == 60)
	t.ok("mobile trial accepts measured high-refresh display",Cool.trial_passed(8.4,.02,500,120.0,true))
	t.ok("mobile trial rejects display that stayed at 60 Hz",not Cool.trial_passed(8.4,.02,500,60.0,true))
	t.ok("trial requires enough samples and steady frame time",not Cool.trial_passed(8.4,.02,5,120.0,true) and not Cool.trial_passed(16.7,.2,300,120.0,true))
	# 120
	G.cfg.can120 = 0
	m.set_quality(3)
	G.cfg.fps = 120
	t.ok("a hundred and twenty: not before it is measured",c.fps() == (120 if Cool.can() else 60))
	c.skip = 0
	c.trial_t = 5.0
	c.F = PackedFloat32Array()
	for i in 500:
		c.F.append(8.4)
	c.judge()
	t.ok("measured and held: offered",int(G.cfg.can120) == 1)
	c.F = PackedFloat32Array()
	for i in 300:
		c.F.append(8.4 if i%3 else 16.7)
	c.judge()
	t.ok("measured and not held: not offered",int(G.cfg.can120) == 0)
	G.cfg.fps = 60
	Q.ease = 0
	c.fresh_start()
	m.set_quality(3)
	c.set_process(true)
