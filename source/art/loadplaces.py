# the compositions. Every place has its own picture, its own light and one small thing that is not right
NIGHT=((.010,.016,.040),(.028,.046,.098),(.085,.120,.200))
WARM=(1.,.60,.26); COLD=(.50,.68,1.); RED=(1.,.20,.13)
def outside(n,fog=(.070,.095,.150),**k): return Sc(n,fog,**k)
@place
def village():
    s=outside('village'); s.layer(.10,paint=3).sky(*NIGHT,seed=4).moon(1405,205,120)
    s.sp('mount',700,700,330,fog=.82,br=.5).sp('mount',2050,720,300,fog=.80,br=.5,flip=True)
    s.layer(.22,blur=1.6,half=True,mist=[.60,720,140],fog=.66); s.tile('roofs',0,2400,770,240,br=.35)
    s.layer(.38,fog=.46,mist=[.62,800,130])
    for n,x,h,f in [('house_c',330,560,0),('house_b',700,500,1),('house_a',1040,430,0),('house_c',1300,400,1),('house_b',1520,470,0),('mill',2160,640,0)]: s.sp(n,x,835,h,flip=f,br=.95,em=.7,emt=(1.,.74,.42))
    s.rect(0,800,2400,1000,s.fogc*.5,1,soft=14).rays(1405,205,120,.30)
    s.layer(.62,mist=[.50,880,100]); s.light(905,560,620,WARM,1.2).light(1905,600,420,WARM,.4)
    s.sp('arch_street',1180,890,640,br=.9).sp('house_b',1690,905,760,flip=True,em=.7,emt=(1.,.74,.42)).sp('house_a',560,900,790,em=.7,emt=(1.,.74,.42)).sp('house_c',2230,900,850,em=.0,br=.8).sp('house_c',60,900,820,em=0,br=.7,flip=True)
    s.earth(886,seed=3,top=(.10,.135,.22)); s.glow(880,915,420,WARM,.20,ry=46); s.sp('lamppost',905,905,470,em=1.2).sp('well',1380,922,250)
    s.lamp(897,470,250,WARM,.55,.16).lamp(1182,535,60,WARM,.35,.3)
    s.extra('gone',s.fig('elodie','idle',0,1645,603,70,crop=(0,.40),rim=.0),at=.62)
    s.dark().layer(.95,fog=.05,mist=[.34,950,90]); s.sp('laundry_pole',1890,985,400,br=.6).sp('cart',420,985,230,br=.55).sp('grass',900,1000,95,br=.4).sp('grass',1420,1002,80,br=.4,flip=True)
    s.earth(972,c=(.006,.009,.020),seed=8,top=(.05,.07,.12))
    s.layer(1.5,blur=9,paint=0); s.sp('fg_branch_a',360,-30,480,hang=True,br=.35).sp('fg_branch_b',2140,-40,430,hang=True,br=.35,flip=True).sp('fence',2140,1050,230,br=.3)
    s.meta.update(air='snow'); return s
@place
def attic():
    s=Sc('attic',(.050,.062,.105),amb=(.16,.20,.33),key=(.46,.56,.86),kd=(-.5,.6)); s.layer(.10,paint=3).sky(*NIGHT,seed=6,stars=.8).moon(1330,330,84); s.sp('conif_a',1300,720,240,fog=.6,br=.3); s.extra('gone',s.fig('elodie','idle',4,1372,640,300,crop=(0,.75),rim=.15,melt=.2),at=.55)
    s.layer(.34,mist=[.30,640,200]); s.light(1330,420,620,(.7,.35,.45),.8)
    s.tile('iwall',-60,2460,810,820,br=.62); 
    s.window(1330,650,580,.10)
    s.shaft(1310,330,820,960,110,360,(.75,.40,.46),.34)
    s.layer(.60,mist=[.24,840,110]); s.light(1330,520,700,(.8,.40,.46),.55).light(1812,600,330,WARM,1.)
    s.tile('ifloor',-80,2480,925,150,br=.55); s.rect(0,915,2400,1000,(.008,.010,.022),1,soft=5)
    s.sp('bed',860,880,400,br=.9,flip=True).sp('clock',420,868,560,br=.55).sp('desk',1830,876,330,br=.8,em=1.2).sp('mirror',2170,700,330,br=.6)
    s.lamp(1722,590,190,WARM,.5,.2)
    s.layer(1.45,blur=11,paint=0); s.sp('bookshelf',60,1090,900,br=.22).sp('cabinet',2360,1100,760,br=.22); s.sp('chains',1980,-20,420,hang=True,br=.3)
    s.meta.update(air='dust'); return s
