"""Independent real-source Desk.title_step routing test without game assets."""
from pathlib import Path
import argparse
import re
import shutil
import subprocess
import tempfile

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--godot",required=True)
    a=p.parse_args()
    root=Path(__file__).resolve().parents[2]
    scripts=root/"project/scripts"
    desk=(scripts/"Desk.gd").read_text(encoding="utf-8")
    found=re.search(r"(?ms)^func title_step\(d: String\) -> bool:\n.*?(?=^func move\()",desk)
    if not found:raise SystemExit("Actual Desk.title_step source missing")
    with tempfile.TemporaryDirectory(prefix="msll-title-route-") as tmp:
        work=Path(tmp)
        shutil.copyfile(scripts/"TitleLaunchPolicy.gd",work/"TitleLaunchPolicy.gd")
        (work/"project.godot").write_text('[application]\nconfig/name="MSLL title rule fixture"\nrun/main_scene="res://Test.tscn"\n[autoload]\nG="*res://G.gd"\n',encoding="utf-8")
        (work/"G.gd").write_text("extends Node\nvar main: Node\n",encoding="utf-8")
        (work/"ProbeDesk.gd").write_text('''extends Node
const TitleLaunchPolicy = preload("res://TitleLaunchPolicy.gd")
const DIR = {"up":Vector2.UP,"down":Vector2.DOWN,"left":Vector2.LEFT,"right":Vector2.RIGHT}
var pc := true
var mode := "key"
var T: Array = []
var cur: Control
func pick(c: Control, _sound := true) -> void:
\tcur = c
''' + found.group(0),encoding="utf-8")
        (work/"Test.gd").write_text('''extends Node
const ProbeDesk = preload("res://ProbeDesk.gd")
class StubTitle extends Control:
\tvar gone := false
\tvar reading := false
\tvar sub: Control
\tvar ask: Control
\tvar b: Array[Control] = []
class StubMain extends Node:
\tvar tscreen: StubTitle
var count := 0
var failures := 0
func check(ok: bool,label: String) -> void:
\tcount += 1
\tif not ok:
\t\tfailures += 1
\t\tpush_error(label)
func _ready() -> void:
\tcall_deferred("_run")
func _run() -> void:
\tvar fake := StubMain.new()
\tget_tree().root.add_child(fake)
\tvar title := StubTitle.new()
\tfake.add_child(title)
\tfake.tscreen = title
\tG.main = fake
\tvar desk := ProbeDesk.new()
\tget_tree().root.add_child(desk)
\tfor i in 6:
\t\tvar b := Control.new()
\t\tb.name = ["NewGame","Settings","Help","Credits","Updates","Quit"][i]
\t\tb.size = Vector2(200,80)
\t\ttitle.add_child(b)
\t\ttitle.b.append(b)
\tfor rows in [1,2]:
\t\tfor i in title.b.size():
\t\t\ttitle.b[i].position = Vector2((i%3 if rows==2 else i)*210,(i/3 if rows==2 else 0)*90)
\t\tdesk.T = title.b.duplicate()
\t\tdesk.T.reverse()
\t\tdesk.cur = title.b[0]
\t\tcheck(desk.title_step("down") and desk.cur == title.b[1],"one Down goes to Settings in authored order")
\t\tcheck(desk.title_step("up") and desk.cur == title.b[0],"Up returns to New Game")
\t\tdesk.mode = "pad"
\t\tcheck(desk.title_step("right") and desk.cur == title.b[1],"gamepad uses same order")
\t\tdesk.mode = "key"
\t\tcheck(desk.title_step("left") and desk.cur == title.b[0],"keyboard returns to first")
\t\tcheck(desk.title_step("up") and desk.cur == title.b[5],"wrap from first to last")
\t\tcheck(desk.title_step("down") and desk.cur == title.b[0],"wrap from last to first")
\tdesk.cur = null
\tcheck(desk.title_step("down") and desk.cur == title.b[1],"missing focus uses first authored option")
\tdesk.T = [title.b[0],title.b[2]]
\tdesk.cur = title.b[0]
\tcheck(desk.title_step("down") and desk.cur == title.b[2],"filtered choices never focus hidden control")
\tdesk.T = title.b.duplicate()
\tdesk.cur = title.b[0]
\ttitle.sub = Control.new()
\ttitle.add_child(title.sub)
\tcheck(not desk.title_step("down") and desk.cur == title.b[0],"real modal remains on normal navigation")
\ttitle.sub.free()
\ttitle.ask = Control.new()
\ttitle.add_child(title.ask)
\tcheck(not desk.title_step("down"),"confirmation remains modal")
\ttitle.ask.free()
\ttitle.reading = true
\tcheck(not desk.title_step("down"),"letter stays modal")
\ttitle.reading = false
\ttitle.gone = true
\tcheck(not desk.title_step("down"),"leaving title does not consume arrows")
\ttitle.gone = false
\tdesk.mode = "touch"
\tcheck(not desk.title_step("down"),"touch navigation not intercepted")
\tdesk.mode = "key"
\tdesk.pc = false
\tcheck(not desk.title_step("down"),"mobile navigation not intercepted")
\tprint("TITLE_DESK_ROUTING_CHECKS=%d FAILURES=%d" % [count,failures])
\tget_tree().quit(1 if failures else 0)
''',encoding="utf-8")
        (work/"Test.tscn").write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://Test.gd" id="1"]\n[node name="Test" type="Node"]\nscript = ExtResource("1")\n',encoding="utf-8")
        subprocess.run([a.godot,"--headless","--path",str(work)],check=True,timeout=90)
if __name__=="__main__":main()
