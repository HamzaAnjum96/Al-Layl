"""Rebuild the harbor score and effects with Python, NumPy, SciPy and FFmpeg.
All waveforms come from the note sequences and seeded noise below.
"""
from pathlib import Path
import subprocess
import numpy as np
from scipy import signal

ROOT = Path(__file__).resolve().parents[1] / "audio"
RATE = 32000
TAU = 2*np.pi
rnd = np.random.default_rng(60124)
rand = rnd.uniform


def clock(seconds):
    return np.arange(round(RATE*seconds)) / RATE


def blank(seconds):
    return np.zeros((round(RATE*seconds), 2))


def add(dst, start, wave, level=1., pan=0.):
    offset = round(start*RATE)
    n = min(len(dst)-offset, len(wave))
    if n <= 0:
        return
    mono = wave[:n, None] if wave.ndim == 1 else wave[:n]
    dst[offset:offset+n] += level * mono * np.sqrt([1-pan, 1+pan])


def noise(t, low, high):
    filt = signal.butter(2, (low, high), btype="bandpass", fs=RATE, output="sos")
    x = signal.sosfilt(filt, rnd.normal(size=len(t)))
    return x / x.std()


def hiss(low, high, decay, attack=.001):
    t = clock(decay*7)
    return noise(t, low, high) * np.exp(-t/decay) * (1-np.exp(-t/attack))


def sweep(freq, seconds, end=None, bend=.035):
    t = clock(seconds)
    if end is None:
        return TAU*freq*t
    return TAU*(end*t + (freq-end)*bend*(1-np.exp(-t/bend)))


def ring(freq, decay, end=None, bend=.035):
    t = clock(decay*6)
    return np.sin(sweep(freq, decay*6, end, bend))*np.exp(-t/decay)


def echo(x, amount, decay):
    """Irregular returns from the port walls, then a dissipating stereo tail."""
    t = clock(decay)
    mid = x.mean(axis=1)
    out = x.copy()
    for c in range(2):
        ir = (noise(t,120,3600)*np.exp(-7*t/decay)
              + .66*noise(t,2400,7600)*np.exp(-14*t/decay))
        ir *= 1-np.exp(-t/.027)
        ir[:int(.038*RATE)] = 0
        ir /= np.linalg.norm(ir)
        for delay,gain in [(.062,.38),(.119,-.31),(.22,.24),(.307,.19)]:
            ir[round((delay+rand(-.012,.012))*RATE)] += gain
        out[:,c] += amount * signal.fftconvolve(mid, ir)[:len(x)]
    return out


def save(name, x, peak_db, rms_db, wrap=0., seamless=False):
    x -= x.mean(axis=0)
    if wrap:
        n = round(wrap*RATE)
        a = np.linspace(0,np.pi/2,n)[:,None]
        x[:n] = np.sin(a)*x[:n] + np.cos(a)*x[-n:]
        x = x[:-n]
    elif not seamless:
        n = min(round(.085*RATE), len(x)//5)
        x[-n:] *= np.linspace(1,0,n)[:,None]
    x *= min(10**(rms_db/20) / x.std(), 10**(peak_db/20) / np.abs(x).max())
    subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y",
                    "-f","f32le","-ar",str(RATE),"-ac","2","-i","-",
                    "-c:a","libvorbis","-q:a","4","-fflags","+bitexact",
                    str(ROOT/(name+".ogg"))],input=x.astype("<f4").tobytes(),check=True)


def pitch(key):
    # E Hijaz. Ease the augmented second on the fretless neck.
    return 164.814 * 2**((key+{1:.135,4:-.155}.get(key % 12,0))/12)