@place
def home():
    s=Sc('home',(.060,.050,.075),amb=(.26,.24,.34),key=(.46,.56,.86),kd=(-.5,.6)); s.layer(.12,paint=3); s.sky(*NIGHT,seed=8,stars=.7).moon(1960,330,62); s.sp('conif_a',1900,760,240,fog=.6,br=.3)
    s.layer(.30,mist=[.32,700,160],fog=.14); s.light(640,740,760,(1.,.46,.20),1.6).light(1360,330,560,WARM,.7)
    s.tile('iwall',-60,2460,850,900,br=.50); s.dark().light(640,700,560,(1.,.46,.20),1.4); s.sp('fireplace',640,812,720,em=.9,br=.9); s.window(1910,640,470,.14,br=.8)
    s.layer(.52,mist=[.26,870,100]); s.light(640,760,900,(1.,.46,.20),1.0).light(1360,360,700,WARM,.55)
    s.tile('ifloor',-80,2480,940,150,br=.42); s.rect(0,925,2400,1000,(.010,.010,.020),1,soft=5); s.glow(640,850,300,(1.,.42,.18),.22,ry=60); s.sp('istairs',1480,850,790,br=.95).sp('clock',1010,846,550,br=.8).sp('mirror',285,560,250,br=.6).sp('table_set',2130,880,260,br=.8,em=1.2)
    s.lamp(640,742,230,(1.,.42,.18),.42,.22)
    s.extra('gone',s.fig('elodie','idle',2,1622,292,205,rim=.35),at=.50)
    s.dark().layer(.84,paint=2); s.extra('swing',s.cutout('chandelier',1240,-20,400,hang=True,em=1.3,br=.9),px=1240,py=-40,amp=.020,sp=.9,glow=[[1130,265,120],[1352,265,120],[1240,275,110]])
    s.layer(1.5,blur=10,paint=0); s.sp('cabinet',2330,1120,820,br=.25).sp('barrels',60,1090,420,br=.25)
    s.meta.update(air='ember'); return s
@place
def inn():
    s=Sc('inn',(.058,.050,.070),amb=(.24,.23,.32),key=(.46,.54,.82),kd=(.5,.6)); s.layer(.12,paint=3); s.sky(*NIGHT,seed=18,stars=.7).moon(455,380,66); s.sp('conif_a',300,760,260,fog=.6,br=.3).sp('roofs',2000,700,160,fog=.6,br=.3)
    s.layer(.30,mist=[.42,650,190],fog=.12); s.tile('iwall',-60,2460,850,880,br=.45)
    for x in (420,1960): s.window(x,640,470,.12,br=.8)
    s.sp('bookshelf',1330,850,560,br=.55).sp('cabinet',1010,856,420,br=.5).sp('istairs',2290,852,760,br=.5,flip=True)
    s.layer(.50,mist=[.34,850,110]); s.light(700,600,420,WARM,1.1).light(1720,600,420,WARM,1.1)
    s.tile('ifloor',-80,2480,945,150,br=.55); s.rect(0,930,2400,1000,(.010,.010,.020),1,soft=5)
    s.sp('barrels',1220,888,230,br=.8).sp('table_set',720,900,300,em=1.4).sp('table_set',1730,900,300,flip=True,em=1.4)
    s.lamp(718,628,170,WARM,.55,.22).lamp(1732,628,170,WARM,.55,.26)
    for x,f,c in ((505,0,'watchman'),(925,1,'bastien'),(1520,0,'watchman')): s.put(s.fig(c,'idle',3,x,905,330,flip=f,rim=.30,eyes=0))
    s.extra('gone',s.fig('watchman','idle',8,1945,905,335,flip=True,rim=.30,eyes=.9),at=.58)
    s.dark().layer(.86,mist=[.22,960,70]); s.extra('swing',s.cutout('chandelier',1215,-70,330,hang=True,em=1.2,br=.7),px=1215,py=-90,amp=.034,sp=1.05,glow=[[1124,160,100],[1308,160,100],[1215,168,90]])
    s.layer(1.5,blur=10,paint=0); s.sp('barrels',210,1130,460,br=.25).sp('table_set',2220,1110,420,br=.28,em=0)
    s.meta.update(air='dust'); return s
