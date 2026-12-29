# Windows desktop source verification (Godot 4.6.3)

These tests ran in isolated Linux cloud using the actual full-art source with
fresh disposable user data, not on the user's laptop or a native Windows GPU.
The initial Windows candidate was cross-exported successfully, but its first
source regression identified four failures, so it remains blocked.

Corrections: keyboard/gamepad focus follows offscreen rows in a scrollable
settings page (desktop only); the authored letter text fits the actual font
metrics in both languages so the last tear never exceeds the paper. This fixes
a real invalid last-scrap hitbox. The desktop regression explicitly releases
synthetic held input and restores the controlled empty-village fixture before
independent modal actions; it asserts that the world is controllable and that
the letter overlay actually closes. The literal scanner excludes only the
mobile-only SwipePrompt visual helper, not desktop text transformation checks.
WeakRef avoids capturing freed nodes during completion waits.

Commands:
```sh
godot --headless --fixed-fps 60 --path project -- --desk-test=letter
godot --headless --fixed-fps 60 --path project -- --desk-test
```
Use a separate disposable user-data root for each run. Source test results:
```
DESK exported: false  desktop: true  mode: key
DESK OK   every scrap lies in its place  
DESK OK   the letter, with the mouse  
DESK OK   letter closes after lamp reveal  
DESK OK   letter cut rows fit the sheet  
DESK OK   a piece of the letter, with the stick  
DESK OK   back to the keyboard at the first key  
DESK DONE  6 ok, 0 failed
DESK exported: false  desktop: true  mode: key
DESK OK   starts with keys, not with fingers  
DESK OK   the title answers to the arrow keys  Settings
DESK OK   Enter opens the settings  
DESK OK   Picture  Picture
DESK OK   a switch can be reached  Old screen
DESK OK   and turned  
DESK OK   the mouse lights a word  0.62
DESK OK   a click on Back closes the page  
DESK OK   New Game  New Game
DESK OK   the story begins  
DESK OK   Escape leaves the painted scene  
DESK OK   she wakes  
DESK OK   clicks turn the lines  
DESK OK   the first hint names a key  A and D: walk. Go to the lantern and press E.
DESK OK   no blow without the lantern  {  }
DESK OK   E takes the lantern  
DESK OK   Space turns the lines too  
DESK OK   D runs  274
DESK OK   Ctrl walks  121
DESK OK   the last key wins  -330
DESK OK   no key, no step  
DESK OK   focus loss releases movement and jump  
DESK OK   Space jumps  -854
DESK OK   a click strikes  { "one": 1 }
DESK OK   held, it strikes hard  { "one": 1, "heavy": 1 }
DESK OK   W and click lifts  { "launch": 1 }
DESK OK   in the air, S and J falls  { "plunge": 1 }
DESK OK   right click burns  0.668
DESK OK   Shift is the Moth Step  dash
DESK OK   W jumps if asked to  -854
DESK OK   the mouse wipes the glass  34802 of 71911 left
DESK OK   slow moment: tap with space  
DESK OK   slow moment: tap with mouse  
DESK OK   slow moment: hold with space  
DESK OK   slow moment: hold with mouse  
DESK OK   slow moment: left with key  
DESK OK   slow moment: down with mouse  
DESK OK   slow moment: left with wrong is no answer  
DESK OK   slow moment: hold with short is no answer  
DESK OK   arrows and E choose an answer  1
DESK OK   menu fixture is a controllable world  
DESK OK   Escape opens the menu  
DESK OK   and closes it  
DESK OK   every scrap lies in its place  
DESK OK   the letter, with the mouse  
DESK OK   letter closes after lamp reveal  
DESK OK   the moon lock, with the mouse  
DESK OK   Escape steps away from it  false
DESK OK   a gift is taken with Space  
DESK OK   Space holds her hand  1.0
DESK OK   the stick runs  274
DESK OK   and the game knows it is a gamepad  Y
DESK OK   half the way walks  121
DESK OK   A jumps  
DESK OK   X strikes  { "one": 1 }
DESK OK   the right trigger burns  0.668
DESK OK   Start opens the menu  Continue
DESK OK   the stick moves through it  Settings
DESK OK   A opens a page  
DESK OK   B goes back  
DESK OK   letter cut rows fit the sheet  
DESK OK   a piece of the letter, with the stick  
DESK OK   back to the keyboard at the first key  
DESK OK   every hint speaks of keys  1061 sentences
DESK visit 900 village
DESK visit 2300 village
DESK visit 4500 wood
DESK visit 6300 wood
DESK visit 7430 chapel
DESK visit 12000 lake
DESK visit 21000 crypt
DESK visit 23300 crypt
DESK visit 28040 house
DESK visit 31300 inn
DESK visit 36200 cistern
DESK visit 39120 cistern
DESK visit 42700 attic
DESK visit 46600 spirit
DESK visit 53200 castle
DESK visit 54950 castle
DESK visit 56300 roof
DESK visit 62500 keep
DESK visit 66000 keep
DESK visit 71500 under
DESK OK   every area opens  
DESK DONE  65 ok, 0 failed
```

The full test includes 20 distinct area visits. Headless rendering cannot prove
real physical-device FPS or final visual appearance; native Windows signed
installer smoke and actual GPU/device play remain separate gates.

Initial preview (before these targeted corrections) cross-exported Windows x64
EXE 104,640,512 B, console EXE 172,032 B, PCK 1,971,803,984 B. The authentic prior
4.1.0 public archive reused 201,326,592 bytes of the 2,076,616,528-byte new
uncompressed payload (9.69%) by fixed 8 MiB chunks; 1,875,289,936 B missing.
This is diagnostic, not an installable legacy signed update. Legacy users
need the initial full signed portable package; do not market small patches
until a separately verified resource-level reconstruction enhancement passes.


The corrected source also cross-exported successfully after the 65/65 pass:
Windows EXE 104,640,512 B, console EXE 172,032 B, PCK 1,971,804,704 B.
Against the same genuine legacy archive, measured 201,326,592 reused B of
2,076,617,248 total; 1,875,290,656 B missing (9.6949% reuse).
This remains a diagnostic, not a public package or a signed legacy patch.
