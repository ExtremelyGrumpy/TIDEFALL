"""TIDEFALL audio generator - synthesizes every sound/music cue from scratch.
Same functional slots as the original game's sounds, entirely new character
(ocean/abyss theme). Output: tidefall/audio/*.wav  (22050 Hz, 16-bit mono)
"""
import numpy as np, wave, os, math

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(77)

def t(dur): return np.arange(int(SR * dur)) / SR

def env(n, a=0.005, d=0.1, s=0.0, r=0.1, total=None):
    """ADSR envelope over n samples (times in seconds)."""
    if total is not None:
        n = int(total * SR)
    A, D, R = int(a*SR), int(d*SR), int(r*SR)
    S = max(0, n - A - D - R)
    e = np.concatenate([
        np.linspace(0, 1, max(A,1)),
        np.linspace(1, s, max(D,1)),
        np.full(S, s),
        np.linspace(s, 0, max(R,1))])
    return e[:n] if len(e) >= n else np.pad(e, (0, n-len(e)))

def osc(freq, dur, kind="sine", fm=None):
    x = t(dur)
    ph = 2*np.pi*freq*x if np.isscalar(freq) else 2*np.pi*np.cumsum(freq)/SR
    if fm is not None: ph = ph + fm
    if kind=="sine":   return np.sin(ph)
    if kind=="square": return np.sign(np.sin(ph))*0.7
    if kind=="saw":    return (2*((ph/(2*np.pi))%1)-1)*0.8
    if kind=="tri":    return 2*np.abs(2*((ph/(2*np.pi))%1)-1)-1
    return np.sin(ph)

def noise(dur, color="white"):
    n = rng.standard_normal(int(SR*dur))
    if color=="pink":
        n = np.convolve(n, [1,-0.6,0.3,-0.15], "same")*1.6
    if color=="low":
        n = lpass(n, 400)
    return n

def lpass(x, cutoff):
    """One-pole lowpass y[i] = b*x[i] + a*y[i-1], via exact geometric-kernel convolution."""
    a = math.exp(-2*np.pi*cutoff/SR)
    b = 1-a
    K = max(8, int(math.log(1e-6)/math.log(a)) if a > 1e-9 else 8)
    k = a**np.arange(K)
    y = np.convolve(x, b*k)[:len(x)]
    return y

def hpass(x, cutoff):
    return x - lpass(x, cutoff)

def sweep(f0, f1, dur, kind="sine"):
    x = t(dur)
    f = np.geomspace(max(f0,1), max(f1,1), len(x))
    return osc(f, dur, kind)

def echo(x, delay=0.12, fb=0.35, taps=3):
    d = int(delay*SR); y = np.copy(x)
    for k in range(1, taps+1):
        g = fb**k
        if k*d < len(y): y[k*d:] += x[:len(y)-k*d]*g
    return y

def mix(*parts):
    n = max(len(p[0]) for p in parts)
    out = np.zeros(n)
    for x, g in parts:
        out[:len(x)] += x*g
    return out

def add(*xs):
    n = max(len(x) for x in xs)
    out = np.zeros(n)
    for x in xs:
        out[:len(x)] += x
    return out

def norm(x, gain=0.85):
    m = np.max(np.abs(x)) or 1.0
    return x/m*gain

def fade(x, ms=8):
    f = int(SR*ms/1000)
    if f*2 < len(x):
        x[:f] *= np.linspace(0,1,f); x[-f:] *= np.linspace(1,0,f)
    return x

