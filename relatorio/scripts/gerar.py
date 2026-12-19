#!/usr/bin/env python3
"""Gera build/gerado/*.tex a partir de config.json, relatórios do OpenLane e evidências.

Nenhum número de síntese é digitado nas seções: troque `execucao_principal` em
config.json e recompile. --final falha se restar qualquer pendência.
"""
import csv, hashlib, json, re, sys
from pathlib import Path

REL = Path(__file__).resolve().parents[1]
RAIZ = REL.parent
EVI = REL/"evidencias"
OUT = REL/"build/gerado"
sys.path.insert(0, str(REL/"scripts"))
from firmware_dados import hash_rtl

cfg = json.loads((REL/"config.json").read_text())
pendencias = []

def pend(txt):
    pendencias.append(txt)
    return r"\pendente{%s}" % txt

def br(x, casas=2, sinal=False):
    """1234.5 -> 1.234,50 (com menos tipográfico)."""
    s = f"{abs(x):,.{casas}f}".translate(str.maketrans(",.", ".,"))
    neg = x < 0 and float(f"{x:.{casas}f}") != 0
    return ("$-$" if neg else "$+$" if sinal and x > 0 else "") + s

def esc(s):
    return re.sub(r"([_%&#])", r"\\\1", str(s))

def escrever(nome, txt):
    (OUT/nome).write_text(txt.rstrip()+"\n")

def macro(nome, valor):
    return r"\newcommand{\%s}{%s}" % (nome, valor) + "\n"

# ---------------------------------------------------------------- síntese
def um(pasta, padrao):
    achados = sorted(pasta.rglob(padrao))
    if not achados:
        sys.exit(f"ERRO: {padrao} não encontrado em {pasta}")
    if len(achados) > 1:
        sys.exit(f"ERRO: mais de um {padrao} em {pasta}; aponte para uma única execução")
    return achados[0]

def ler_execucao(id_):
    e = cfg["execucoes"][id_]
    pasta = RAIZ/e["pasta"]
    m = next(csv.DictReader(open(um(pasta, "metrics.csv"))))
    num = lambda k: float(m[k]) if m.get(k) not in (None, "", "N/A") else None
    r = dict(id=id_, rotulo=e["rotulo"], ambiente=e["ambiente"], rtl_ok=e.get("rtl_confirmado", False),
             run=m["config"], fluxo=m["flow_status"], periodo=num("CLOCK_PERIOD"), util_alvo=num("FP_CORE_UTIL"),
             dens_alvo=num("PL_TARGET_DENSITY"), estrategia=m["SYNTH_STRATEGY"], die=num("DIEAREA_mm^2"),
             core=num("CoreArea_um^2")/1e6, util=num("Final_Util"), celulas=int(num("synth_cell_count")),
             nonphys=int(num("NonPhysCells")), fio=num("wire_length"), vias=int(num("vias")),
             drc_rota=int(num("tritonRoute_violations")), magic=int(num("Magic_violations")),
             klayout=int(num("klayout_violations")), lvs=int(num("lvs_total_errors")),
             ant_pinos=int(num("pin_antenna_violations")), ant_nets=int(num("net_antenna_violations")),
             diodo_heur=m.get("RUN_HEURISTIC_DIODE_INSERTION"), rep_ant=m.get("GRT_REPAIR_ANTENNAS"),
             fanout_max=m.get("MAX_FANOUT_CONSTRAINT"), setup={}, hold={}, tns={}, elet={})
    if r["util"] is not None and r["util"] < 0: r["util"] = None
    # As colunas power_*_uW do OpenLane trazem watts, apesar do sufixo (ordem de grandeza confere com a tabela em mW de docs/implementacao_fisica.md).
    pot = [num(f"power_typical_{k}_uW") for k in ("internal", "switching", "leakage")]
    r["pot_mW"] = None if None in pot else 1000*sum(pot)
    for rc in ("min", "nom", "max"):
        d = next((p for p in sorted(pasta.rglob(f"*sta-rcx_{rc}*")) if p.is_dir()), None)
        if d is None: sys.exit(f"ERRO: relatórios sta-rcx_{rc} ausentes em {pasta}")
        s = um(d, "multi_corner_sta.summary.rpt").read_text()
        c = um(d, "multi_corner_sta.checks.rpt").read_text()
        r["tns"][rc] = float(re.search(r"^tns (\S+)", s, re.M)[1])
        pior = [float(x) for x in re.findall(r"^worst slack (\S+)", s, re.M)]
        r["hold"][rc] = pior[1]
        # Primeiro bloco de cada corner = pior caminho de setup daquele corner.
        for corner in ("Fastest", "Typical", "Slowest"):
            b = re.search(r"Path Type: max\s+Corner: %s\b.*?(-?\d+\.\d+)\s+slack" % corner, c, re.S)
            r["setup"][corner, rc] = float(b[1])
            for k in ("slew", "fanout", "cap"):
                r["elet"][k, corner, rc] = int(re.search(rf"max {k} violations count {corner}: (\d+)", c)[1])
        if abs(min(r["setup"][k, rc] for k in ("Fastest", "Typical", "Slowest")) - pior[0]) > .011:
            sys.exit(f"ERRO: setup por corner não confere com o resumo ({id_}, {rc})")
    r["wns"] = min(r["setup"].values())
    r["hold_pior"] = min(r["hold"].values())
    r["tt_pior"] = min(v for (c, _), v in r["setup"].items() if c == "Typical")
    r["slew_pior"] = max(v for (k, *_), v in r["elet"].items() if k == "slew")
    r["cap_pior"] = max(v for (k, *_), v in r["elet"].items() if k == "cap")
    r["fanout_pior"] = max(v for (k, *_), v in r["elet"].items() if k == "fanout")
    return r

