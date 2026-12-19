#!/usr/bin/env python3
"""Desenha o waveform de um testbench a partir do VCD. Sinais e janela (ns) vêm da linha "// ONDA:" do testbench."""
import re, sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt

def ler(vcd, sinais, escopo):
    ids, larg, pilha, d, t = {}, {}, [], {s: [] for s in sinais}, 0
    for l in open(vcd):
        p = l.split()
        if not p: continue
        if p[0] == "$scope": pilha.append(p[2])
        elif p[0] == "$upscope": pilha.pop()
        elif p[0] == "$var" and pilha == [escopo] and p[4] in d: ids.setdefault(p[3], []).append(p[4]); larg[p[4]] = int(p[2])
        elif l[0] == "#": t = int(l[1:])
        elif l[0] in "01xz" and p[0][1:] in ids: [d[s].append((t, l[0])) for s in ids[p[0][1:]]]
        elif l[0] == "b" and p[1] in ids: [d[s].append((t, p[0][1:])) for s in ids[p[1]]]
    faltam = [s for s in sinais if s not in larg]
    assert not faltam, f"sinais ausentes no VCD: {faltam}"
    return d, larg

tb, vcd, destino = sys.argv[1:]
cab = re.search(r"// ONDA: (.*)", open(tb).read())[1].split(";")
sinais, a, b = cab[0].split(), int(cab[1])*1000, int(cab[2])*1000
d, larg = ler(vcd, sinais, re.search(r"module (\w+)", open(tb).read())[1])
fig, ax = plt.subplots(figsize=(11, .5+.3*len(sinais)))
px = 640/(b-a)   # pontos úteis por unidade de tempo, para decidir se o texto cabe
for k, s in enumerate(sinais):
    y = len(sinais)-1-k; ult = {}
    for t, v in d[s]: ult[t] = v          # só o último valor de cada instante
    ev = sorted(ult.items()); ant = [e for e in ev if e[0] <= a][-1:] or [(a, "x")]
    ev = [e for n, e in enumerate(ev) if n == 0 or e[1] != ev[n-1][1]]
    seg = [(a, ant[0][1])] + [e for e in ev if a < e[0] < b] + [(b, None)]
    for (t0, v), (t1, _) in zip(seg, seg[1:]):
        ind = set(v) & set("xz")
        if larg[s] == 1 and not ind:
            n = y+.7*int(v); ax.plot([t0, t1], [n, n], color="#1b5e8c", lw=1.1)
            if t1 < b: ax.plot([t1, t1], [y, y+.7], color="#1b5e8c", lw=.7)
        else:
            ax.fill_between([t0, t1], y, y+.7, facecolor="#e6e6e6" if ind else "#e3eef6", edgecolor="#1b5e8c", lw=.8)
            txt = "x" if ind else f"{int(v, 2):0{(larg[s]+3)//4}x}"
            if larg[s] == 32 and s in ("passo",) and not ind: txt = str(int(v, 2))
            for f in (8, 7, 6, 5):
                if len(txt)*f*.62 < (t1-t0)*px: ax.text((t0+t1)/2, y+.33, txt, ha="center", va="center", fontsize=f, family="monospace"); break
ax.set_yticks([len(sinais)-1-k+.35 for k in range(len(sinais))], sinais, family="monospace", fontsize=8.5)
passo = max(10, (b-a)//1000//10//10*10)*1000
ax.set_xticks(range(a, b+1, passo), [str(x//1000) for x in range(a, b+1, passo)], fontsize=7.5)
ax.set_xlim(a, b); ax.set_ylim(-.15, len(sinais)-.1); ax.set_xlabel("tempo (ns)", fontsize=8)
for l in ("top", "right", "left"): ax.spines[l].set_visible(False)
ax.tick_params(left=False); fig.tight_layout(pad=.4); fig.savefig(destino, dpi=150)