@place
def crypt():
    s=Sc('crypt',(.044,.060,.092),amb=(.24,.30,.44),key=(.33,.40,.58),kd=(.1,.9)); s.layer(.12,paint=3); s.rect(0,0,2400,1000,(.012,.016,.030)); s.glow(1230,430,420,(.20,.30,.50),.55); s.sp('archway',1230,800,430,fog=.55,br=.8).sp('statue',1230,790,300,fog=.62,br=.7)
    s.layer(.26,mist=[.55,680,150],fog=.38); s.sp('wallcrypt',390,840,940,sq=1.).sp('wallcrypt',2080,840,940,flip=True); a=s.a; yy,xx=np.mgrid[0:H,0:W].astype(np.float32); hole=ss(8,-8,np.hypot((xx-1230)/205,np.minimum((yy-430)/250,0))*205-205); a*=1-hole[...,None]
    s.sp('archway',1230,850,720,sq=.92)
    s.layer(.46,mist=[.42,840,100],fog=.14); s.light(1230,560,520,(.55,.66,1.),.7).light(1560,700,360,WARM,1.2)
    for x in (560,860,1640,1940): s.sp('pillar',x,890,760,br=.95)
    s.earth(880,seed=5,c=(.012,.016,.026),top=(.08,.11,.17)); s.sp('altar',1230,902,230,em=1.2,br=.95).sp('grave_a',330,905,230,br=.7).sp('grave_b',2120,908,260,br=.7).lamp(1160,690,120,WARM,.5,.22).lamp(1302,690,120,WARM,.5,.18)
    s.shaft(1060,-20,1260,880,46,150,(.50,.64,1.),.36)
    s.extra('gone',s.fig('weeper','idle',0,1420,898,300,rim=.35),at=.60)
    s.dark().layer(.90,mist=[.30,950,80],fog=.03); s.sp('rootsv',520,-20,420,hang=True,br=.55).sp('rootsv',1900,-30,360,hang=True,br=.55,flip=True).sp('rubble',2010,1000,150,br=.5).sp('grave_c',620,1003,200,br=.45); s.earth(975,c=(.006,.008,.016),seed=8,top=(.04,.055,.09))
    s.layer(1.5,blur=10,paint=0); s.sp('pillar',120,1090,1180,br=.28).sp('chains',2230,-30,620,hang=True,br=.4)
    s.meta.update(air='drip',drip=[[980,905],[1500,900],[1760,915]]); return s
@place
def cistern():
    s=Sc('cistern',(.040,.066,.092),amb=(.25,.32,.44),key=(.36,.45,.66),kd=(.1,.9)); s.layer(.12,paint=3); s.rect(0,0,2400,1000,(.010,.017,.028)); s.glow(1200,360,520,(.16,.30,.42),.6)
    for x,h in ((760,330),(1010,370),(1420,350),(1700,320)): s.sp('house_c' if x%20 else 'house_b',x,690,h,fog=.66,br=.7,em=.35)
    s.layer(.26,mist=[.50,650,130],fog=.40)
    for x in (300,700,1110,1520,1930,2290): s.sp('pillar',x,705,800,br=.9)
    s.sp('house_b',500,705,430,em=.6).sp('house_c',1740,705,480,em=.6,flip=True); s.mirror(705,.62,(.55,.78,.95),6)
    s.layer(.46,wet=705/1000.,mist=[.34,780,90],fog=.12); s.light(1240,560,620,(.45,.68,.95),.42)
    s.sp('stairs_stone',880,760,330,br=1.).sp('stairs_stone',1370,770,260,br=.9,flip=True).sp('post',1905,775,330,br=.7).sp('wheel',1905,640,330,br=.85); s.mirror(764,.6,(.55,.78,.95),7)
    s.rect(0,764,2400,1000,(.010,.024,.036),lambda u,v:.35+.5*v,soft=2); s.shaft(1420,-20,1180,820,40,130,(.45,.72,.95),.34)
    s.layer(.88,mist=[.28,930,80]); s.extra('swing',s.cutout('chains',1560,-30,560,hang=True,br=.8),px=1560,py=-40,amp=.022,sp=.8); s.sp('boat',620,935,130,br=.7,flip=True).sp('post',2060,1000,520,br=.6); s.rect(0,925,2400,1000,(.005,.012,.020),lambda u,v:.55+.4*v,soft=8)
    s.extra('gone',s.fig('crawler','idle',0,1330,792,170,rim=.4,eyes=0),at=.62)
    s.layer(1.5,blur=10,paint=0); s.sp('pillar',80,1100,1200,br=.28).sp('rootsv',2150,-40,560,hang=True,br=.4)
    s.meta.update(air='drip',drip=[[1060,800],[1300,850],[1640,820],[820,870]]); return s
@place
def wood():
    s=outside('wood',(.050,.076,.112),amb=(.232,.315,.450),key=(.52,.68,.95)); s.layer(.08,paint=3).sky((.006,.014,.032),(.020,.044,.080),(.075,.120,.170),seed=9,clouds=.45).moon(1150,300,150)
    s.sp('mount',1500,730,300,fog=.85,br=.5); s.layer(.18,blur=1.5,half=True,mist=[.60,700,150],fog=.70); s.tile('conif_b',0,2400,780,330,br=.3)
    s.layer(.32,mist=[.60,790,130],fog=.50,sway=.35)
    for i,(n,x,h) in enumerate([('fir_a',300,760),('tree_b',620,700),('fir_c',880,640),('tree_d',1480,690),('fir_b',1720,780),('tree_c',2050,720)]): s.sp(n,x,850,h,flip=i%2,br=.9)
    s.rays(1150,300,150,.34); s.layer(.54,mist=[.46,870,100],fog=.18,sway=.6); s.light(1200,300,900,(.6,.30,.30),.35)
    for n,x,h,f in [('tree_a',420,960,0),('tree_e',1930,1000,1),('fir_a',2280,1010,0),('fir_c',90,980,1)]: s.sp(n,x,905,h,flip=f)
    s.earth(890,seed=12,c=(.010,.018,.026),top=(.09,.14,.19)); s.sp('log',1420,915,130,br=.9).sp('stump',760,915,110,br=.9).sp('fern',1100,915,70,br=.8).sp('shrub',1640,915,120,br=.8)
    s.extra('gone',s.fig('shade','idle',2,1270,905,330,rim=.30,eyes=1.),at=.66)
    s.dark().layer(.96,mist=[.30,960,80],sway=.8); s.sp('bush_a',540,1000,190,br=.45).sp('grass',980,1000,100,br=.4).sp('grass',1720,1003,110,br=.4,flip=True).sp('cross',2030,1000,210,br=.5); s.earth(972,c=(.005,.010,.016),seed=9,top=(.04,.06,.09))
    s.layer(1.6,blur=10,paint=0,sway=1.); s.sp('fg_trunk',150,1080,1200,br=.35).sp('fg_canopy_a',1980,-60,430,hang=True,br=.35).sp('fg_branch_a',620,-60,420,hang=True,br=.4)
    s.meta.update(air='leaf'); return s