def tabela_execucoes(rs, principal):
    cab = " & ".join([""] + [(r"\textbf{%s}" if r["id"] == principal else "%s") % r["rotulo"] for r in rs])
    linhas = [
        ("Período de clock (ns)", lambda r: br(r["periodo"], 2)),
        ("Utilização alvo / densidade alvo", lambda r: f"{br(r['util_alvo'],0)}\\% / {br(r['dens_alvo'],2)}"),
        ("Estratégia de síntese", lambda r: r["estrategia"]),
        (r"\textbf{Área do die (mm²)}", lambda r: br(r["die"], 4)),
        ("Área do core (mm²)", lambda r: br(r["core"], 4)),
        (r"\textbf{Densidade final}", lambda r: "n/d" if r["util"] is None else br(r["util"], 2)+r"\%"),
        ("Potência estimada, corner típico (mW)", lambda r: "n/d" if r["pot_mW"] is None else br(r["pot_mW"], 1)),
        ("Células após a síntese", lambda r: br(r["celulas"], 0)),
        ("Comprimento de fio (mm)", lambda r: br(r["fio"]/1000, 1)),
        ("Vias", lambda r: br(r["vias"], 0)),
        ("DRC Magic / KLayout / roteamento", lambda r: " / ".join("n/d" if r[k] < 0 else str(r[k]) for k in ("magic", "klayout", "drc_rota"))),
        ("Erros de LVS", lambda r: str(r["lvs"])),
        ("Antena: pinos / nets", lambda r: f"{r['ant_pinos']} / {r['ant_nets']}"),
        ("Pior setup, corner típico (ns)", lambda r: br(r["tt_pior"], 2, True)),
        ("Pior setup, todos os corners (ns)", lambda r: br(r["wns"], 2, True)),
        ("Pior hold, todos os corners (ns)", lambda r: br(r["hold_pior"], 2, True)),
    ]
    corpo = "\n".join(" & ".join([n] + [f(r) for r in rs]) + r" \\" for n, f in linhas)
    return (r"\begin{tabular}{l" + "r"*len(rs) + "}\n\\toprule\n" + cab + r" \\ \midrule" + "\n" + corpo
            + "\n\\bottomrule\n\\end{tabular}")

