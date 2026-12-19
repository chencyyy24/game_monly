"""《生活费是真的不够花》配乐及拟音源。纯合成，无外部录音、采样或素材。
在工程根目录运行 python tools/score.py 即可重建。依赖 numpy、scipy、soundfile。
"""
from pathlib import Path
import math
import numpy as np
from scipy import signal
import soundfile as sf

SR = 44100
OUT = Path(__file__).resolve().parents[1] / "audio"
OUT.mkdir(exist_ok=True)
R = np.random.default_rng(307)
pi2 = 2 * np.pi


def seconds(n):
    return np.arange(round(SR*n), dtype=float) / SR


def hz(midi):
    return 440 * 2**((midi-69)/12.0)


def band(y, lo, hi):
    return signal.sosfilt(signal.butter(2, [lo, hi], fs=SR, btype="bandpass", output="sos"), y)


def env(t, rise, fall):
    return (1-np.exp(-t/rise))*np.exp(-t/fall)


def noise(t, lo=100, hi=6000):
    y = band(R.normal(size=len(t)), lo, hi)
    return y / max(y.std(), .001)


def voice(pitch, length, kind="key"):
    # 电琴、木吉他、八音盒和拨弦贝斯各有独立的泛音与释放包络。
    duration = min(6.0, length + (1.55 if kind != "bass" else .16))
    t = seconds(duration)
    f = hz(pitch)
    phi = pi2*f*t
    vibe = .045*np.sin(pi2*4.7*t+.2)*np.minimum(1,t*.8)
    if kind == "bass":
        y = np.sin(phi)+.36*np.sin(2*phi)*np.exp(-t*3)+.12*np.sin(3*phi)*np.exp(-t*6)
        y *= env(t,.008,1.2)*np.exp(-np.maximum(0,t-length)*32)
    elif kind == "key":
        mod = .40*np.sin(2.002*phi)*np.exp(-t*4.6)
        y = .58*np.sin(phi+mod)+.42*np.sin(phi*1.00175+vibe)
        y += .23*np.sin(phi*2.0004)*np.exp(-t*1.6)+.085*np.sin(phi*3.005)*np.exp(-t*3)
        y *= env(t,.009,1.22)*np.exp(-np.maximum(0,t-length)*4)
    elif kind == "guitar":
        y = sum(v*np.sin(phi*n*(1+.000024*n*n))*np.exp(-t*(1.35+n*.63))
                for n,v in enumerate([0,1,.51,.19,.05,-.12,-.08,-.06,.04,.01]))
        y += .058*noise(t,530,5100)*np.exp(-t*98)
        y *= (1-np.exp(-t/.003))*np.exp(-np.maximum(0,t-length)*8)
    elif kind == "bell":
        y = np.sin(phi)+.12*np.sin(phi*2.003)*np.exp(-t*3)
        y += .15*np.sin(phi*3.98)*np.exp(-t*6)+.082*np.sin(phi*6.001)*np.exp(-t*8)
        y *= env(t,.004,.64)*np.exp(-np.maximum(0,t-length)*1.5)
    else:
        y = .5*np.sin(phi+vibe)+.5*np.sin(phi*.998+vibe)+.16*np.sin(2*phi)*np.exp(-.64*t)
        y *= env(t,.19,3.0)*np.exp(-np.maximum(0,t-length)*2)
    return y


def kit(k):
    t = seconds(.44)
    if k == "kick":
        return np.sin(pi2*(53*t+1.6*(1-np.exp(-t*55)))) * env(t,.001,.087)
    if k == "brush":
        return (noise(t,970,7400)*.37 + .63*np.sin(pi2*t*203)*np.exp(-t*29))*env(t,.002,.052)
    return (.26*noise(t,5400,10500)+.1*np.sin(pi2*7100*t))*env(t,.001,.028)