def oud(key, slide=0., muted=False):
    """Paired strings struck a few milliseconds apart, with faster high modes."""
    f = pitch(key)
    t = clock(.96 if muted else 2.7)
    pick = rand(.116,.225)
    out = blank(len(t)/RATE)
    for course in range(1 if key < -7 else 2):
        u = np.maximum(0.,t-course*rand(.003,.006))
        tune = (.0015 if course else -.0015) + rand(-.00048,.00048)
        glide = slide*.059*np.exp(-u/.052)+.0042*np.exp(-u/.045)
        vibrato = .0021*np.sin(u*31)*(1-np.exp(-u/.46)) if key >= 4 else 0.
        phase = TAU*f/RATE*np.cumsum((1.+tune+glide+vibrato)*(u>0))
        body = np.zeros_like(t)
        for k in range(1,min(18,int(8400/f))):
            hz = f*k
            cavity = sum(g*np.exp(-.5*((hz-centre)/width)**2)
                         for centre,width,g in [(187,37,1.33),(305,74,1.5),
                                                (502,65,.85),(742,131,.73)])
            strength = (.87+cavity)*np.sin(np.pi*pick*k)/k**1.32
            damp = 1.35 + .44*k + .0003*hz + .00000051*hz**2
            ph = phase*k*np.sqrt(1.+.000025*k**2)
            body += strength*np.exp(-damp*u)*np.sin(ph+.12)
        body *= 1.-np.exp(-u/.0036)
        out += body[:,None]*([.88,1.] if course else [1.,.88])
    air = noise(t,900,3700)*.16 + noise(t,190,530)*.47
    out += (air*(1.-np.exp(-t/.0016))*np.exp(-t/.018))[:,None]
    if muted:
        out *= np.exp(-t[:,None]*11)
    out *= np.minimum(1., (t[-1]-t)/.13)[:,None]
    return out / np.sqrt(np.mean(out[:RATE//3]**2))


def drum(high):
    # Membrane and rim. An open bass stroke drops in pitch as the skin relaxes.
    x = blank(.81)
    f = 262 if high else 103
    d = .056 if high else .128
    for p,g in [(1,1.),(1.59,.48),(2.1,.32),(2.75,.16)]:
        add(x,0,ring(f*p*1.38,d/p,f*p,.021),g)
    add(x,0,hiss(650,6100,.013),.32 if high else .19)
    add(x,0,hiss(1900,8900,.055),.12 if high else .033)
    return np.tanh(x*1.17)*2.8


# Time in seconds, scale position above E3, force and optional bend.
MELODY = [
    (.21,-12,.75),(.32,-5,.41),(.82,0,.57),(2.13,8,.48),(2.47,7,.83,-.43),
    (3.53,5,.56),(4.15,4,.64),(6.7,1,.42),(7.12,0,.65,-.57),
    (10.28,-7,.67),(10.38,0,.34),(11.48,7,.49),(12.01,10,.64,-.86),
    (13.72,12,.69),(13.93,13,.29),(14.15,12,.52),(15.53,7,.47),
    (20.23,-12,.66),(20.61,-5,.44),(21.79,1,.46),(22.17,4,.67,-.73),
    (23.36,5,.46),(24.58,4,.43),(25.09,1,.51),(27.32,0,.53),
    (30.15,-2,.54),(30.28,5,.38),(31.09,8,.50),(32.33,7,.46,-.9),
    (34.13,-7,.61),(34.73,0,.35),(35.94,5,.49),
    (39.82,-12,.70),(40.13,0,.38),(41.12,12,.74,-.82),(42.28,13,.52),
    (44.17,16,.73,-.56),(44.48,17,.49),(44.92,16,.37),(46.17,12,.59),
    (50.11,7,.53),(50.94,8,.47),(51.24,10,.62,-.71),(52.89,7,.54),
    (54.32,-7,.66),(54.39,0,.44),(55.11,4,.50),(56.13,5,.36),
    (60.21,-12,.75),(60.32,-5,.49),(61.87,0,.55),(63.14,7,.68,-.46),
    (64.65,5,.58),(66.1,4,.46),(66.73,1,.41),(67.42,0,.54),
    (73.01,-5,.53),(73.12,0,.35),(73.91,1,.36),(74.84,0,.49)]


def music():
    x = blank(81)
    for start,key,vel,*slide in MELODY:
        add(x,start,oud(key,slide[0] if slide else 0.),vel,rand(-.11,.11))
    low, high = drum(False), drum(True)
    for bar in [1,2,3,5,6,7,8,10,11,12,14,15,16]:
        base = .21+bar*4
        for off,hit,g in [(0,low,.21),(1.51,high,.117),(2.27,high,.079),(3.,low,.14)]:
            add(x,base+off+rand(-.016,.016),hit,g,rand(-.28,.28))
    # The low bowed note swells under the gaps, leaving the plucks clear.
    t = clock(10)
    for key,start in [(-12,.03),(-7,10.),(-12,19.),(-2,28.8),(-12,39.),(-7,49.),(-12,59.)]:
        phase = TAU*pitch(key)*t + .33*np.sin(11*t)
        bow = np.sin(phase)+.52*np.sin(2*phase)+.23*np.sin(3*phase)
        bow *= np.sin(np.pi*t/10)**2
        add(x,start,bow,.176,rand(-.2,.2))
    save("oud",echo(x,.45,4.2),-11,-28)

    # In pursuit the bass pattern pushes forward in groups of three, three, two.
    period = .22
    bars = 16
    x = blank(period*8*bars + 2.)
    keys = [-12,-12,-12,-11,-12,-12,-7,-5,-12,-12,-12,-11,-7,-7,-5,-5]
    stabs = {k:oud(k,muted=True) for k in set(keys+[0,1,4,5,7,8])}
    for b,key in enumerate(keys):
        start = b*period*8
        for j in (0,3,6):
            off = start+j*period
            add(x,off,low,.74 if j==0 else .56)
            add(x,off+.015,stabs[key],.55 if j==0 else .46)
        for j in ([2,4,5,7,7.5] if b%4==3 else [2,4.5,7]):
            add(x,start+j*period+rand(-.01,.01),high,rand(.21,.44),rand(-.31,.31))
        for j in range(8):
            add(x,start+j*period,hiss(2900,9900,.045),rand(.09,.22),.39)
        if b%4 in (1,2):
            notes = [7,8,7,4] if b%4==1 else [5,4,1,0]
            for j,k in enumerate(notes):
                add(x,start+period*(j*2+.5),stabs[k],.45,-.24)
    # Fold the last drum decay into the downbeat. A crossfade through a
    # blank tail would make the first beat disappear on every alarm.
    x = echo(x, .267, 1.71)
    x[:2*RATE] += x[-2*RATE:]
    save("pursuit", x[:-2*RATE], -9, -23.5, wrap=0., seamless=True)


def gull():
    t = clock(1.05)
    f = rand(755,920)*(.77+.37*np.sin(t*3.36)+.016*np.sin(t*42))
    phase = TAU/RATE*np.cumsum(f)
    cry = np.sin(phase)+.42*np.sin(2.043*phase)+.11*noise(t,800,2300)
    return cry * np.exp(-((t-.42)/.231)**2)


def harbor():
    t = clock(45)
    x = blank(45)
    # Long shore swells, then shorter choppy reflections against the wharf.
    air = noise(t,77,490)*(.59+.114*np.sin(.721*t))
    for i in range(2):
        wash = noise(t,224,1562)*(.54+.22*np.sin(1.154*t+.76*i))
        x[:,i] = air + wash + .065*noise(t,1370,3900)
    for _ in range(91):
        onset = rand(0,44.3)
        pan = rand(-.92,.92)
        add(x,onset,hiss(190,810,rand(.061,.31),.033),rand(.11,.48),pan)
        for i in range(6):
            f = rand(243,1083)
            add(x,onset+rand(0,.39),ring(f,.023,1.28*f),rand(.067,.29),pan)
    for start,pan in [(3.1,.29),(4.13,.21),(18.4,-.72),(19.81,-.43),(33.01,.51)]:
        add(x,start,gull(),rand(.316,.51),pan)
    save("harbor",echo(x,.27,2.1),-15,-31,2)


def hit(x, at, tone, strength, pan=0., sustain=.034, metal=False):
    """A short impact excites a band of noise and inharmonic narrow modes."""
    add(x,at,hiss(1200,11300,.008,.00016),strength*.74,pan)
    add(x,at,hiss(tone*.75,min(12900,tone*2.78),sustain*.81,.00018),strength*.87,pan)
    for ratio,g in [(1.,.69), (1.531,.47), (2.34,.26), (3.57,.22)]:
        f = tone*ratio
        if f>13600:
            continue
        add(x,at,ring(f,sustain/ratio,f if metal else f*.89),g*strength,pan)


def latch(x,at,f,g):
    # Irregular contact times of the latch and two steel stops.
    for offset,amount in [(0.,1.),(.004,.44),(.009,.27)]:
        add(x,at+offset,hiss(f,11800,.006,.00016),g*amount,-.07)
        add(x,at+offset,hiss(111,f,.011,.00011),g*amount*.67,.07)
    for ratio in (1.,1.311,2.691):
        add(x,at,ring(f*ratio,.019),g*.31,.18)


def gun():
    x = blank(2.94)
    # A short pressure crack followed by the slower, low-frequency report.
    add(x,0,hiss(2700,13100,.018,.00016),1.3)
    add(x,.001,hiss(138,7900,.064,.00039),2.)
    add(x,.002,hiss(72,1100,.109),1.86)
    add(x,.002,ring(425,.102,71,.012),1.98)
    add(x,.008,ring(214,.148,55,.011),1.59)
    add(x,.019,hiss(104,833,.182),.73)
    add(x,.023,hiss(1760,9971,.029),.61)
    # Keep the attack, then retreat before the impact speaks. Do this in
    # sample time, so a dropped graphics frame never shifts the impact.
    t = clock(len(x)/RATE)
    direct = np.tanh(x*.68) * np.exp(-np.maximum(t-.021, 0.) / .027)[:, None]
    x = direct.copy()
    # Reflections travel down both sides of the canal at different delays.
    roll = signal.butter(2,3310,fs=RATE,output="sos")
    for delay,level,pan in [(.195,.194,.5),(.279,.16,-.71),(.401,.123,.6),
                            (.501,.082,-.39),(.753,.064,.54),(1.08,.041,-.52)]:
        direct = signal.sosfilt(roll,direct,axis=0)
        add(x,delay,direct,level,pan)
    hit(x,.284,1750,.165,-.2,.037,True)
    direct = echo(x, .37, 3.26)
    window = np.interp(t, [0.,.04,.074,.143,.26], [1.,1.,.37,.42,1.])
    save("shot", (direct*window[:, None])[:round(1.77*RATE)], -7.5, -20.)

    x = blank(.89)
    for at,f,g in [(0,788,.72),(.046,1253,.5),(.119,521,.86),(.188,2230,.31),
                   (.31,992,.24),(.441,714,1.),(.474,1411,.87),(.545,551,.47)]:
        latch(x,at,f*1.92,g)
    for start,band in [(.051,1246),(.318,2021)]:
        add(x,start,hiss(band,6837,.042,.015),.382,-.25)
        for j in range(9):
            add(x,start+j*.009,hiss(1134,3098,.008),.14,-.25)
    add(x,.461,hiss(150,760,.032),.781)
    # Keep the last click clear of the next shot at the .62s recovery.
    final = echo(x, .18, 1.33)
    save("bolt", signal.resample_poly(final, 5, 9, axis=0), -15., -27)

    x = blank(.43)
    add(x,0,hiss(190,1150,.049,.017),.49)
    add(x,.03,hiss(1140,6960,.031,.018),.23)
    latch(x,.089,1193,.64)
    latch(x,.119,2298,.41)
    save("scope",x,-15,-28)
    x = blank(.178)
    latch(x,0,932,.78)
    latch(x,.029,1969,.37)
    save("click",x,-17,-31)


def impact(name, x, peak_db, rms_db, delay=.073):
    # The dry report spans the first 60 ms. Stage reflections arrive next.
    # A little soft clipping limits hard single-sample glass spikes.
    scale = max(1.e-6, np.abs(x).max())
    colored = np.tanh(1.87*x/scale)
    colored[:20] *= np.linspace(0., 1., 20)[:, None]
    save(name, np.pad(colored, ((round(RATE*delay), 0), (0, 0))), peak_db, rms_db)


def materials():
    x = blank(1.74)
    add(x,0,hiss(514,12343,.032),.82)
    hit(x,.002,511,1.,.06,.219,True)
    hit(x,.002,921,.41,-.17,.116,True)
    add(x,.047,ring(2278,.19,1316,.146),.203,.49)
    add(x,.052,ring(1476,.21),.34)
    impact("metal",echo(x,.4,2.14),-10,-25)

    for ceramic in [True,False]:
        x = blank(1.8)
        f = 1180 if ceramic else 2151
        hit(x,0,f,.942,0.,.064,True)
        add(x,0,hiss(f,10700,.056),.62)
        add(x,.024,hiss(f*1.3,12500,.126,.014),.39)
        for j in range(38 if ceramic else 69):
            strength = rand(.032,.339)
            pan = rand(-.617,.617)
            p = rand(.73,2.83)*f
            delay = .046+.61*rand(0,1)**2.1
            duration = rand(.011,.04) if ceramic else rand(.029,.113)
            hit(x,delay,p,strength,pan,duration,True)
            hit(x,delay+rand(.065,.202),p,.34*strength,pan,duration,True)
        if ceramic:
            add(x,.004,ring(248,.088,137),.76)
        if ceramic:
            add(x,.013,ring(345,.132,247),1.46)
        else:
            add(x,.015,ring(2519,.233),.67)
            add(x,.041,ring(2853,.147),.45)
        hit_field = echo(x, .32, 1.55)
        roll = signal.butter(2, 8100, fs=RATE, output="sos")
        impact("pot" if ceramic else "glass",signal.sosfilt(roll,hit_field,axis=0),-11.5,-26)

    x = blank(.98)
    for i in range(13):
        add(x,rand(0,.127),hiss(840,5947,.012),rand(.07,.31),rand(-.3,.3))
    add(x,.128,hiss(510,9400,.029),1.22)
    add(x,.127,hiss(98,684,.031,.00022),1.51)
    add(x,.15,hiss(1140,2430,.089),.224,.39)
    # The line whips back to its anchor as the fibers spring apart.
    add(x,.127,ring(698,.079,254,.041),.93)
    impact("rope",echo(x,.27,1.46),-9.7,-26,delay=.0)

    x = blank(2.31)
    add(x,0,ring(143,.162,51),2.)
    add(x,0,hiss(81,974,.113),1.47)
    for at,level in [(0,1.),(.039,.87),(.097,.41),(.241,.38),(.321,.27)]:
        hit(x,at,rand(166,291),level,.1,.066)
        add(x,at,hiss(410,3781,.043),level*.61)
    for _ in range(19):
        hit(x,rand(.091,.741),rand(246,610),rand(.06,.23),rand(-.5,.5))
    save("crate",echo(np.tanh(.74*x),.41,2.76),-8.6,-22)

    x = blank(1.98)
    add(x,0,hiss(74,1109,.154),1.24)
    add(x,.071,hiss(386,5911,.231,.059),.89)
    for _ in range(188):
        when = .026+rand(0,1)**1.37*1.147
        pan = rand(-.92,.92)
        f = rand(207,1661)
        add(x,when,ring(f,.017,1.51*f),rand(.021,.197),pan)
        add(x,when,hiss(1381,8307,.011),rand(.047,.263),pan)
    impact("water",echo(x,.223,1.69),-12,-25)

    for stone in [True,False]:
        x = blank(1.11)
        add(x,0,hiss(135,8120,.042),.88)
        hit(x,0,367 if stone else 162,1.,0.,.029)
        for i in range(13):
            onset = rand(.02,.47)
            hit(x,onset,rand(480,1210) if stone else rand(202,357),
                rand(.091,.22),rand(-.346,.346),.024)
        if stone:
            add(x,.008,ring(2105,.074,820,.094),.51)
        else:
            add(x,.015,ring(242,.084,150,.051),.82)
        impact("stone" if stone else "wood",echo(x,.34,1.89),-11,-27)

    x = blank(.9)
    add(x,0,hiss(80,570,.081),1.)
    add(x,0,ring(171,.073,67),1.76)
    add(x,.043,hiss(361,3210,.122,.027),.358)
    impact("body",echo(x,.187,1.55),-13,-26)

    x = blank(.74)
    for i in range(37):
        add(x,rand(.002,.442),hiss(839,8382,rand(.008,.029)),rand(.09,.35),rand(-.69,.69))
    add(x,.045,hiss(101,893,.132,.049),.526)
    # The wax seal cracks once, followed by the torn sheet fluttering.
    add(x, .003, ring(865, .028, 396), .55)
    add(x, .009, hiss(2011, 5409, .027), .29)
    impact("paper",x,-11,-26)


def shimmer(x, at, key, level):
    # A soft brass plate resonates above the paired strings.
    for ratio, gain, decay in [(1.,.7,.46),(2.012,.27,.38),(2.86,.15,.24),(4.14,.09,.22)]:
        tone = ring(pitch(key)*ratio, decay)
        tone *= 1.-np.exp(-clock(decay*6)/.007)
        add(x, at, tone, gain*level, rand(-.3,.3))


def signals():
    # A far harbor alarm answers the first impact. Boots in the scene are
    # already synchronized to animated steps, so leave them their own space.
    x = blank(1.68)
    for at, level in [(.324,.93),(.534,.66)]:
        for f,g in [(657,.83),(1009,.31),(1774,.162)]:
            add(x,at,ring(f,.237),g*level)
        add(x,at,hiss(962,4920,.027),.23*level)
    save("alert",echo(x,.37,1.85),-16,-30.)

    # Attack just after the effects. Land the final note when the outcome
    # opens, leaving room above it for a first-time discovery.
    x = blank(3.86)
    add(x, .24, drum(False), .47)
    for at,key,gain in [(.24,-12,.58),(.313,-5,.47),(.428,0,.73),
                         (.709,4,.56),(.836,7,.56),(1.04,12,.9),(1.075,7,.34)]:
        add(x,at,oud(key),gain,rand(-.24,.24))
    add(x,1.04,drum(False),.46)
    shimmer(x,1.03,24,.95)
    save("win",echo(x,.46,2.62),-9,-23.5)

    x = blank(3.32)
    for at,key,slide in [(.246,5,.09),(.438,4,.31),(.782,1,.59),(.97,-12,.74)]:
        add(x,at,oud(key,slide),.67)
    add(x,.93,ring(119,.47,72,.48),1.62)
    add(x,.932,hiss(60,368,.31),.57)
    add(x,.951,drum(False),.42)
    save("lose",echo(x,.37,2.4),-11,-25.5)

    # A case stamp is awarded only for a new success path.
    x = blank(2.15)
    hit(x,.58,284,.74,sustain=.039)
    for at,k in [(.58,24),(.669,31),(.776,36)]:
        shimmer(x, at, k, .81)
    save("seal",echo(x,.36,1.68),-14,-29.)

    x = blank(.67)
    latch(x,0.,1834,.37)
    shimmer(x,.012,19,.82)
    shimmer(x,.084,24,.66)
    save("ready",echo(x,.16,1.09),-18,-29.5)


def rooftop():
    # Warm wind between crenellations. Air whistles through two narrow
    # shutters while sand crosses the roof in short diagonal gusts.
    t = clock(22.)
    x = blank(22.)
    air = noise(t,98,489) * (.48+.15*np.sin(.79*t))
    for ch in range(2):
        breeze = noise(t,331,1146)*(.38+.17*np.sin(1.51*t+ch*.65))
        hiss_band = noise(t,1717,5200)*(.094+.03*np.cos(1.19*t+ch*.83))
        x[:,ch] = air + breeze + hiss_band
    for f, at, pan in [(322,1.8,-.32),(498,6.,.45),(241,12.4,-.64),(317,18.1,.42)]:
        u = clock(3.78)
        gust = np.sin(np.pi*u/3.78)**2
        phase = TAU*f/RATE*np.cumsum(1.+.063*gust+.009*noise(u,1.4,6.7))
        add(x,at,gust*(np.sin(phase)*.126+noise(u,f*.95,f*1.22)*.36),1.,pan)
        for off in rand(0.,3.78,121):
            add(x,at+off,hiss(2200,7400,.003),rand(.07,.38),off*.47-.89)
    for at in (4.5,12.8,16.1):
        # Two distant calls from the swifts gliding over the roofs.
        for j in range(2):
            u = clock(.31)
            f = 1680 + rand(570,830)*np.cos(10.1*u+j*.41)
            add(x,at+j*.34,np.sin(TAU/RATE*np.cumsum(f))*np.sin(np.pi*u/.31)**3,.088,.43)
    save("wind", echo(x,.26,2.04), -16,-31.5,wrap=2.)

    # Warning rises twice and leaves room to hear the shutter failing.
    x = blank(.715)
    for at in (0.,.195):
        add(x,at,ring(349,.071,448,.045),.63)
        add(x,at,ring(704,.094,858,.048),.34)
        add(x,at,hiss(140,761,.023),.27)
    save("detected", echo(x,.24,.96),-13.,-26.)

    x = blank(1.46)
    add(x,.091,ring(730,.36,53,.218),1.1)
    add(x,.095,ring(1440,.268,139,.18),.36)
    for at, force in [(.092,.53),(.14,.41),(.179,.56),(.334,.35),(.429,.21)]:
        add(x,at,hiss(1596,7400,.018,.0002),force)
        add(x,at,ring(281,.036,86),force)
    save("blackout", echo(x,.286,1.42),-12.,-26.)


if __name__ == "__main__":
    ROOT.mkdir(exist_ok=True)
    music()
    harbor()
    gun()
    materials()
    signals()
    rooftop()