def save(name, data, loop=False):
    data = np.clip(norm(fade(np.asarray(data, float))), -1, 1)
    pcm = (data*32767).astype("<i2")
    with wave.open(os.path.join(OUT, name+".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    if loop:
        with open(os.path.join(OUT, name+".loop"), "w") as f:
            f.write("loop")
    print("  ", name+".wav", f"{len(data)/SR:.2f}s")

# ---------------- weapon fires ----------------
def w_slingshot():   # thwip - taut band release + whir
    band = sweep(900, 250, 0.09, "tri")*env(len(t(0.09)), 0.001, 0.08, 0, 0.02)
    whir = sweep(1400, 500, 0.25, "sine")*env(len(t(0.25)), 0.002, 0.24, 0, 0.03)*0.25
    save("fire_0", mix((band,1.0),(whir,1.0)))

def w_flintlock():   # hammer click + black powder crack
    click = noise(0.03,"pink")*env(int(0.03*SR),0.001,0.028,0,0.002)*0.7
    crack = hpass(noise(0.22,"white"), 700)*env(len(t(0.22)),0.001,0.2,0,0.03)
    boom  = lpass(noise(0.3,"low"),500)*env(len(t(0.3)),0.002,0.28,0,0.05)*0.8
    save("fire_1", mix((click,0.5),(crack,1.0),(boom,0.8)))

def w_blunderbuss(): # wide scatter boom
    boom = lpass(noise(0.5,"low"), 300)*env(len(t(0.5)),0.002,0.45,0,0.1)
    spray = hpass(noise(0.35,"white"),900)*env(len(t(0.35)),0.001,0.32,0,0.06)*0.5
    save("fire_2", echo(mix((boom,1.0),(spray,1.0)),0.09,0.3,2))

def w_harpoon():     # pneumatic thunk + splashy tail
    thunk = sweep(180,60,0.18,"tri")*env(len(t(0.18)),0.001,0.16,0,0.04)
    air   = hpass(noise(0.12,"white"),1500)*env(len(t(0.12)),0.002,0.1,0,0.02)*0.6
    tail  = lpass(noise(0.3,"low"),600)*env(len(t(0.3)),0.05,0.24,0,0.06)*0.35
    save("fire_3", mix((thunk,1.0),(air,1.0),(tail,1.0)))

def w_whaling():     # heavy harpoon cannon
    charge = sweep(120,40,0.35,"saw")*env(len(t(0.35)),0.004,0.3,0,0.08)
    crack  = hpass(noise(0.15,"white"),600)*env(len(t(0.15)),0.001,0.13,0,0.03)*0.9
    save("fire_4", echo(mix((charge,1.0),(crack,0.8)),0.13,0.35,2))

def w_longrifle():   # sharp crack + canyon echo
    crack = hpass(noise(0.12,"white"),1000)*env(len(t(0.12)),0.001,0.1,0,0.02)
    body  = lpass(noise(0.25,"low"),450)*env(len(t(0.25)),0.001,0.22,0,0.05)
    save("fire_5", echo(mix((crack,1.0),(body,0.7)),0.16,0.45,3))

def w_gatling():     # rapid pneumatic raps
    parts=[]
    for i in range(4):
        p = sweep(260+i*20,90,0.07,"tri")*env(len(t(0.07)),0.001,0.06,0,0.01)
        parts.append((np.pad(p,(int(i*0.075*SR),0)),0.8))
    save("fire_6", mix(*parts))

def w_seafire():     # jug shatter + green-fire ignition whoosh
    shatter = hpass(noise(0.2,"white"),2500)*env(len(t(0.2)),0.001,0.18,0,0.03)
    shatter += sweep(2400,600,0.2)*env(len(t(0.2)),0.001,0.18,0,0.05)*0.4
    whoosh = lpass(noise(0.6,"low"),900)*env(len(t(0.6)),0.08,0.45,0.3,0.15)
    save("fire_7", mix((shatter,1.0),(whoosh,0.9)))

def w_depthcharge(): # plunk into water then deep wash boom
    plunk = sweep(500,90,0.12,"sine")*env(len(t(0.12)),0.001,0.1,0,0.02)
    blub  = sweep(220,60,0.18,"sine")*env(len(t(0.18)),0.03,0.12,0,0.04)*0.5
    boom  = lpass(noise(0.9,"low"),150)*env(len(t(0.9)),0.01,0.8,0,0.2)*1.2
    save("fire_8", mix((np.pad(boom,(int(0.35*SR),0)),1.0),(plunk,1.0),(blub,0.8)))

# ---------------- reloads ----------------
def ratchet(n, f0=800, gap=0.07, dur_total=None):
    parts=[]
    for i in range(n):
        c = sweep(f0+rng.integers(-80,80), f0*0.6, 0.035,"tri")*env(int(0.035*SR),0.001,0.03,0,0.004)
        parts.append((np.pad(c,(int(i*gap*SR),0)),0.7))
    return mix(*parts)

def save_reloads():
    save("reload_0", ratchet(4, 900, 0.06))                       # slingshot re-seat
    save("reload_1", mix((ratchet(2,1400,0.12),0.8),(sweep(300,90,0.15,"tri")*env(int(0.15*SR),0.005,0.12,0,0.03),0.6)))  # ramrod
    save("reload_2", add(lpass(noise(0.4,"low"),500)*env(len(t(0.4)),0.02,0.35,0,0.08), ratchet(3,500,0.09)*0.6))                # paper cartridge
    save("reload_3", ratchet(5,1200,0.05))                        # air pressure hiss + clicks
    hiss = hpass(noise(0.35,"white"),2000)*env(len(t(0.35)),0.02,0.3,0,0.05)
    save("reload_4", mix((ratchet(3,700,0.08),1.0),(hiss,0.5)))   # harpoon rack
    save("reload_5", mix((ratchet(2,1000,0.15),0.9),(sweep(200,70,0.2,"saw")*env(int(0.2*SR),0.004,0.16,0,0.05),0.5)))     # long rifle
    save("reload_6", ratchet(8,1500,0.045))                       # gatling drum
    save("reload_7", mix((ratchet(2,1100,0.1),0.7),(hpass(noise(0.3,"white"),2500)*env(len(t(0.3)),0.01,0.25,0,0.06),0.6)))# new jug
    save("reload_8", mix((sweep(90,50,0.3,"sine")*env(len(t(0.3)),0.01,0.25,0,0.06),0.8),(ratchet(2,600,0.12),0.5)))       # charge fuse

# ---------------- creature voices ----------------
def groan(f0, dur, kind="saw", wob=6, wobd=0.9):
    x = t(dur)
    f = f0*(1+0.12*np.sin(2*np.pi*wob*x*wobd))*np.geomspace(1.15,0.8,len(x))
    fm = 2.4*np.sin(2*np.pi*3.1*x)
    v = osc(f, dur, kind, fm=fm)*env(len(x),0.12,dur*0.5,0.5,dur*0.25)
    bub = lpass(noise(dur,"low"),300)*env(len(x),0.05,dur*0.6,0.3,dur*0.2)*0.5
    return mix((v,1.0),(bub,0.7))

def save_groans():
    save("groan_0", hpass(mix((ratchet(6,1800,0.05),0.6),(sweep(700,400,0.35,"tri")*env(int(0.35*SR),0.02,0.3,0.2,0.1),0.4)),500), )  # skitter clicks
    save("groan_1", groan(95, 0.9, "saw"))            # mud lurker gurgle
    save("groan_2", mix((sweep(1800,900,0.5,"saw")*env(int(0.5*SR),0.05,0.4,0.2,0.1),0.7),(groan(70,0.5),0.6)))     # eel hiss
    save("groan_3", groan(58, 1.2, "square"))          # angler drone
    save("groan_4", groan(130, 0.7, "saw"))            # ink fiend squelch
    save("groan_5", groan(45, 1.1, "saw"))             # mako roar
    save("groan_6", groan(38, 1.6, "square"))          # deep one moan
    save("groan_7", echo(groan(30, 2.0, "saw"),0.2,0.4,2))  # leviathan call
    save("groan_8", echo(groan(24, 2.6, "square"),0.25,0.45,2))  # abyssal titan

# ---------------- foley ----------------
def save_foley():
    wet = lpass(noise(0.18,"low"),700)*env(int(0.18*SR),0.002,0.15,0,0.03)
    save("hit", mix((wet,1.0),(hpass(noise(0.08,"white"),1200)*env(int(0.08*SR),0.001,0.07,0,0.02),0.5)))
    wet2 = lpass(noise(0.3,"low"),500)*env(int(0.3*SR),0.002,0.26,0,0.06)
    save("hit_big", mix((wet2,1.0),(sweep(160,60,0.25,"tri")*env(int(0.25*SR),0.002,0.22,0,0.05),0.6)))
    # spawn splash: burst + droplets
    sp = lpass(noise(0.5,"low"),900)*env(int(0.5*SR),0.004,0.2,0.2,0.25)
    drops = hpass(noise(0.7,"white"),3000)*env(int(0.7*SR),0.02,0.5,0.1,0.2)*0.4
    save("splash", mix((sp,1.0),(drops,1.0)))
    save("seafire_loop", add(lpass(noise(1.6,"low"),1400)*env(int(1.6*SR),0.05,0.7,0.7,0.3), hpass(noise(1.6,"white"),4000)*env(int(1.6*SR),0.05,0.7,0.6,0.3)*0.5))
    save("explosion", echo(mix((lpass(noise(0.8,"low"),200)*env(int(0.8*SR),0.005,0.7,0,0.15),1.0),(sweep(100,35,0.6,"sine")*env(int(0.6*SR),0.005,0.5,0,0.15),0.8)),0.15,0.35,2))
    save("mine", mix((sweep(1200,200,0.08,"tri")*env(int(0.08*SR),0.001,0.07,0,0.01),0.8),(np.pad(lpass(noise(0.7,"low"),220)*env(int(0.7*SR),0.004,0.6,0,0.15),(int(0.1*SR),0)),1.0)))
    save("nail", sweep(2000,900,0.05,"tri")*env(int(0.05*SR),0.001,0.04,0,0.008))
    save("net", add(hpass(noise(0.2,"white"),1800)*env(int(0.2*SR),0.001,0.16,0,0.04), sweep(600,200,0.2)*env(int(0.2*SR),0.001,0.18,0,0.03)*0.5))
    save("defense_hit", add(sweep(140,70,0.12,"tri")*env(int(0.12*SR),0.001,0.1,0,0.03), lpass(noise(0.1,"low"),600)*env(int(0.1*SR),0.001,0.09,0,0.02)*0.7))
    save("defense_break", echo(mix((lpass(noise(0.6,"low"),400)*env(int(0.6*SR),0.002,0.5,0,0.12),1.0),(ratchet(6,700,0.045),0.7)),0.12,0.3,2))
    taps=[]
    for i,f in enumerate((1300,1000,1500)):
        p = sweep(f,f*0.7,0.05,"tri")*env(int(0.05*SR),0.001,0.04,0,0.006)
        taps.append((np.pad(p,(int(i*0.13*SR),0)),0.8))
    save("repair", mix(*taps))
    ching = mix((sweep(2200,2200,0.4,"sine")*env(int(0.4*SR),0.001,0.08,0.4,0.3),0.7),(sweep(3320,3300,0.3,"sine")*env(int(0.3*SR),0.001,0.06,0.3,0.25),0.5))
    save("buy", ching)
    save("save_chime", mix((osc(880,0.5)*env(int(0.5*SR),0.002,0.1,0.3,0.35),0.7),(np.pad(osc(1320,0.4)*env(int(0.4*SR),0.002,0.08,0.3,0.3),(int(0.12*SR),0)),0.6)))
    save("click", sweep(1100,700,0.045,"tri")*env(int(0.045*SR),0.001,0.04,0,0.005))
    save("error", osc(160,0.22,"square")*env(int(0.22*SR),0.004,0.05,0.8,0.08))
    save("suicide", echo(mix((hpass(noise(0.25,"white"),800)*env(int(0.25*SR),0.001,0.22,0,0.05),1.0),(lpass(noise(0.5,"low"),300)*env(int(0.5*SR),0.002,0.4,0,0.12),0.8),(sweep(200,50,0.9,"sine")*env(int(0.9*SR),0.3,0.3,0,0.4),0.7)),0.2,0.4,2))
    save("bang", add(lpass(noise(0.2,"low"),350)*env(int(0.2*SR),0.002,0.16,0,0.05), sweep(110,55,0.15,"tri")*env(int(0.15*SR),0.002,0.12,0,0.04)))
    save("level_up", mix((osc(523,0.6)*env(int(0.6*SR),0.005,0.15,0.5,0.3),0.6),(np.pad(osc(659,0.5)*env(int(0.5*SR),0.005,0.12,0.4,0.3),(int(0.12*SR),0)),0.55),(np.pad(osc(784,0.6)*env(int(0.6*SR),0.005,0.12,0.5,0.35),(int(0.24*SR),0)),0.6)))

# ---------------- music ----------------
def note(freq, dur, kind="tri", vol=0.5, a=0.01, r=0.08):
    x = osc(freq, dur, kind)*env(int(dur*SR), a, dur*0.6, 0.6, r)
    return x*vol

def seq(notes, spb, kind="tri", vol=0.5, gap=0.0):
    parts=[]
    for i,f in enumerate(notes):
        if f is None: continue
        parts.append((np.pad(note(f, spb, kind, vol),(int(i*(spb+gap)*SR),0)),1.0))
    return mix(*parts)

def pad(freqs, dur, vol=0.3):
    x = sum(osc(f, dur)*env(int(dur*SR), dur*0.3, dur*0.2, 0.8, dur*0.4) for f in freqs)
    return x*vol/len(freqs)

def drums(dur, pat=0.5):
    x = np.zeros(int(dur*SR)); step = int(0.25*SR)
    for i in range(0, int(dur/0.25)):
        if i%2==0:
            k = sweep(120,45,0.2,"sine")*env(int(0.2*SR),0.001,0.18,0,0.04)
            x[i*step:i*step+len(k)] += k*0.9
        elif i%4==3:
            h = hpass(noise(0.06,"white"),5000)*env(int(0.06*SR),0.001,0.05,0,0.01)
            x[i*step:i*step+len(h)] += h*0.4
    return x

def save_music():
    # title: eerie D-minor tide waltz, 12s loop
    D3,E3,F3,A3,C4,D4 = 146.83,164.81,174.61,220,261.63,293.66
    bass = seq([D3,None,D3,None,F3,None,E3,None,D3,None,C3_:=130.81,None], 0.75, "tri", 0.5)
    mel  = seq([D4,C4,A3,C4,D4,None,C4,A3,F3,None,E3,None], 0.5, "sine", 0.4)
    P = pad([D3/2, 220, 261.63], 12, 0.18)
    sea = lpass(noise(12,"low"), 450)*env(int(12*SR),2,4,0.6,4)*0.25
    m = mix((bass,1.0),(mel,0.8),(P,1.0),(sea,1.0))
    save("music_title", m)
    # upkeep: calm harbor arp, 9.6s
    arp = seq([293.66,349.23,440,523.25,440,349.23,329.63,392,493.88,587.33,493.88,392], 0.4, "sine", 0.45)
    P2 = pad([146.83,220], 9.6, 0.2)
    save("music_upkeep", mix((arp,1.0),(P2,1.0)))
    # game: tense pulse, 12.8s
    pl = seq([73.42,73.42,77.78,73.42,82.41,77.78,73.42,69.30], 0.8, "saw", 0.55)
    st = seq([293.66,None,311.13,None,349.23,None,311.13,None,293.66,None,261.63,None,246.94,None,261.63,None], 0.4, "square", 0.16)
    sea2 = lpass(noise(12.8,"low"), 380)*env(int(12.8*SR),3,3,0.7,4)*0.3
    save("music_game", mix((pl,1.0),(st,1.0),(drums(12.8),0.5),(sea2,1.0)))
    # game over: slow dirge, 8s no loop
    dg = seq([110,None,103.83,None,98,None,87.31,None,82.41], 0.8, "tri", 0.5)
    P3 = pad([55,110,130.81], 8, 0.22)
    save("music_gameover", mix((dg,1.0),(P3,1.0)))
    # win: fanfare, 8s
    fan = seq([261.63,329.63,392,523.25,None,392,523.25,None,587.33,523.25], 0.35, "square", 0.3)
    fw  = seq([130.81,164.81,196,261.63,261.63,196,261.63,261.63,293.66,261.63], 0.35, "tri", 0.5)
    save("music_win", echo(mix((fan,1.0),(fw,1.0),(pad([261.63,329.63,392],8,0.15),1.0)),0.18,0.3,2))

save_reloads()
save_groans()
save_foley()
w_slingshot(); w_flintlock(); w_blunderbuss(); w_harpoon(); w_whaling(); w_longrifle(); w_gatling(); w_seafire(); w_depthcharge()
save_music()
print("ALL AUDIO DONE ->", os.path.abspath(OUT))