class Tape:
    def __init__(self, length, loop=True):
        self.y = np.zeros((round(length*SR),2),dtype=np.float32)
        self.loop = loop

    def add(self, start, y, amp, pan=0):
        x = round(start*SR)
        if self.loop:
            x %= len(self.y)
        block = np.asarray(y[...,None]*amp*np.sqrt([1-pan,1+pan]), dtype=np.float32)
        width = min(len(block),len(self.y)-x)
        self.y[x:x+width] += block[:width]
        if self.loop and width < len(block):
            self.y[:len(block)-width] += block[width:]

    def finish(self, name, gain, reverb=.1, delay=0, rms=None):
        if delay:
            self.y += .115*np.roll(self.y[:,::-1],round(delay*SR),axis=0)
        if reverb:
            for channel in (0,1):
                t = seconds(1.3)
                impulse = band(R.normal(size=len(t)),120,5600)*env(t,.018,.27)
                impulse /= np.linalg.norm(impulse)
                echo = signal.oaconvolve(self.y[:,channel],impulse)
                if self.loop:
                    echo[:len(t)-1] += echo[len(self.y):]
                self.y[:,channel] += echo[:len(self.y)]*reverb
        if not self.loop:
            tail = round(.045*SR)
            self.y[-tail:] *= np.linspace(1,0,tail)[:,None]
        target = gain / np.abs(self.y).max()
        if rms is not None: target = min(target,rms / np.sqrt(np.mean(self.y**2)))
        self.y *= target
        # libsndfile 的某些 Windows 版本在单次写入长 Vorbis 流时会溢出。
        with sf.SoundFile(OUT / (name+".ogg"),"w",SR,2,format="OGG",subtype="VORBIS") as dst:
            for start in range(0,len(self.y),4096):
                dst.write(self.y[start:start+4096])
        print(name, "sec", round(len(self.y)/SR,2), "peak", round(float(abs(self.y).max()),3),
              "rms",round(float(np.sqrt(np.mean(self.y**2))),3),flush=True)


# 根音与右手和弦。日间两段 8 小节，变奏重复，夜间用另一条 6/8 旋律。
CHORDS = {
    "F":(41,[57,60,64,67]), "Em":(40,[55,59,62,67]), "Am":(45,[55,60,64,71]),
    "Dm":(38,[57,60,64,65]), "G":(43,[53,57,59,62]), "C":(36,[55,59,62,64]),
    "A":(45,[55,61,64,69]), "G4":(43,[53,57,60,62]), "Bb":(46,[57,62,65,69]),
    "Fm":(41,[56,60,63,67]), "C3":(40,[55,60,62,67])
}
BRIGHT = [
    [(0,76,1), (1.5,79,.45), (2,81,.8), (3,79,.8)],
    [(0,76,2.0), (2.5,72,.35), (3,74,.8)],
    [(0,76,.8), (1,72,.6), (2.5,71,.4), (3,69,.8)],
    [(.5,72,.75), (1.5,76,.45), (2,79,1.5)],
    [(0,77,.9), (1,76,.48), (1.5,74,1), (3,69,.7)],
    [(0,71,1), (1.5,74,.47), (2,79,1.1), (3.5,77,.4)],
    [(0,76,1.2), (1.5,74,.45), (2,72,1.7)],
    [(2,67,.7), (3,69,.43), (3.5,72,.3)],
    [(0,76,1.15), (1.5,79,.45), (2,81,1.55)],
    [(.5,84,.83), (1.5,81,.43), (2,79,1.55)],
    [(.5,76,.86), (1.5,79,.47), (2,76,.85), (3,74,.89)],
    [(0,73,.6), (1,76,1.55), (3,69,.8)],
    [(0,72,.84), (1,77,.44), (1.5,76,.43), (2,74,1.6)],
    [(0,71,.91), (1,74,.95), (2.5,67,.39), (3,71,.6)],
    [(0,72,2.2), (3,67,.42), (3.5,69,.4)],
    [(0,72,1.44), (2.5,74,.4), (3,76,.8)]
]
DAY = [
    [(.5,72,.75),(1.5,74,.35),(2,76,1.3)], [(0,79,.8),(1,76,.45),(1.5,74,1.23)],
    [(0,72,1.1),(1.5,69,.83),(3,67,.7)], [(.5,64,.9),(2.5,67,.8)],
    [(.5,69,.45),(1,72,1.1),(2.5,76,.4),(3,77,.7)], [(0,76,.86),(1,74,.82),(2.5,71,.4),(3,67,.62)],
    [(0,72,1.8),(2,74,.5),(3,72,.8)], [],
    [(0,69,.92),(1.5,72,.45),(2,76,1.32)], [(0,74,.78),(1,72,.84),(2.5,67,.95)],
    [(0,71,.5),(1,74,1.45),(3,76,.69)], [(.5,79,.81),(2.5,76,.82)],
    [(0,77,1.12),(1.5,76,.33),(2,74,1.46)], [(0,72,1.3),(2,71,.76),(3,67,.85)],
    [(0,64,1.78),(2,69,.85),(3,67,.62)], [(.5,72,1.5)]
]
NIGHT = [
    [(0,72,2),(2,76,.81),(3,79,2.5)], [(0,76,2.5),(4,72,1.3)],
    [(0,69,2.5),(3,67,1.8)], [(1,64,3.2)], [(0,65,2),(2,69,.81),(3,72,2.2)],
    [(0,74,2.25),(3,71,2.0)], [(0,72,3.5)], [(4,67,.82),(5,69,.73)],
    [(0,72,2.4),(3,76,2.15)], [(0,79,3.3)], [(0,76,2),(2,74,.9),(3,72,2.1)],
    [(1,69,2),(4,67,1.4)], [(0,65,2.5),(3,64,1),(4,62,1.5)],
    [(0,67,2.9),(4,71,1.4)], [(0,72,4)], []
]