@place
def chapel():
    s=outside('chapel',(.074,.092,.150),amb=(.285,.345,.510),key=(.66,.72,1.02),kd=(-.4,.75)); s.layer(.09,paint=3).sky(*NIGHT,seed=14,clouds=.5).moon(905,268,128); s.sp('mount',1500,740,300,fog=.84,br=.5)
    s.layer(.20,blur=1.4,half=True,mist=[.55,720,130],fog=.68); s.tile('conif_a',0,2400,790,250,br=.3)
    s.layer(.40,mist=[.55,820,110],fog=.24,sway=.1); s.sp('chapel',1470,860,800,em=.55,emt=(.55,.72,1.)).rays(905,268,128,.32); s.sp('tree_c',960,850,520,br=.9).sp('tree_d',2060,850,640,br=.9,flip=True); s.earth(842,seed=15,c=(.020,.028,.050),top=(.12,.16,.26)); s.glow(1545,560,150,(.45,.60,1.),.16)
    s.layer(.62,mist=[.42,900,90],fog=.06); s.earth(915,seed=17,top=(.10,.13,.22))
    for n,x,h,f in [('grave_a',520,210,0),('grave_b',760,290,0),('grave_c',1010,170,1),('cross',1240,230,0),('grave_a',1860,220,1),('statue',2110,380,0)]: s.sp(n,x,930,h,flip=f,rot=RNG.uniform(-4,4) if n!='statue' else 0)
    s.sp('gate',1330,935,0.01+430,br=.9) if 0 else s.sp('shrub',1560,930,110,br=.7)
    s.extra('gone',s.fig('weeper','idle',4,1430,925,245,flip=True,rim=.45),at=.6)
    s.layer(.96,mist=[.28,965,70]); s.extra('swing',s.cutout('bell',560,-90,300,hang=True,br=.42),px=560,py=-90,amp=.050,sp=1.1); s.sp('fg_fence',1960,1010,270,br=.45).sp('grass',900,1002,90,br=.4); s.earth(978,c=(.006,.009,.018),seed=10,top=(.045,.06,.10))
    s.layer(1.5,blur=10,paint=0,sway=.8); s.sp('fg_branch_b',2100,-60,520,hang=True,br=.35).sp('grave_b',120,1120,520,br=.28)
    s.meta.update(air='snow'); return s
@place
def dark():
    s=Sc('dark',(.034,.046,.078),amb=(.12,.15,.25),key=(.20,.26,.42),kd=(-.4,.7)); s.layer(.10,paint=3); s.rect(0,0,2400,1000,(.003,.005,.010)); s.glow(1200,520,360,(.10,.16,.30),.5)
    s.light(1200,560,300,(.6,.75,1.),1.); s.sp('bigdoor',1200,700,140,fog=.35,crop=(.225,.235,.775,1)); s.mirror(700,.7,(.6,.75,1.),3)
    s.layer(.26,mist=[.45,690,110],fog=.10); s.light(960,600,420,(.55,.70,1.),1.3); s.sp('bigdoor',905,745,250,br=.8,crop=(.225,.235,.775,1)); s.mirror(745,.65,(.6,.75,1.),4); s.glow(905,742,190,(.55,.72,1.),.34,ry=20)
    s.layer(.50,mist=[.30,820,100]); s.light(1330,560,640,(.60,.74,1.),1.2); s.sp('bigdoor',1500,825,470,br=.9,crop=(.225,.235,.775,1)); s.sp('bed',610,832,230,br=.55); s.mirror(828,.62,(.6,.75,1.),5); s.glow(1500,822,360,(.60,.76,1.),.55,ry=26); s.glow(1500,600,300,(.40,.52,.80),.16)
    s.extra('gone',s.fig('margaux','idle',3,1240,826,300,flip=True,rim=.30),at=.55)
    s.layer(.90,mist=[.20,950,70]); s.sp('table_set',2010,985,260,br=.30,em=.0,crop=(0,0,.30,1)); s.extra('swing',s.cutout('lantern',1050,-10,240,hang=True,br=.35,em=.0),px=1050,py=-260,amp=.05,sp=.7); s.rect(0,960,2400,1000,(.002,.003,.006),.8,soft=18)
    s.layer(1.5,blur=12,paint=0); s.sp('bigdoor',60,1160,1100,br=.12,crop=(.225,.235,.775,1)).sp('mirror',2330,1100,820,br=.14)
    s.meta.update(air='mote'); return s
