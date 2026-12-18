"""Deterministic New York foley. Procedural oscillators, seeded noise and delays, no recordings."""
from pathlib import Path
import subprocess
import numpy as np
from scipy import signal
from tools.score import add,blank,clock,noise,hiss,echo,ring,RATE,TAU
S=RATE
rng=np.random.default_rng(19790329)
unit=rng.uniform
sin=np.sin
exp=np.exp

def save(name,x,peak,rms,wrap=0):
    # Remove infrasound and avoid wasting space on high frequencies masked in the mix.
    x=signal.sosfilt(signal.butter(3,36,fs=S,btype='highpass',output='sos'),x,axis=0)
    if wrap:
        k=round(S*wrap)
        u=np.linspace(0,np.pi/2,k)[:,None]
        x[:k]=np.cos(u)*x[-k:]+np.sin(u)*x[:k]
        x=x[:-k]
    else:
        x[-2400:]*=np.linspace(1.,0.,2400)[:,None]
    x=signal.resample_poly(x,3,4,axis=0)
    x*=min(10**(rms/20)/x.std(),10**(peak/20)/np.abs(x).max())
    out=Path('audio')/(name+'.ogg')
    subprocess.run(['ffmpeg','-y','-hide_banner','-loglevel','error','-f','f32le','-ar','24000','-ac','2','-i','-',
                    '-c:a','libvorbis','-q:a','1.2' if wrap else '3','-fflags','+bitexact',str(out)],input=x.astype('<f4').tobytes(),check=True)
    print(name,round(len(x)/24000,4),out.stat().st_size,*(round(20*np.log10(f),1) for f in (np.abs(x).max(),x.std())))

def shape(t,length,attack=.04,release=.05):
    return np.sin(np.minimum(t/attack,1.)*np.pi/2)**2*np.sin(np.clip((length-t)/release,0.,1.)*np.pi/2)**2

def passby(wave,pan):
    return wave[:,None]*np.sqrt(np.stack((1.-pan,1.+pan),axis=1))

def horn(hz,d):
    # Dual snail horns with a brief voltage droop and a little brass rasp.
    t=clock(d+.12)
    y=0.
    for f,weight in [(hz,1.),(hz*1.206,.76)]:
        env=shape(t,d,.025,.039)
        phase=TAU*f*(t+.0025*exp(-t/.029)-.015*t*t)
        out=sin(phase)+.53*sin(2*phase+.3)+.29*sin(3*phase-.47)+.13*sin(4*phase+.32)+.095*sin(6*phase)
        y+=weight*env*(out+.028*noise(t,250,2000))
    return np.tanh(1.3*y)

def motor():
    t=clock(4.9)
    u=t-2.35
    pan=np.sign(unit(-1,1))*.77*np.tanh(u*1.25)
    weight=shape(t,4.9,.75,1.)/(1.+(u*1.16)**2)
    rpm=unit(71,130)*(1.+.072*np.tanh(-1.8*u)+.022*sin(t*3.54))
    phase=TAU*np.cumsum(rpm)/S
    engine=.65*sin(phase)+.45*sin(phase*1.5)+.49*sin(phase*2.)+.19*sin(phase*4.)+.14*sin(phase*6.)
    rubber=.85*noise(t,95,260)+.47*noise(t,268,1032)+.18*noise(t,1480,3560)
    return passby((engine+rubber)*weight,pan)

