#!/usr/bin/env python3
"""Exact helper source fixture: exercise strict readiness and bounded texture wait.
No actual authored-scene/framebuffer claim. Real GL captures remain CI-only.
Usage: GODOT=/path/to/godot python3 -B source/test/test_scene_proof_state.py
"""
import os,pathlib,subprocess,tempfile
ROOT=pathlib.Path(__file__).resolve().parents[2]
SOURCE=ROOT/"project/scripts/Shots.gd"
FIXTURE=r'''extends SceneTree
class Pic:
	var n := "ch_weeper"
	var cut := -1
	var pr := 6.0
	var st := 2
	var goal := 0
class Stream extends Node:
	var wide := false
	var full := false
	var pending_read_bytes := 123
	var need := {}
	var open_ := []
	var frames := 0
	var resolve_at := 3
	var jobs := {}
	var mx := Mutex.new()
	var done_ := []
	var flying := 0
	var line := []
	var reads := 0
	func _ready():
		process_mode = Node.PROCESS_MODE_ALWAYS
		need[Pic.new()] = true
	func _process(_dt):
		frames += 1
		if resolve_at >= 0 and frames >= resolve_at:
			full = true
			pending_read_bytes = 0
	func ready_now(): return full if wide else true
	func share(): return 1.0 if ready_now() else .5
	func here(_q): return full
	func cut_of(_q): return 0
class Rooms:
	var done := true
	func ready(_zone): return done
class Player:
	var position := Vector2(21000,-4)
class World:
	var visible := true
	var zone := "crypt"
	var cam_pos := Vector2(21050,-100)
	var rooms := Rooms.new()
	var pl := Player.new()
class Loader:
	var live := false
class View:
	var playing := true
	var arriving := false
	var paused := false
	var world := World.new()
	var loader := Loader.new()
	var stream := Stream.new()
	var medic := Node.new()
func _initialize():
	call_deferred("exercise")
func exercise():
	var h = load("res://proof_helper.gd").new()
	h.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(h)
	var v := View.new()
	root.add_child(v.stream)
	root.add_child(v.medic)
	v.stream.resolve_at = -1
	var state: Dictionary = h.proof_state(v,"crypt",21000.0)
	assert(h.proof_issues(state)==["textures_not_ready"])
	assert(state.missing_count == 1 and "ch_weeper" in state.missing[0])
	assert(not v.stream.wide)
	assert(h.proof_texture_only(h.proof_issues(state)))
	# Wrong location, zone, missing room, loader and menu are never retryable.
	assert("wrong_location" in h.proof_issues(h.proof_state(v,"crypt",22000.0)))
	assert("wrong_zone" in h.proof_issues(h.proof_state(v,"lake",21000.0)))
	v.world.rooms.done=false
	assert("room_not_ready" in h.proof_issues(h.proof_state(v,"crypt",21000.0)))
	v.world.rooms.done=true
	v.loader.live=true
	assert("loader_live" in h.proof_issues(h.proof_state(v,"crypt",21000.0)))
	v.loader.live=false
	v.paused=true
	assert("menu_paused" in h.proof_issues(h.proof_state(v,"crypt",21000.0)))
	v.paused=false
	# Strict waiting sees actual process frames while world simulation is paused.
	paused=true
	Engine.time_scale=0.0
	v.stream.wide=true
	v.stream.resolve_at=v.stream.frames+3
	state=await h.proof_wait_full(v,"crypt",21000.0,Time.get_ticks_msec()+1000)
	assert(h.proof_issues(state).is_empty() and state.textures_ready)
	assert(v.stream.wide and paused and is_zero_approx(Engine.time_scale))
	# Non-texture state fails without waiting for a queued texture.
	v.stream.full=false
	v.stream.resolve_at=-1
	v.loader.live=true
	var before:=v.stream.frames
	state=await h.proof_wait_full(v,"crypt",21000.0,Time.get_ticks_msec()+1000)
	assert("loader_live" in h.proof_issues(state) and before==v.stream.frames)
	v.loader.live=false
	# Permanent shortage stops at the deadline, remains failed.
	state=await h.proof_wait_full(v,"crypt",21000.0,Time.get_ticks_msec()+20)
	assert(h.proof_issues(state)==["textures_not_ready"])
	# A dedicated residency budget is spent only inside these bounded waits.
	# Simulate a slow render call between waits, keeping the overall wall cap.
	v.stream.full=false
	v.stream.resolve_at=v.stream.frames+2
	var wall := Time.get_ticks_msec()+1500
	var first: Dictionary = await h.proof_wait_window(v,"crypt",21000.0,500,wall)
	assert(first.state.textures_ready and not first.expired)
	assert(first.left_ms == 500-first.elapsed_ms)
	var left: int = first.left_ms
	OS.delay_msec(80) # stand-in for an expensive software draw, not an actual GL frame
	v.stream.full=false
	v.stream.resolve_at=v.stream.frames+2
	var second: Dictionary = await h.proof_wait_window(v,"crypt",21000.0,left,wall)
	assert(second.state.textures_ready and not second.expired)
	assert(second.left_ms == left-second.elapsed_ms)
	# No reset of wait budget, no wait when the wall or residency budget is used.
	v.stream.full=false
	v.stream.resolve_at=-1
	var third: Dictionary = await h.proof_wait_window(v,"crypt",21000.0,20,Time.get_ticks_msec()+1000)
	assert(third.expired and third.left_ms == 0 and not third.state.textures_ready)
	before=v.stream.frames
	var expired: Dictionary = await h.proof_wait_window(v,"crypt",21000.0,500,Time.get_ticks_msec()-1)
	assert(expired.expired and before == v.stream.frames and not expired.state.textures_ready)
	# Actual worker task ID and a completed-queue snapshot are separate from residency.
	var pic := Pic.new()
	var task := WorkerThreadPool.add_task(func(): OS.delay_msec(40),true)
	v.stream.jobs[pic]=task
	v.stream.flying=1
	v.stream.line.append(pic)
	v.stream.done_.append(pic)
	var queue: Dictionary=h.proof_queue_snapshot(v)
	assert(queue.flying==1 and queue.queued==1 and queue.done_waiting_upload==1 and queue.active_limit20.size()==1)
	assert(queue.active_limit20[0].name==pic.n and queue.active_limit20[0].stage==2)
	WorkerThreadPool.wait_for_task_completion(task)
	v.stream.jobs.clear()
	v.stream.line.clear()
	v.stream.done_.clear()
	v.stream.flying=0
	assert(not v.stream.full)
	paused=false
	Engine.time_scale=1.0
	v.stream.wide=false
	# A headless runner can never produce proof, even if full textures are ready.
	v.stream.full=true
	if await h.proof_snap(v,"21000:-4","crypt",21000.0):
		quit(1)
		return
	assert(not paused and not v.stream.wide)
	print("SCENE_PROOF_STATE_FIXTURE_CHECKS=24 FAILURES=0")
	quit()
'''
def main():
    text=SOURCE.read_text()
    start=text.index("func proof_state(")
    end=text.index("## --do=medic:",start)
    helpers=text[start:end]
    with tempfile.TemporaryDirectory() as d:
        p=pathlib.Path(d)
        (p/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Scene proof fixture"\n')
        (p/"proof_helper.gd").write_text('extends Node\nclass Q:\n\tstatic func n(): return 4\nvar out := "user://shots/"\n'+helpers)
        (p/"run.gd").write_text(FIXTURE)
        result=subprocess.run([os.environ.get("GODOT","godot"),"--headless","--path",str(p),"--script","run.gd"],capture_output=True,text=True,timeout=45)
        print(result.stdout,end="")
        if result.returncode or "SCRIPT ERROR" in result.stdout+result.stderr or "SCENE_PROOF_STATE_FIXTURE_CHECKS=24 FAILURES=0" not in result.stdout or "reason=headless" not in result.stdout:
            raise SystemExit(result.stderr or "scene readiness fixture failed")
if __name__=="__main__":main()