@place
def stair():
    s=Sc('stair',(.058,.052,.080),amb=(.26,.25,.35),key=(.62,.50,.62),kd=(.4,.7)); s.layer(.10,paint=3); s.rect(0,0,2400,1000,(.016,.015,.030)); W3=win3()
    for x in (820,1200,1580): glasswin(s,W3,x,640,470,.55)
    s.layer(.24,mist=[.46,660,150],fog=.32); s.light(1200,300,900,(.8,.35,.40),.6); s.tile('wallcrypt',-60,2460,800,900,br=.55); a=s.a; yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
    for x in (820,1200,1580): h_=np.minimum((yy-330)/190,0); d=np.hypot((xx-x)/118,h_)*118-118; a*=1-(ss(5,-5,d)*ss(655,645,yy))[...,None]
    for x in (430,2010): s.sp('archway',x,800,640,br=.8)
    s.layer(.46,mist=[.34,830,110],fog=.08); s.light(1200,420,760,(.95,.40,.40),.8).light(700,560,420,WARM,.9).light(1700,560,420,WARM,.9)
    for x in (640,1010,1390,1760): s.sp('pillar',x,830,840,br=.95)
    for i in range(6): s.sp('stairs_stone',1200,905-i*0,1,al=0) if i>9 else None
    grandstair(s,1200,840); s.sp('statue',500,892,330,br=.9).sp('statue',1905,892,330,br=.9,flip=True)
    s.extra('gone',s.fig('elodie','idle',1,1200,672,150,rim=.5),at=.55)
    s.dark().layer(.86,mist=[.22,950,70]); s.extra('swing',s.cutout('chandelier',1200,-60,430,hang=True,em=1.3,br=.8),px=1200,py=-80,amp=.016,sp=.8,glow=[[1082,250,130],[1320,250,130],[1200,262,120]]); s.rect(0,930,2400,1000,(.006,.006,.014),lambda u,v:.4+.6*v,soft=20)
    s.layer(1.5,blur=11,paint=0); s.sp('pillar',130,1110,1260,br=.26).sp('pillar',2290,1110,1260,br=.26)
    s.meta.update(air='dust'); return s
def win3():
    i=cv2.imread(os.path.join(PR,'tex3','win_a.png'),-1).astype(np.float32); i/=i.max(); i=i[...,[2,1,0]+([3] if i.shape[2]==4 else [])]; return i
def glasswin(s,w,x,y,h,k):
    im=w[...,:3]*(w[...,3:] if w.shape[2]==4 else 1.); ww=int(h*im.shape[1]/im.shape[0]); im=cv2.resize(im,(ww,h),interpolation=cv2.INTER_AREA); s.over(np.concatenate([im*np.array([1.,.55,.60])*k,np.ones(im.shape[:2]+(1,),np.float32)],-1).astype(np.float32),x-ww/2,y-h)
def grandstair(s,x,y,n=11,w0=230,w1=560,h=21):
    """a wide stair seen from the front, light on every edge"""
    for i in range(n):
        u=i/(n-1); w=w0+(w1-w0)*u**1.2; yy=y-(n-1-i)*h+(u*20); c=np.array([.030,.028,.046])*(.6+.6*u); s.rect(x-w/2,yy,x+w/2,yy+h+30,c,1,soft=.8); s.rect(x-w/2,yy-1,x+w/2,yy+4,(.30*(.5+u*.4),.21*(.5+u*.4),.27*(.5+u*.4)),lambda p,q:(1-np.abs(p-.5)*1.4)*.9,soft=1.2)