def city():
    # 16 bars of the 220 ms eighth-note score. Crossfade the street wash into itself.
    seconds=28.16+2.0
    t=clock(seconds)
    x=blank(seconds)
    mono=.46*noise(t,48,117)+.18*noise(t,111,264)
    for c in (0,1):
        x[:,c]+=mono+.31*noise(t,80,380)+.14*noise(t,360,1150)+.077*noise(t,1330,3380)
        x[:,c]*=(1.+.12*sin(t*.94+c*.5)+.092*sin(t*1.85+.5))
    # Low AC units and a distant transformer, rubbed rather than a hard mains sine.
    for n in (1,2,4):
        p=TAU*n*60*t+.077*sin(2.9*t)
        add(x,0,sin(p)*(.18+.06*sin(.86*t+n)),1/n,unit(-.4,.4))
    for at,level in [(0.,.57),(3.2,.51),(7.77,.74),(9.15,.39),(14.13,.68),(17.33,.29),(20.74,.68),(25.3,.28)]:
        add(x,at,motor(),level)
    # Pairs of honks, then space. Echo off the facing windows.
    taxis=blank(seconds)
    for at,f,d,level,pan in [(4.6,407,.178,.61,-.41),(4.88,406,.32,.63,-.4),
                             (13.94,361,.49,.35,.25),(22.15,433,.101,.49,.52),(22.38,436,.189,.58,.55)]:
        add(taxis,at,horn(f,d),level,pan)
    x+=echo(taxis,.69,1.61)
    # Unhurried, soft flugelhorn-like swells in E, B and D under the existing oud.
    phrase=blank(seconds)
    for at,f,d,a in [(6.96,329.628,1.15,.30),(8.26,293.665,.82,.22),(9.32,246.942,1.96,.33),
                     (17.28,246.942,1.7,.23),(19.03,164.814,2.22,.27),(24.64,329.628,1.4,.22)]:
        u=clock(d)
        breath=shape(u,d,.22,.48)*(.84+.08*sin(u*3.1)+.028*noise(u,10,56))
        phase=TAU*f/S*np.cumsum(1.+.0035*sin(2*np.pi*4.7*u)-.051*exp(-u/.077))
        note=breath*(sin(phase)+.64*sin(phase*2+.32)+.21*sin(3*phase)+.09*sin(4*phase)+.025*noise(u,450,1590))
        add(phrase,at,note,a,-.18)
    x+=echo(phrase,.53,2.04)
    save('city',x,-15,-30.5,2.)

def train():
    x=blank(5.)
    t=clock(5.)
    pan=.77*np.tanh((t-2.5)*.85)
    level=shape(t,4.9,1.04,1.35)*(.93+.07*sin(8.3*t))
    phase=TAU*np.cumsum(130.-11.*np.tanh(t*1.37-3.5))/S
    motor=.61*sin(phase)+.33*sin(2.9*phase)+.14*sin(4.5*phase)
    for c in (0,1):
        x[:,c]+=(noise(t,69,163)*.57+noise(t,187,551)*.33+noise(t,780,1770)*.2)*level
    x+=passby(level*(motor+noise(t,56,178)*.69+noise(t,299,710)*.35),pan*.74)
    # Axle pairs, with dry rail impacts and strongly damped metal ringing.
    for i in range(13):
        for off,gain in [(0.,1.),(.099,.63)]:
            at=.25+i*.348+off+unit(-.007,.007)
            g=level[round(at*S)]*gain
            for hz,life,factor in [(126,.076,1.66),(276,.059,.94),(660,.054,.89),(1163,.045,.35)]:
                add(x,at,ring(hz*unit(.98,1.02),life),g*factor,pan[round(at*S)])
            add(x,at,hiss(342,3614,.03),g*1.34,pan[round(at*S)])
    for at,d,f in [(.62,1.28,721),(2.3,1.78,559)]:
        u=clock(d)
        q=TAU*f/S*np.cumsum(1.-.082*u+.018*sin(10.6*u))
        wav=(sin(q)+.37*sin(2.07*q)+.41*noise(u,800,2300))*shape(u,d,.34,.46)
        add(x,at,wav,.38,pan[round(at*S)])
    save('rail',echo(x,.23,.98),-14,-27.7)

def phone():
    x=blank(1.95)
    # Alternating metal cups of a mechanical desk telephone, with hammer strikes.
    for i in range(41):
        at=.125+i*.032+unit(-.002,.002)
        pan=-.076 if i%2==0 else .076
        hz=874 if i%2==0 else 1102
        gain=unit(.56,1.)*min(1.,.37+i*.13)
        add(x,at,hiss(640,4380,.005,.00024),.23*gain,pan)
        for mode,vol,life in [(1.,1.,.066),(1.015,.37,.075),(1.848,.53,.083),(2.54,.38,.062),(3.68,.13,.041)]:
            add(x,at,ring(hz*mode,life),vol*gain,pan)
    save('ring',echo(x,.31,1.45),-15,-27.8)