def tabela_timing(r):
    t = [r"\begin{tabular}{lrrr}", r"\toprule", r"Corner & RC mín. & RC nom. & RC máx. \\ \midrule"]
    for c, n in (("Fastest", "Rápido"), ("Typical", "Típico"), ("Slowest", "Lento")):
        t.append(" & ".join([f"Setup, {n.lower()} (ns)"] + [br(r["setup"][c, k], 2, True) for k in ("min", "nom", "max")]) + r" \\")
    t.append(r"\midrule")
    t.append(" & ".join(["Pior hold (ns)"] + [br(r["hold"][k], 2, True) for k in ("min", "nom", "max")]) + r" \\")
    t.append(" & ".join(["TNS de setup (ns)"] + [br(r["tns"][k], 1, True) for k in ("min", "nom", "max")]) + r" \\")
    t.append(" & ".join(["Violações de slew, lento"] + [str(r["elet"]["slew", "Slowest", k]) for k in ("min", "nom", "max")]) + r" \\")
    return "\n".join(t + [r"\bottomrule", r"\end{tabular}"])

def tabela_local():
    """Execuções locais arquivadas em resultados/ChampionCHIP_campanhas_fisicas.csv."""
    quero = [("local_143735", "125.0"), ("local_033950", "100.0"), ("local_153021", "65.0")]
    L = list(csv.DictReader(open(RAIZ/"resultados/ChampionCHIP_campanhas_fisicas.csv")))
    t = [r"\begin{tabular}{rrrrrr}", r"\toprule", r"Clock (MHz) & Utiliz. alvo & Die (mm²) & Setup típico (ns) & Pior setup (ns) & Nets com antena \\ \midrule"]
    for camp, f in quero:
        x = next((l for l in L if l["campanha"] == camp and round(float(l["freq_MHz"])) == round(float(f)) and l["util_alvo_pct"] in ("30", "35")), None)
        if x is None: sys.exit(f"ERRO: execução local {camp} a {f} MHz não encontrada no CSV")
        assert x["flow_status"] == "flow completed" and int(x["Magic_violations"]) == int(x["lvs_total_errors"]) == 0
        g = lambda k: min(float(x[f"{k}_setup_{rc}_ns"]) for rc in ("min", "nom", "max"))
        t.append(" & ".join([br(float(f), 0), x["util_alvo_pct"]+r"\%", br(float(x["DIEAREA_mm^2"]), 4), br(g("Typical"), 2, True),
                             br(g("worst"), 2, True), x["net_antenna_violations"]]) + r" \\")
    return "\n".join(t + [r"\bottomrule", r"\end{tabular}"])