@place
def redhouse():
    s=Sc('redhouse',(.070,.034,.052),amb=(.26,.20,.31),key=(.60,.40,.50),kd=(.4,.7)); s.layer(.12,paint=3).sky((.020,.012,.030),(.060,.022,.044),(.15,.050,.070),seed=33,stars=.5).moon(1270,360,120)
    s.sp('conif_a',1200,760,260,fog=.5,br=.3)
    s.layer(.28,mist=[.40,660,170],fog=.10); s.light(1230,430,620,(1.,.24,.20),.55); s.tile('iwall',-60,2460,850,900,br=.50,tint=(1.18,.74,.80)); s.window(1230,690,620,.10,br=.8,tint=(1.3,.7,.7)); s.sp('portrait_moon_1',1900,560,200,br=.35,em=0,tint=(1.1,.7,.7)).sp('mirror',560,570,230,br=.5)
    s.layer(.50,mist=[.26,860,100]); s.light(1230,480,760,(1.,.24,.20),.42).light(700,600,420,WARM,1.).light(1790,600,420,WARM,1.)
    s.tile('ifloor',-80,2480,950,150,br=.42,tint=(1.15,.72,.76)); s.rect(0,935,2400,1000,(.014,.006,.012),1,soft=5)
    for x in (330,905,1555,2110): s.sp('pillar',x,872,900,br=.8,tint=(1.08,.84,.90))
    s.sp('table_set',700,905,300,em=1.3).sp('desk',1800,900,300,em=1.3,br=.9); s.lamp(698,632,170,WARM,.5,.2).lamp(1712,625,150,WARM,.5,.24); s.shaft(1230,260,1230,930,120,430,(1.,.30,.26),.20)
    s.extra('gone',s.fig('corbeau','idle',0,1236,652,245,crop=(0,.75),rim=.2,melt=.10),at=.6)
    s.dark().layer(.86); s.extra('swing',s.cutout('chandelier',1230,-90,400,hang=True,em=1.2,br=.6),px=1230,py=-110,amp=.028,sp=1.0,glow=[[1120,195,110],[1342,195,110],[1230,206,100]])
    s.layer(1.5,blur=11,paint=0); s.sp('cabinet',120,1130,860,br=.24,tint=(1.3,.7,.7)).sp('iwindow',2320,1060,1040,br=.18,em=.0,tint=(1.6,.6,.6))
    s.meta.update(air='feather'); return s
@place
def roof():
    s=outside('roof',(.080,.066,.110),amb=(.29,.32,.48),key=(.80,.62,.80),kd=(.3,.8)); s.layer(.08,paint=3).sky((.010,.013,.034),(.030,.032,.072),(.110,.072,.120),seed=21,clouds=.6,stars=.6).moon(1290,330,210)
    s.sp('mount',620,790,280,fog=.76,br=.5).sp('mount',2080,800,270,fog=.76,br=.5,flip=True).sp('mount',1340,800,220,fog=.80,br=.5); s.layer(.22,blur=1.4,half=True,mist=[.60,770,130],fog=.6); s.tile('roofs',0,2400,850,260,br=.25)
    s.layer(.44,mist=[.50,870,120],fog=.22); s.light(1290,330,900,(.9,.30,.26),.35).rays(1290,330,210,.34)
    for n,x,h,f in [('house_a',430,900,0),('house_b',870,760,1),('house_c',1700,820,0),('house_a',2130,960,1)]: s.sp(n,x,1290,h,flip=f,br=.8,em=.6,emt=(1.,.74,.42))
    s.layer(.70,mist=[.36,960,90],fog=.04); s.tile('arch_street',-80,2480,985,190,br=.75,crop=(0,0,1,.185),em=0); s.sp('statue',905,826,230,br=.7).sp('statue',1690,826,230,br=.7,flip=True); s.extra('gone',s.fig('corbeau','idle',3,1290,826,250,rim=.5),at=.62)
    s.rect(0,950,2400,1000,(.010,.011,.022),lambda u,v:.3+.7*v,soft=20)
    s.layer(1.5,blur=11,paint=0); s.sp('house_b',60,1700,1300,br=.22,em=.2).sp('fg_branch_a',2100,-60,420,hang=True,br=.3)
    s.meta.update(air='feather',windy=1.7); return s
