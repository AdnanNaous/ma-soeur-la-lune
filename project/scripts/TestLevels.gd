extends Node
## The six picture levels: every shader compiles on every one of them, a change of level reaches everything that has asked for it,
## what the player has set stays set, and nothing is drawn behind a menu.  --test=levels
var t
func run() -> void:
	var m = t.m
	# every shader in the shapes the levels give it. A shader that does not compile has no parameters
	var L: Array = []
	for f in DirAccess.get_files_at("res://shaders"):
		var n := f.trim_suffix(".uid").trim_suffix(".remap").trim_suffix(".gdshader")
		if ResourceLoader.exists("res://shaders/%s.gdshader" % n) and not n in L:
			L.append(n)
	var want := {}
	var broken: Array = []
	for q in [3,0,1,2,4,5]:
		m.set_quality(q)
		for n in L:
			var s := FX.shader(n)
			Q.dress(s)
			var c := s.get_shader_uniform_list().size()
			if not want.has(n):
				want[n] = c
			elif c != want[n]:
				broken.append("%s on %s" % [n,Q.NAMES[q]])
	t.ok("all %d shaders compile on all levels" % L.size(),broken.is_empty(),broken)
	# in the game
	await t.start(t.state("keep"))
	var W: World = m.world
	var seen := {}
	for q in [5,3,4,0,1,2,3]:
		m.set_quality(q)
		await t.frames(4)
		var k: Keep = W.keep
		var A := [k.vb.size,k.vf.size,k.vb.msaa_3d,k.vb.positional_shadow_atlas_size]
		if seen.has(q) and seen[q] != A:
			t.ok("the castle is the same when a level comes back",false,[Q.NAMES[q],seen[q],A])
		seen[q] = A
		t.ok("castle on "+Q.NAMES[q],int(k.vb.msaa_3d) == int(Q.v("k3aa")) and k.vb.positional_shadow_atlas_size >= int(Q.v("k3sh")),A)
	t.ok("the lens knows the level",is_equal_approx(G.q(),Q.n()/5.0) and W.casts == int(Q.v("casts")),G.q())
	# sharpness is the hand's, and stays when the level changes
	G.cfg.sharp = .7
	m.set_quality(3)
	var a: Vector2i = m.vp.size
	G.cfg.sharp = 1.0
	m.resize()
	t.ok("sharpness stays when the level changes",a.y < m.vp.size.y,[a,m.vp.size])
	# motion blur: on, and off
	G.cfg.blur = true
	W.air.mb = Vector2(.02,0)
	W.air.lens(0.0)
	var on: Vector2 = m.pm.get_shader_parameter("mblur")
	G.cfg.blur = false
	W.air.mb = Vector2(.02,0)
	W.air.lens(0.0)
	var off: Vector2 = m.pm.get_shader_parameter("mblur")
	G.cfg.blur = true
	t.ok("motion blur can be switched off",on.length() > .001 and off == Vector2.ZERO,[on,off])
	# behind the menu nothing is drawn
	m.open_menu()
	await t.secs(1.2)
	await t.frames(8)
	t.ok("nothing is drawn behind the menu",m.vp.render_target_update_mode == SubViewport.UPDATE_DISABLED and not m.post.visible and W.keep.vb.render_target_update_mode != SubViewport.UPDATE_ALWAYS,[m.vp.render_target_update_mode,m.post.visible,W.keep.vb.render_target_update_mode])
	if m.menu:
		m.menu.close()
	await t.secs(1.0)
	await t.frames(4)
	t.ok("and it is drawn again when it closes",m.vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS and m.post.visible)
