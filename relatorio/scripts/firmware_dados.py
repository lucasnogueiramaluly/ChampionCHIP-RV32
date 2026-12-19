#!/usr/bin/env python3
"""Converte o firmware para $readmemh e transforma log/VCD da simulação em evidências."""
import hashlib, json, re, shutil, sys
from pathlib import Path

def palavras(p):
    achados = re.findall(r"32'h([0-9A-Fa-f_]+)\s*:\s*\w+\s*=\s*32'h([0-9A-Fa-f_]+)", Path(p).read_text())
    return {int(a, 16): int(d, 16) for a, d in achados}

def gerar_hex(fw, destino):
    w, base = palavras(fw), 0x00400000
    assert w and min(w) == base, "firmware não começa em 0x00400000"
    Path(destino).write_text("".join(f"{w.get(base+4*i, 0x13):08x}\n" for i in range(512)))

def hash_rtl(pasta):
    h = hashlib.sha256()
    for f in sorted(p for p in Path(pasta).iterdir() if p.suffix in (".v", ".sv")):
        h.update(f.name.encode() + b"\0" + f.read_bytes())
    return h.hexdigest()

def ler_vcd(p, nomes):
    """Lê sinais do escopo do TB. Retorna {nome: [(t, valor)]} com t em ps."""
    ids, dados, escopo, t = {}, {n: [] for n in nomes}, 0, 0
    for l in open(p):
        if l.startswith("$scope"): escopo += 1
        elif l.startswith("$upscope"): escopo -= 1
        elif l.startswith("$var") and escopo == 1:
            c = l.split()
            if c[4] in nomes: ids[c[3]] = c[4]
        elif l[0] == "#": t = int(l[1:])
        elif l[0] in "01xz" and l[1:].strip() in ids: dados[ids[l[1:].strip()]].append((t, l[0]))
        elif l[0] == "b":
            v, i = l[1:].split()
            if i in ids: dados[ids[i]].append((t, v))
    return dados

def desenhar(vcd, destino):
    import matplotlib; matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    sinais = ["clk", "rst", "retire", "retire_pc", "retire_ins", "x4"]
    d = ler_vcd(vcd, sinais)
    fim = max(t for s in d.values() for t, _ in s)
    per = 10_000
    fig, eixos = plt.subplots(2, 1, figsize=(11, 5.4))
    for ax, (a, b), tit in zip(eixos, [(0, 15*per), (fim-15*per, fim)],
                               ["Início: saída do reset e primeiras instruções", "Fim: escrita de x4 = 0 e chegada ao laço de sucesso (0x004003ec)"]):
        for k, s in enumerate(sinais):
            y = len(sinais)-1-k
            ev = d[s]; ant = [e for e in ev if e[0] <= a][-1:] or [(a, "x")]
            seg = [(a, ant[0][1])] + [e for e in ev if a < e[0] < b] + [(b, None)]
            for (t0, v), (t1, _) in zip(seg, seg[1:]):
                if s in ("clk", "rst", "retire"):
                    if v not in "01": ax.fill_between([t0, t1], y, y+.7, color="#d9d9d9", lw=0); continue
                    n = y + .7*int(v)
                    ax.plot([t0, t1], [n, n], color="#1b5e8c", lw=1.1)
                    ax.plot([t1, t1], [y, y+.7], color="#1b5e8c", lw=.5 if s == "clk" else 0)
                else:
                    ind = "x" in v
                    ax.fill_between([t0, t1], y, y+.7, facecolor="#eeeeee" if ind else "#e3eef6", edgecolor="#1b5e8c", lw=.8)
                    txt = "x" if ind else f"{int(v, 2):08x}"
                    if t1-t0 >= .9*per: ax.text((t0+t1)/2, y+.33, txt, ha="center", va="center", fontsize=6.3, family="monospace", clip_on=True)
        ax.set_yticks([len(sinais)-1-k+.35 for k in range(len(sinais))], sinais, family="monospace", fontsize=8)
        ax.set_xlim(a, b); ax.set_title(tit, fontsize=9, loc="left")
        tk = list(range(int(a-a % per), int(b)+1, 2*per)); ax.set_xticks(tk, [f"{x//1000}" for x in tk], fontsize=7)
        ax.set_xlim(a, b)
        for lado in ("top", "right", "left"): ax.spines[lado].set_visible(False)
        ax.tick_params(left=False)
    eixos[1].set_xlabel("tempo (ns)", fontsize=8)
    fig.tight_layout(); fig.savefig(destino, dpi=170); plt.close(fig)

def resultado(fw, out, rtl, destino, commit=""):
    out, destino = Path(out), Path(destino)
    log = (out/"firmware.log").read_text()
    m = re.search(r"RESULTADO (\w+) pc=(\w+) x4=(\w+) ciclos=(\d+) instrucoes=(\d+)", log)
    assert m, "a simulação não produziu resultado"
    r = dict(estado=m[1], pc=m[2], x4=m[3], ciclos=int(m[4]), instrucoes=int(m[5]),
             firmware_sha256=hashlib.sha256(Path(fw).read_bytes()).hexdigest(),
             firmware_commit=commit, firmware_palavras=len(palavras(fw)), rtl_sha256=hash_rtl(rtl), simulador="Icarus Verilog",
             ambiente="simulação local (championchip_system com memórias comportamentais)")
    destino.mkdir(parents=True, exist_ok=True)
    shutil.copy(out/"firmware.log", destino/"firmware.log")
    desenhar(out/"firmware.vcd", destino/"waveform.png")
    (destino/"resultado.json").write_text(json.dumps(r, indent=2, ensure_ascii=False)+"\n")
    print(m[0]); sys.exit(r["estado"] != "PASS")

if __name__ == "__main__":
    {"hex": gerar_hex, "resultado": resultado}[sys.argv[1]](*sys.argv[2:])