def texto_sintese(r):
    f = 1000/r["periodo"]
    limpos = r["magic"] == r["lvs"] == r["drc_rota"] == 0 and r["klayout"] <= 0
    p = []
    p.append(f"A execução apresentada tem clock de {br(f,0)}~MHz (período de {br(r['periodo'],2)}~ns). O die ocupa "
             f"{br(r['die'],4)}~mm²" + ("" if r["util"] is None else f", com densidade final de {br(r['util'],2)}\\%") + ". "
             + ("O layout não tem erros de DRC nem de LVS." if limpos else
                f"Restam violações físicas: DRC Magic {r['magic']}, KLayout {r['klayout']}, roteamento {r['drc_rota']}, LVS {r['lvs']}."))
    if r["wns"] >= 0 and r["hold_pior"] >= 0:
        p.append(f"O timing fecha em todos os corners e extrações analisados: a menor folga é de {br(r['wns'],2,True)}~ns "
                 f"em setup e {br(r['hold_pior'],2,True)}~ns em hold.")
    else:
        s = "O timing \\textbf{não fecha em todos os corners}. "
        if r["tt_pior"] >= 0: s += f"No corner típico há folga de pelo menos {br(r['tt_pior'],2,True)}~ns, mas o "
        else: s += f"O corner típico já viola setup ({br(r['tt_pior'],2,True)}~ns), e o "
        s += f"pior caso chega a {br(r['wns'],2,True)}~ns de setup. " if r["wns"] < 0 else f"pior setup é {br(r['wns'],2,True)}~ns. "
        s += ("O hold é atendido em todos os casos" if r["hold_pior"] >= 0 else "Há também violação de hold") + f" (pior valor: {br(r['hold_pior'],2,True)}~ns). "
        if r["wns"] < 0:
            t = r["periodo"]-r["wns"]
            s += (f"Mantidos os mesmos caminhos e parasitas, o período mínimo seria de cerca de {br(t,1)}~ns "
                  f"({br(1000/t,0)}~MHz). É uma extrapolação, não um resultado de implementação.")
        p.append(s)
    if r["pot_mW"] is not None:
        p.append(f"A potência estimada pela ferramenta no corner típico é de {br(r['pot_mW'],1)}~mW. Ela usa atividade de chaveamento padrão, não a do firmware, "
                 "e não inclui memórias.")
    e = []
    if r["ant_nets"]: e.append(f"{r['ant_nets']} nets ({r['ant_pinos']} pinos) com violação de antena")
    if r["fanout_pior"]: e.append(f"{r['fanout_pior']} violações do limite de fanout ({r['fanout_max']})")
    if r["slew_pior"]: e.append(f"até {r['slew_pior']} violações de slew, conforme corner e extração")
    if r["cap_pior"]: e.append(f"até {r['cap_pior']} violações de capacitância máxima")
    p.append("Permanecem em aberto: " + "; ".join(e) + "." if e else
             "Não há violações de antena, fanout, slew ou capacitância nos relatórios.")
    return "\n\n".join(p)

def limitacoes(r):
    """Tabela da conclusão: limite medido na síntese escolhida e próximo passo."""
    i = []
    if r["wns"] < 0:
        t = r["periodo"]-r["wns"]
        i.append((f"Setup de {br(r['wns'],2,True)}~ns no pior corner, a {br(1000/r['periodo'],0)}~MHz",
                  f"Nova síntese com alvo próximo de {br(1000/t,0)}~MHz; depois, dividir o caminho crítico do corner lento para subir o clock"))
    if r["ant_nets"]: i.append((f"{r['ant_nets']} nets com violação de antena", "Inserir diodos e refazer o roteamento dessas nets"))
    if r["fanout_pior"] or r["slew_pior"]: i.append(("Violações de fanout e de slew", "Dividir as redes de maior carga com buffers e revisar as restrições de projeto"))
    i.append(("O layout contém só o núcleo; ROM e RAM são modelos de simulação", "Integrar macros de memória e o decodificador de endereços ao layout"))
    i.append(("Netlist simulada sem atrasos; potência com atividade padrão", "Simular com atrasos (SDF) e medir a potência com a atividade do firmware"))
    i.append(("Ciclos perdidos em desvios tomados e em uso após load", "Avaliar previsão de desvios, medindo o ganho de CPI contra a área"))
    i.append((r"\texttt{ECALL} e \texttt{EBREAK} apenas param o núcleo", "Acrescentar CSRs e tratamento de exceções por software"))
    return ("\\begin{tabularx}{\\linewidth}{@{}c>{\\raggedright\\arraybackslash}p{.4\\linewidth}>{\\raggedright\\arraybackslash}X@{}}\\toprule\n & Limitação atual & Próximo passo \\\\ \\midrule\n"
            + "\n".join(("\\addlinespace[3pt]\n" if n > 1 else "") + f"{n} & {a} & {b} \\\\" for n, (a, b) in enumerate(i, 1)) + "\n\\bottomrule\\end{tabularx}")

def conclusao_timing(r):
    if min(r["wns"], r["hold_pior"]) >= 0: return f"atende ao clock de {br(1000/r['periodo'],0)}~MHz em todas as condições analisadas."
    t = r["periodo"]-r["wns"]
    return (f"é limitado pela frequência na condição mais lenta. O clock de {br(1000/r['periodo'],0)}~MHz é atendido no corner típico, mas o pior caso indica um limite "
            f"próximo de {br(1000/t,0)}~MHz, valor estimado e ainda não confirmado por uma nova síntese." if r["tt_pior"] >= 0 else "ainda não atende ao clock alvo no corner típico.")