@place
def lake():
    s=outside('lake',(.088,.096,.150),amb=(.300,.330,.495),key=(1.05,.62,.62),kd=(.3,.85)); s.layer(.07,paint=3).sky((.012,.014,.036),(.040,.040,.080),(.15,.105,.150),seed=23,hz=.62,clouds=.45).moon(1330,300,180); s.sp('mount',1330,646,200,fog=.80,br=.6).sp('mount',520,640,260,fog=.74,br=.6).sp('mount',2100,648,240,fog=.74,br=.6,flip=True).tile('conif_a',0,2400,652,80,br=.3,fog=.72); s.mirror(640,.75,(.8,.8,1.),4,fade=.6)
    a=s.a; yy,xx=np.mgrid[0:H,0:W].astype(np.float32); v=np.clip((yy-640)/360,0,1); n=noise(W,H,900,41); st=cv2.resize(noise(W//6,H,60,42),(W,H)); ice=ss(640,642,yy); a[...,:3]*=1-ice[...,None]*.35; a[...,:3]+=(ice*(.05+.12*st*v+.05*n)*(1-.55*v))[...,None]*np.array([.62,.74,1.])
    path=ice*np.exp(-((xx-1330)/(70+190*v))**2)*(st**1.5)*.9; a[...,:3]+=path[...,None]*np.array([1.,.34,.27])
    s.rays(1330,300,180,.30); s.layer(.30,mist=[.50,650,80],fog=.30,wet=0); s.sp('pier',420,745,240,br=.9).sp('pier',600,745,240,br=.9,flip=True).sp('boat',820,752,80,br=.9).mirror(745,.4,(.8,.85,1.),5)
    s.extra('gone',s.fig('elodie','walk' if 'walk' in json.load(open(f'{PR}/data/ch_elodie.json'))['anims'] else 'idle',2,1290,760,120,rim=.4),at=.62)
    s.layer(.62,mist=[.40,840,90]); cracks(s,1330,850); s.sp('cross',1840,860,190,br=.9,rot=-4).mirror(858,.35,(.8,.85,1.),6)
    s.layer(.95,mist=[.30,950,80]); s.earth(955,c=(.030,.036,.062),seed=11,top=(.20,.24,.38),snow=.6); s.sp('grass',500,985,90,br=.6).sp('grass',2000,985,100,br=.6,flip=True)
    s.layer(1.5,blur=10,paint=0,sway=.7); s.sp('fg_branch_a',2060,-60,480,hang=True,br=.35).sp('tree_c',-20,1200,1500,br=.25)
    s.meta.update(air='blizzard',windy=1.5); return s
def cracks(s,x,y):
    r=np.random.default_rng(5); m=np.zeros((H,W),np.float32)
    def go(px,py,an,n,w):
        for i in range(n):
            q=(px+np.cos(an)*r.uniform(30,80),py+np.sin(an)*r.uniform(6,16)); cv2.line(m,(int(px),int(py)),(int(q[0]),int(q[1])),w,1 if w<.6 else 2,cv2.LINE_AA); px,py=q; an+=r.uniform(-.5,.5)
            if r.random()<.35 and w>.3: go(px,py,an+r.choice([-1,1])*r.uniform(.5,1.1),n-i,w*.6)
    for i in range(9): go(x,y,i*.7+r.uniform(-.2,.2),14,.8)
    g=cv2.GaussianBlur(m,(0,0),1.)+cv2.GaussianBlur(m,(0,0),7)*.8; s.a[...,:3]+=g[...,None]*np.array([.20,.24,.34]); s.a[...,3]=np.maximum(s.a[...,3],np.clip(g*.40,0,1))
@place
def road():
    s=Sc('road',(.046,.072,.108),amb=(.24,.33,.47),key=(.38,.52,.80),kd=(.2,.9)); s.layer(.10,paint=3); s.rect(0,0,2400,1000,(.010,.016,.030)); s.glow(1260,360,560,(.22,.38,.62),.65); s.tile('wallcrypt',-60,2460,840,940,br=.6,fog=.45); yy,xx=np.mgrid[0:H,0:W].astype(np.float32); s.glow(1260,420,420,(.22,.38,.62),.40); s.sp('archway',1260,800,470,fog=.5,br=.8)
    s.layer(.26,mist=[.52,690,140],fog=.40); s.sp('rocks_b',180,960,900,br=.8).sp('rocks_b',2300,960,940,br=.8,flip=True).sp('rocks_b',700,960,330,br=.8,flip=True).sp('rocks_b',1830,960,320,br=.8).earth(850,seed=26,c=(.012,.020,.034),top=(.08,.12,.19))
    for x in (560,1000,1540,2000): s.sp('rootsv',x,-30,520+(x%7)*20,hang=True,br=.8,flip=x%3==0)
    s.layer(.48,mist=[.40,860,100],fog=.12); s.light(1260,560,560,(.60,.76,1.),.8); s.earth(890,seed=25,c=(.010,.018,.030),top=(.09,.14,.21)); s.sp('pr_lectern',1260,900,270,br=.36,tint=(.72,.84,1.)).sp('bookshelf',820,905,360,br=.7).sp('bookshelf',1690,905,330,br=.7,flip=True).sp('rubble',1040,910,110,br=.8)
    s.shaft(1300,-20,1250,880,40,170,(.52,.72,1.),.42).lamp(1260,650,200,(.62,.78,1.),.38,.08)
    s.extra('gone',s.fig('shade','idle',5,1480,900,300,rim=.3,eyes=0,flip=True),at=.6)
    s.dark().layer(.92,mist=[.28,955,80]); s.sp('fern',700,1000,110,br=.5).sp('rocks_a',1980,1010,210,br=.5).earth(975,c=(.005,.009,.016),seed=8,top=(.04,.06,.09))
    s.layer(1.5,blur=10,paint=0,sway=.5); s.sp('rootsv',260,-60,760,hang=True,br=.4).sp('rootsv',2200,-60,640,hang=True,br=.4,flip=True)
    s.meta.update(air='page'); return s
@place
def death():
    s=Sc('death',(.030,.055,.085),amb=(.20,.30,.44),key=(.5,.65,.95),kd=(.0,.95)); s.layer(.08,paint=3); v=np.linspace(0,1,H,dtype=np.float32)[:,None]; xx=np.linspace(-1.2,1.2,W,dtype=np.float32)[None]; d=np.sqrt((xx*1.15)**2+(v*1.05)**2); g=np.exp(-(d/.62)**2); s.a[...,:3]=np.array([.004,.010,.020])+g[...,None]*np.array([.055,.135,.215]); s.a[...,3]=1
    # the hole above, and what is up there
    yy,x2=np.mgrid[0:H,0:W].astype(np.float32); n=noise(W,H,120,51); ho=ss(1.05,.86,np.hypot((x2-1240)/(300+60*n),(yy-34)/(92+30*n))); s.a[...,:3]=s.a[...,:3]*(1-ho[...,None])+ho[...,None]*np.array([.10,.15,.25]); s.meta["moon"]=[1290,50,34,0]; m=np.exp(-(np.hypot((x2-1290)/58,(yy-52)/34))**2*1.4); s.a[...,:3]+=m[...,None]*np.array([1.1,.24,.15])
    s.layer(.22,mist=[.35,420,260]); 
    r=np.random.default_rng(3); sh=np.zeros((H,W),np.float32)
    for i in range(13): x=1240+r.uniform(-330,330); cv2.fillPoly(sh,[np.array([[x-14,30],[x+14,30],[x+(x-1240)*1.5+90,980],[x+(x-1240)*1.5-90,980]],np.int32)],float(r.uniform(.3,1)))
    sh=cv2.GaussianBlur(sh,(0,0),18)*np.exp(-v*2.2); s.a[...,:3]+=sh[...,None]*np.array([.16,.30,.46]); s.a[...,3]=np.clip(sh*.45,0,1)
    s.layer(.42,mist=[.20,700,240]); ic=noise(W,H,170,55); e=ss(150+0,20,yy-80*ic+60*np.abs(xx)); ho=ss(.90,1.15,np.hypot((x2-1240)/(330+60*n),(yy-20)/(120+30*n))); A=e*ho; C=np.array([.030,.055,.090])+(noise(W,H,26,56)*.10*ho)[...,None]*np.array([.7,.9,1.2]); s.a[...,:3]=C*A[...,None]; s.a[...,3]=A
    s.layer(.60); s.extra('gone',s.fig('margaux','fall' if 'fall' in json.load(open(f'{PR}/data/ch_margaux.json'))['anims'] else 'air',0,1210,640,250,rim=.55,c=(.008,.016,.030)),at=.9,sink=60)
    s.layer(.95); s.sp('rocks_a',420,1040,260,br=.35,fog=.35).sp('rubble',2010,1030,190,br=.35,fog=.35).earth(985,c=(.004,.009,.016),seed=8,top=(.02,.045,.07))
    s.layer(1.5,blur=12,paint=0); s.sp('rocks_b',120,1220,620,br=.25).sp('rocks_b',2330,1220,560,br=.25,flip=True)
    s.meta.update(air='bubble',scarf=[1210,470]); return s
@place
def start():
    s=outside('start'); s.layer(.08,paint=3).sky(*NIGHT,seed=28,clouds=.42).moon(1500,268,150); s.sp('mount',760,700,330,fog=.82,br=.5).sp('mount',2080,712,300,fog=.80,br=.5,flip=True)
    s.layer(.20,mist=[.55,730,130],fog=.62); s.tile('conif_b',0,2400,765,150,br=.3); s.tile('roofs',620,2000,800,170,br=.4); s.sp('chapel',1790,800,330,em=.5,fog=.5,emt=(.6,.74,1.)).rays(1500,268,150,.26)
    for x,y in ((830,762),(1012,752),(1190,766),(1390,756),(1555,768)): s.glow(x,y,13,WARM,.9)
    s.layer(.46,mist=[.50,880,110],fog=.10,sway=.5); s.earth(905,amp=90,seed=30,top=(.10,.14,.23)); s.sp('tree_a',770,905,840,br=.95); s.light(985,640,420,WARM,1.5)
    s.extra('gone',s.fig('elodie','idle',0,1120,893,215,flip=True,rim=.45),at=.70)
    s.dark().layer(.62); s.extra('swing',s.cutout('lantern',985,560,110,hang=True,br=1.,em=1.6),px=985,py=430,amp=.085,sp=1.35,rope=[985,430],glow=[[985,628,190]])
    s.layer(.96,mist=[.30,960,80],sway=.6); s.sp('grass',520,1000,120,br=.45).sp('grass',1330,1003,110,br=.42,flip=True).sp('grave_a',1840,1000,190,br=.5).sp('cross',2060,1003,230,br=.5).earth(974,c=(.006,.010,.020),seed=9,top=(.05,.07,.115))
    s.layer(1.55,blur=10,paint=0,sway=.9); s.sp('fg_branch_b',2080,-60,470,hang=True,br=.35).sp('fg_grass',300,1090,240,br=.10)
    s.meta.update(air='snow'); return s
def girl():
    """the dark girl of the brightness test"""
    s=Sc('x',(0,0,0)); im,_=s.fig('elodie','idle',0,0,0,360,rim=0); i=np.zeros(im.shape[:2]+(4,),np.uint8); i[...,:3]=255; i[...,3]=(np.clip(im[...,3],0,1)*255).astype(np.uint8); cv2.imwrite(f'{T}/ls_girl.webp',i,[cv2.IMWRITE_WEBP_QUALITY,101])