def match():
    x=blank(1.11)
    # Scrape, snap, ignition and a small airy flame.
    t=clock(.15)
    scratch=noise(t,1950,8880)*(.56+.31*sin(TAU*(24*t+97*t*t)))
    add(x,0,scratch*shape(t,.15,.038,.015),.42,-.06)
    for at in [.031,.046,.073,.095,.111]:
        add(x,at,hiss(1209,6400,.008),unit(.19,.43))
    add(x,.122,hiss(610,5840,.016),.85)
    add(x,.123,ring(1140,.019,390),.57)
    add(x,.138,hiss(342,870,.091,.027),.48)
    add(x,.141,hiss(1918,6960,.185,.021),.49)
    add(x,.154,hiss(940,2100,.092,.029),.27)
    for at in (.224,.242,.261,.311,.399,.417,.547):
        add(x,at,hiss(2313,7890,.004),unit(.075,.22),unit(-.2,.2))
    save('match',echo(x,.17,.67),-12,-28.3)

def breaker():
    x=blank(1.71)
    # Fuse box contact drops and bounces. Mains buzz collapses as the current dies.
    for at,weight in [(.083,.75),(.134,1.),(.186,.36),(.239,.17)]:
        add(x,at,hiss(185,2818,.024),weight)
        add(x,at,ring(391,.048,242),weight)
        add(x,at,ring(170,.126,71),weight*1.31)
    u=clock(.915)
    ph=TAU*(107*u+18*u*u-33*u*u*u)
    add(x,.085,np.tanh(3.*sin(ph))*exp(-u*4.7),.92)
    for at in [.097,.103,.145,.156,.264,.287,.363]:
        add(x,at,hiss(870,7732,.014,.00026),unit(.44,.93),unit(-.33,.33))
    add(x,.156,ring(661,.249,98,.139),.69)
    add(x,.187,ring(1118,.168,96,.158),.37)
    save('breaker',echo(x,.37,1.19),-10.2,-24.6)

def puncture():
    # Short delayed pop under the report, a jet of air, then the axle settling.
    x=blank(1.43)
    add(x,.079,ring(202,.062,64,.033),.93)
    add(x,.082,hiss(410,2400,.03),.38)
    t=clock(1.16)
    pressure=shape(t,1.15,.039,.45)*exp(-t*2.15)
    flutter=1.+.18*sin(TAU*(27.*t-10.*t*t))+.07*noise(t,4,16)
    air=.49*noise(t,2890,8080)*exp(-t*1.7)+.38*noise(t,1120,3740)
    add(x,.093,pressure*flutter*air,.76)
    add(x,.407,ring(92,.094,65),.33)
    add(x,.412,hiss(138,540,.046),.14)
    save('puncture',echo(x,.18,.64),-7.8,-22.6)


def ladder():
    """The stop strikes the bracket, then the guides rattle against the wet rail."""
    x = blank(1.57)
    for at, strength in [(0.,1.), (.032,.55), (.154,.39), (.207,.21), (.290,.09)]:
        add(x, at, hiss(250, 2800, .027, .0004), .71*strength)
        add(x, at, hiss(2800, 8450, .014), .41*strength)
        add(x, at, ring(202, .079, 84), 1.54*strength)
        # Irregular, closely spaced pairs suggest two lengths of steel.
        for f, decay, gain in [(283,.136,.54), (618,.21,.26), (625,.159,.23),
                               (1382,.12,.21), (2011,.062,.17), (3145,.078,.096)]:
            add(x, at, ring(f, decay), strength*gain)
    add(x,.007,hiss(480,3800,.107,.034),.16)
    save('ladder', echo(x,.38,1.34), -8.2, -24.4)


if __name__=='__main__':
    city()
    train()
    phone()
    match()
    breaker()
    puncture()
    ladder()