def texto_netlist(id_):
    """Resumo da comparação netlist x RTL (scripts/netlist.sh), lido do log."""
    log = EVI/"sintese"/id_/"netlist.log"
    if not log.exists(): return "A equipe confirmou que esta execução usou o RTL do repositório. " + pend("anexar a comparação entre netlist e RTL")
    l = re.findall(r"(PASS|FAIL) netlist: .*?(\d+) ciclos.*?(\d+) diferencas", log.read_text())
    assert l and all(e == "PASS" and d == "0" for e, _, d in l), "a comparação entre netlist e RTL tem falhas"
    ciclos = f"{sum(int(c) for _, c, _ in l):,}".replace(",", ".")
    return (f"\\textbf{{Netlist e RTL.}} A netlist pós-layout foi simulada ao lado do RTL do repositório, com as saídas comparadas a cada ciclo. "
            f"O firmware oficial chegou ao fim em {l[0][1]}~ciclos, e {len(l)-1}~programas aleatórios também terminaram, sem nenhuma diferença em {ciclos}~ciclos. "
            "A simulação é funcional, sem atrasos; o timing é avaliado na Tabela~\\ref{tab:timing}.")

def arquivos_sintese(r):
    d = EVI/"sintese"/r["id"]
    itens = [("GDSII", "*.gds"), ("Netlist GL", "*.v"), ("Configuração", "config.json")]
    t = [r"\begin{tabular}{lll}", r"\toprule", r"Arquivo & Nome & SHA-256 (início) \\ \midrule"]
    for nome, pad in itens:
        a = sorted(d.glob(pad)) if d.exists() else []
        if a:
            t.append(f"{nome} & \\texttt{{{esc(a[0].name)}}} & \\texttt{{{hashlib.sha256(a[0].read_bytes()).hexdigest()[:16]}}} \\\\")
        else:
            t.append(f"{nome} & \\multicolumn{{2}}{{l}}{{{pend(nome + ' da execução ' + esc(r['id']))}}} \\\\")
    return "\n".join(t + [r"\bottomrule", r"\end{tabular}"])

# ---------------------------------------------------------------- evidências
def imagem(cands, opts, aviso):
    for c in cands:
        if c.exists(): return r"\includegraphics[%s]{%s}" % (opts, c.relative_to(REL).as_posix())
    return r"\caixapendente{%s}" % pend(aviso)

def evidencias_modulos():
    """Uma figura por módulo, ou por par (a+b): diagramas do ChipInventor em cima, waveforms embaixo."""
    from PIL import Image
    for tex in sorted((REL/"secoes/modulos").glob("*.tex")):
        for nome in re.findall(r"\\evidencia\{([\w+]+)\}", tex.read_text()):
            mods = nome.split("+"); diags, ondas, falta = [], [], []
            for mod in mods:
                d = EVI/"modulos"/mod; diag, onda = d/"diagrama.png", d/"waveform.png"
                if diag.exists():
                    w, h = Image.open(diag).size; w = w*533/736 if mod == "alu_src_mux" else w
                    larg = min(.0148*w, 4.9*w/(h if mod != "alu_src_mux" else h*533/736))
                    diags.append(r"\includegraphics[width=%.2fcm]{%s}" % (larg, diag.relative_to(REL).as_posix()))
                else: falta.append(f"\\texttt{{{esc(mod)}}}: diagrama do ChipInventor")
                if onda.exists(): ondas.append(r"\includegraphics[width=.86\linewidth]{%s}" % onda.relative_to(REL).as_posix())
                else: falta.append(f"\\texttt{{{esc(mod)}}}: waveform do testbench")
            tt = [f"\\texttt{{{esc(x)}}}" for x in mods]
            leg = (f"Diagrama no ChipInventor e waveform do testbench de {tt[0]}." if len(mods) == 1 else
                   f"Diagramas no ChipInventor (à esquerda, {tt[0]}; à direita, {tt[1]}) e waveforms dos testbenches, na mesma ordem.")
            s = "\\begin{figure}[!htbp]\\centering\n" + "\\hfil ".join(diags) + "\\par\\vspace{3pt}\n" + "\\par\\vspace{3pt}\n".join(ondas)
            s += f"\n\\caption{{{leg}}}\\label{{fig:{mods[0]}}}\n\\end{{figure}}" + "".join("\n"+pend(x) for x in falta)
            escrever(f"mod_{nome}.tex", s)