def music(name, prog, tune, bpm, beats):
    unit = 60/bpm
    night = name == "evening"
    title = name == "morning"
    tape = Tape(32*beats*unit)
    for bar in range(32):
        root,chord = CHORDS[prog[bar%16]]
        base = bar*beats
        def n(beat, pitch, span, vel, pan, method="key"):
            jitter = R.normal()*.006
            tape.add((base+beat)*unit+jitter,voice(pitch,span*unit,method),vel*R.uniform(.92,1.02),pan)
        def d(beat, kind, vol, pan):
            tape.add((base+beat)*unit+.007,kit(kind),vol*R.uniform(.8,1),pan)
        n(0,root,beats*.61,.195,0,"bass" if not night else "key")
        if night:
            for j,k in enumerate([0,1,2,3,2,1]):
                if j == 0 and bar%2: continue
                n(j+.015*k,chord[k],1.9,.085,-.45)
            if bar>7:
                for k in chord[1:]: n(.15,k,4.0,.041,.38,"pad")
        else:
            n(2.55,root+(7 if bar%2 else 12),.81,.124,0,"bass")
            for i,pitch in enumerate(chord):
                n(i*.032,pitch,1.68,.103,-.26)
                if bar%2==1: n(2.54+.023*i,pitch,.66,.064,.31)
            if bar%16 in [2,3,4,5,6,7,8,9,10,11,12,13,14]:
                d(0,"kick",.215,0)
                if bar%4 in [0,2,3]: d(2.53,"kick",.126,0)
                for pos in (1,3): d(pos,"brush",.115,.19)
                for pos in (.54,1.53,2.55,3.55): d(pos,"hat",.078,-.37)
            for j,k in enumerate([0,2,1,3,2,1,3,0]):
                if j%2==0 and bar%2==1: continue
                if j==0 or (bar>15 and j==6): continue
                n(j*.5+.04*(j%2),chord[k],.79,.051 if title else .07,.55,"guitar")
            if bar>=16 and bar%16<14:
                for pitch in chord[1:]:
                    n(0,pitch,3.42,.028,-.38,"pad")
        for pos,pitch,span in tune[bar%16]:
            main = "key" if night or (bar>=16 and not title) else "guitar"
            n(pos,pitch,span,.19 if main=="key" else .28,.11,main)
            if title or (bar%16 in (5,10,14) and pos==0):
                n(pos+.018,pitch+12,span,.065 if title else .037,-.14,"bell")
            elif bar>=16 and (pos==0 or pos==3):
                n(pos+.03,pitch-12,span,.074,.2,"guitar")
    tape.finish(name,.8,.124 if not night else .16,.75*unit,.124)


def chirp(f1,f2,span,level=1):
    t = seconds(span)
    return signal.chirp(t,f1,span,f2,method="quadratic")*np.sin(np.pi*t/span)**2*level