# ---------------------------------------------------------------- ISA
CATS = [("Arithmetic and Logic (Register)", 10, "ADD SUB SLL SLT SLTU XOR SRL SRA OR AND"),
        ("Arithmetic and Logic (Immediate)", 9, "ADDI SLTI SLTIU XORI ORI ANDI SLLI SRLI SRAI"),
        ("Load", 5, "LB LH LW LBU LHU"), ("Store", 3, "SB SH SW"),
        ("Branch", 6, "BEQ BNE BLT BGE BLTU BGEU"), ("Jump", 2, "JAL JALR"),
        ("Upper Immediate", 2, "LUI AUIPC"), ("Sistema / Sincronização", 3, "FENCE ECALL EBREAK"),
        ("Multiplication", 4, "MUL MULH MULHSU MULHU"), ("CRC", 3, "CRCB CRCH CRCW")]

def isa():
    cod = {}
    for l in (RAIZ/"docs/isa.md").read_text().splitlines():
        c = [x.strip() for x in l.strip("| ").split("|")]
        if len(c) == 4 and re.fullmatch(r"[01]{7}", c[1]): cod[c[0]] = c[1:]
    t, lista, tot, feito = [], [], 0, 0
    for n, esp, ins in CATS:
        ins = ins.split(); ok = [i for i in ins if i in cod]
        tot += esp; feito += len(ok)
        t.append(f"{n} & {esp} & {len(ok)} & {100*len(ok)//esp}\\% \\\\")
        lista.append(f"\\textbf{{{n}}} ({len(ok)}/{esp}): {', '.join(ok)}")
    t = [r"\begin{tabular}{lrrr}", r"\toprule", r"Categoria & Esperadas & Implementadas & Cobertura \\ \midrule", *t,
         r"\midrule", f"\\textbf{{Total}} & {tot} & {feito} & {100*feito//tot}\\% \\\\", r"\bottomrule", r"\end{tabular}"]
    escrever("isa_cobertura.tex", "\n".join(t))
    escrever("isa_lista.tex", "\\\\\n".join(lista))
    nomes = [i for _, _, ins in CATS for i in ins.split() if i in cod]
    por = -(-len(nomes)//3); blocos = []
    for k in range(3):
        b = [r"\begin{tabular}[t]{@{}l@{\hspace{5pt}}c@{\hspace{5pt}}c@{\hspace{5pt}}c@{}}", r"\toprule", r"Instr. & Opcode & F3 & Funct7 \\ \midrule"]
        for i in nomes[k*por:(k+1)*por]:
            op, f3, f7 = cod[i]
            f7 = f7 if re.fullmatch(r"[01]{7}", f7) else "--"
            b.append(f"{i} & {op} & {f3.replace('—','--')} & {f7} \\\\")
        b += [r" & & & \\"]*(por - len(nomes[k*por:(k+1)*por]))   # colunas da mesma altura
        blocos.append("\n".join(b + [r"\bottomrule", r"\end{tabular}"]))
    escrever("isa_codificacao.tex", "\\hfill\n".join(blocos))

# ---------------------------------------------------------------- verificação e firmware
def verificacao():
    h = RAIZ/"resultados/validacao_historica"
    L = [(c["nome"], c["pass"], c["total"], c["instrucoes"]) for c in json.loads((REL/"dados/verificacao.json").read_text())["campanhas_documentadas"]]
    d = json.loads((h/"directed/summary.json").read_text())["Zmmul"]
    L.append(("Testes dirigidos", d["pass"], d["cases"], d["compared_retired"]))
    def res(n): return [x for x in json.loads((h/f"extended/{n}_results.json").read_text()) if x["div"] == 0]
    q, a, r = res("qemu"), res("arch"), res("reset")
    ok = lambda xs: sum(x["status"] == "PASS" for x in xs)
    L += [("Comparação com QEMU", ok(q), len(q), sum(x["retired"] for x in q)),
          (r"\texttt{riscv-tests}", ok(a), len(a), None), ("Reset em instantes variados", ok(r), len(r), None)]
    t = [r"\begin{tabular}{lrr}", r"\toprule", r"Campanha & Aprovados & Instruções comparadas \\ \midrule"]
    t += [f"{n} & {br(p,0)}/{br(c,0)} & {'--' if i is None else br(i,0)} \\\\" for n, p, c, i in L]
    escrever("verificacao.tex", "\n".join(t + [r"\bottomrule", r"\end{tabular}"]))

def firmware(m):
    p = EVI/"firmware/resultado.json"
    if not p.exists(): sys.exit("ERRO: rode antes bash scripts/firmware.sh")
    r = json.loads(p.read_text())
    aviso = ""
    if r["rtl_sha256"] != hash_rtl(RAIZ/"experiments/pipeline_cla16/rtl"):
        aviso = pend("o RTL mudou depois deste teste; rode scripts/firmware.sh novamente")
    if r["estado"] != "PASS": aviso += pend("o firmware não passou nesta versão")
    escrever("firmware_aviso.tex", aviso)
    log = (EVI/"firmware/firmware.log").read_text().splitlines()
    escrever("firmware_log.txt", "\n".join([x for x in log if x.startswith("ciclo")][:3] + ["..."] + log[-6:]))
    m += macro("fwEstado", r["estado"]) + macro("fwCiclos", br(r["ciclos"], 0)) + macro("fwInstr", br(r["instrucoes"], 0))
    m += macro("fwCPI", br(r["ciclos"]/r["instrucoes"], 3)) + macro("fwSpeedup", br(835/r["ciclos"], 2))
    m += macro("fwPalavras", r["firmware_palavras"]) + macro("fwHash", r["firmware_sha256"][:16]) + macro("fwCommit", r["firmware_commit"][:10] or pend("commit do firmware")) + macro("fwXquatro", "0x"+r["x4"])
    return m

# ---------------------------------------------------------------- principal
def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for f in OUT.iterdir(): f.unlink()
    pid = cfg["execucao_principal"]
    ids = list(dict.fromkeys(cfg["execucoes_comparadas"] + [pid]))
    rs = {i: ler_execucao(i) for i in ids}; r = rs[pid]
    eq = cfg["equipe"]
    m = macro("docTitulo", cfg["titulo"]) + macro("docSubtitulo", cfg["subtitulo"])
    m += macro("docEquipe", esc(eq["nome"]) or pend("nome da equipe"))
    m += macro("docIntegrantes", ", ".join(map(esc, eq["integrantes"])) or pend("integrantes"))
    m += macro("docRepo", cfg["repositorio"])
    m += macro("docVideo", r"\url{%s}" % cfg["video_url"] if cfg["video_url"] else pend("link do vídeo"))
    logs = [re.search(r"^PASS \w+: (\d+)", p.read_text(), re.M) for p in (EVI/"modulos").glob("*/simulacao.log")]
    m += macro("docTbModulos", str(sum(map(bool, logs))))
    m += macro("docTbVerificacoes", f"{sum(int(x[1]) for x in logs if x):,}".replace(",", "."))
    m += macro("docRevisao", "Todo o material foi revisado pelos integrantes da equipe." if cfg["revisado_pela_equipe"] else pend("confirmar a revisão do material pela equipe"))
    m += macro("sinMHz", br(1000/r["periodo"], 0)) + macro("sinDie", br(r["die"], 4)) + macro("sinWns", br(r["wns"], 2, True))
    m += macro("sinDens", "n/d" if r["util"] is None else br(r["util"], 2)+r"\%")
    m += macro("sinAmbiente", r["ambiente"]) + macro("sinRun", r"\texttt{%s}" % esc(r["run"]))
    m += macro("sinResumoTiming", "timing fechado em todos os corners" if min(r["wns"], r["hold_pior"]) >= 0
               else "timing atendido no corner típico, mas não no corner lento" if r["tt_pior"] >= 0 and r["hold_pior"] >= 0
               else "timing ainda não atendido")
    pre = json.loads((RAIZ/"resultados/auditoria/sintese_pre_layout.json").read_text())
    multi = dict(area=83164, atraso=6.457, ciclos=835)   # versão multiciclo, Tabela 2
    ganho = multi["ciclos"]*multi["atraso"]/(int(re.sub(r"\D", "", re.search(r"fwCiclos\}\{([^}]*)\}", firmware("")).group(1)))*pre["timing_ns"])
    m += macro("preAreaAumento", br(100*(pre["area_um2"]/multi["area"]-1), 0)) + macro("preGanho", br(ganho, 1))
    m += macro("sinConclusaoTiming", conclusao_timing(r))
    m += macro("preArea", br(pre["area_um2"], 0)) + macro("preAtraso", br(pre["timing_ns"], 3)) + macro("preFmax", br(pre["fmax_MHz"], 0))
    m = firmware(m)
    escrever("macros.tex", m)
    escrever("sintese_tabela.tex", tabela_execucoes([rs[i] for i in ids], pid))
    escrever("sintese_local.tex", tabela_local())
    escrever("sintese_timing.tex", tabela_timing(r))
    escrever("sintese_texto.tex", texto_sintese(r))
    escrever("sintese_arquivos.tex", arquivos_sintese(r) + "\n\n\\smallskip " + cfg["execucoes"][pid].get("nota_config", ""))
    escrever("sintese_rtl.tex", texto_netlist(pid) if r["rtl_ok"]
             else pend("confirmar que o RTL desta execução é o do repositório"))
    escrever("limitacoes.tex", limitacoes(r))
    escrever("layout.tex", imagem([EVI/"sintese"/pid/"layout.png"], "width=.62\\linewidth,height=8.5cm,keepaspectratio",
                                  f"imagem do GDSII da execução {esc(pid)}"))
    dp = EVI/"datapath.png"
    escrever("datapath_nativo.tex", (r"\begin{figure}[H]\centering\includegraphics[width=\linewidth,height=8cm,keepaspectratio]{evidencias/datapath.png}"
             r"\caption{Datapath montado no ChipInventor: \texttt{pipeline\_control} no centro e os 15 blocos ligados a ele.}\end{figure}"
             "\n" r"A montagem tem 16 instâncias, 92 ligações internas e 20 portas externas. O \texttt{hdl.v} gerado pela plataforma traz os módulos do desenho, mas não os sete módulos internos que eles usam (como \texttt{muldiv} e \texttt{barrel\_shifter}). Com esses sete acrescentados, a simulação coincidiu ciclo a ciclo com o RTL no firmware oficial e em 50 programas aleatórios. A síntese entregue não partiu deste diagrama: usou o mesmo RTL, enviado em texto ao projeto \texttt{ChampionCHIP\_RV32\_Pipeline}.") if dp.exists() else pend("captura do datapath montado no ChipInventor"))
    evidencias_modulos(); isa(); verificacao()
    for tex in (REL/"secoes").rglob("*.tex"):
        pendencias.extend(re.findall(r"\\pendente\{([^}]*)\}", tex.read_text()))
    (REL/"build/pendencias.txt").write_text("\n".join(pendencias)+"\n" if pendencias else "")
    print(f"execução principal: {pid} | pendências: {len(pendencias)} (build/pendencias.txt)")
    if "--final" in sys.argv and pendencias:
        print("\n".join("  - "+p for p in pendencias)); sys.exit("Versão final bloqueada: resolva as pendências acima.")

main()