def ambience(name):
    y = Tape(24)
    t = seconds(24)
    for loc in (-.85,.85):
        wind = noise(t,110,490)*.12 + noise(t,650,4200)*.033
        smooth = .75+.18*np.sin(pi2*t/6+loc)+.076*np.sin(pi2*t/12)
        wind *= smooth*np.minimum(1,t*6)*np.minimum(1,(24-t)*6)
        y.add(0,wind,.42,loc)
        if name=="rain":
            y.add(0,noise(t,600,9950)*np.minimum(1,t*8)*np.minimum(1,(24-t)*8),.143,loc)
            for _ in range(450):
                f = R.uniform(400,1500)
                y.add(R.uniform(0,24),chirp(f,f*1.4,R.uniform(.012,.052)),R.uniform(.018,.128),loc)
        if name=="inside":
            for _ in range(32):
                a = seconds(.24)
                y.add(R.uniform(0,24),noise(a,600,3500)*env(a,.025,.043),.09,loc)
        if name=="crowd":
            for _ in range(88):
                u = seconds(R.uniform(.29,1))
                f = R.uniform(105,212)
                room = np.sin(np.pi*u/u[-1])**3
                phase = pi2*f*(u+.002*np.sin(24*u))
                y.add(R.uniform(0,24),room*sum(np.sin(phase*k)*.42**k for k in (1,2,3,4))*.22,.26,loc)
    if name=="outdoors":
        for pos,pan in [(1.7,-.75),(7.5,.34),(10.4,.65),(17.1,-.54),(22.5,.24)]:
            rate = R.uniform(.86,1.2)
            for at,lo,hi,span in [(0,2500,3600,.117),(.124,3800,2450,.14),(.46,3100,2000,.13)]:
                y.add(pos+at,chirp(lo*rate,hi*rate,span),.106,pan)
    if name=="crickets":
        for pos in np.arange(.3,23,1.3):
            f = R.uniform(3420,3740)
            for j in (0,1,2,3): y.add(pos+j*.063,chirp(f,f+75,.051),.021,-.52)
    y.finish(name,.6,.08,0,.084)


def fx(name,span,notes=()):
    y = Tape(span,False)
    for start,pitch,gain,method in notes:
        y.add(start,voice(pitch,.57,method),gain,0)
    return y


def effects():
    u = seconds(.108)
    click = fx("tap",.14)
    click.add(0,(np.sin(pi2*u*(750-2450*u))+.27*noise(u,1300,4400))*env(u,.0012,.013),.84,0)
    click.finish("tap",.47,.038)
    for name,notes in {
        "coin":[(0,81,.43,"bell"),(.097,88,.42,"bell")],
        "receive":[(0,72,.3,"guitar"),(.099,76,.38,"key"),(.21,79,.42,"bell")],
        "bell":[(0,88,.57,"bell"),(.105,88,.42,"bell"),(.24,95,.32,"bell")],
        "alarm":[(j*.122,88,.25,"bell") for j in [0,1,2,5,6,7]],
        "message":[(0,72,.28,"key"),(.116,77,.42,"key")],
        "stamp":[(0,65,.32,"key"),(.06,69,.3,"key"),(.132,72,.31,"key"),(.3,76,.25,"bell")]
    }.items():
        fx(name,1.8,notes).finish(name,.5,.124)
    for name in ("page","key","spoon","book"):
        f = fx(name,1.5)
        a = seconds(.36)
        if name=="page":
            f.add(0,noise(a,1400,7800)*env(a,.07,.057),.62,.24)
            f.add(.11,noise(a,780,5700)*env(a,.025,.062),.21,-.31)
        if name=="key":
            for i in range(7):
                f.add(.18*i/2,voice(int(R.integers(88,100)),.04,"bell")[:len(a)]*np.exp(-a*19),.23,.12)
            f.add(.73,noise(a,85,980)*env(a,.004,.035),.53,-.23)
        if name=="spoon":
            for pos,rate in [(0,1),(.224,.95),(.65,.97)]:
                sound = sum(np.sin(pi2*a*rate*k) for k in (601,1243,2258,3622))
                f.add(pos,(sound+.34*noise(a,400,5600))*env(a,.00065,.064),.24,0)
        if name=="book":
            f.add(0,noise(a,400,4900)*env(a,.08,.084),.42,.26)
            f.add(.206,(noise(a,60,530)+np.sin(pi2*a*131))*env(a,.001,.052),.62,-.2)
        f.finish(name,.65,.115)


if __name__ == "__main__":
    effects()
    for sound in ("outdoors","inside","crowd","rain","crickets"): ambience(sound)
    music("morning","F Em Am C Dm G C G4 F G Em A Dm G C C3".split(),BRIGHT,96,4)
    music("campus","F Em Am C Dm G C C3 F Fm Em Am Dm G C G4".split(),DAY,84,4)
    music("evening","C Em F C3 Dm G C G4 Am Em C Am Dm G C G4".split(),NIGHT,125,6)
