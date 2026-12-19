#!/usr/bin/env python3
"""Gera o roteiro completo e um por pessoa. Edite as falas aqui e rode: python3 gerar_roteiros.py (requer python-docx)."""
from pathlib import Path
from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor

AQUI = Path(__file__).parent
PPM, TROCA = 130, 3   # palavras por minuto; segundos a cada troca de cena
AZUL = RGBColor(0x1F, 0x5C, 0x87)

# (título, pessoa, o que mostrar, [parágrafos])
CENAS = [
("Abertura", "Sophia", "Título do projeto, nome da equipe e imagem do layout ao fundo.", [
 "Olá! Somos a equipe RISCos, e este é o ChampionCHIP-RV32, um processador RISC-V de 32 bits. Ele executa as 47 instruções pedidas na competição: a base RV32I, a multiplicação da extensão Zmmul e o cálculo de CRC da extensão Xicrc. Nosso objetivo foi um núcleo rápido, compacto e bem verificado, levado do código até o layout em tecnologia SKY130."]),
("Arquitetura", "Diego", "Figura 1 do relatório (datapath), destacando cada estágio quando for citado. Por alguns segundos, o processador montado no ChipInventor (Figura 2).", [
 "O processador tem um pipeline de cinco estágios: busca, decodificação, execução, acesso à memória e escrita do resultado. É como uma linha de montagem: enquanto uma instrução é executada, a próxima já está sendo decodificada. Partimos de um núcleo que fazia tudo em um ciclo, passamos por uma versão multiciclo e chegamos ao pipeline. No firmware oficial, a execução caiu de 835 para 379 ciclos, cerca de 2,2 vezes menos.",
 "As memórias ficam fora do núcleo e conversam com ele por sinais de pedido e resposta. Assim, o processador funciona mesmo quando a memória demora a responder. Seguimos o mapa do Block Guide: o programa começa no endereço 0x00400000, e os dados, em 0x10010000."]),
("Funcionamento do pipeline", "Luanna", "Waveform do rv32im_core (Figura 21 do relatório). Depois, a Figura 1 com as linhas azuis de encaminhamento em destaque.", [
 "O desafio do pipeline são as dependências. Se uma soma produz um valor que a próxima instrução já precisa, esperar custa ciclos. Por isso usamos encaminhamento: o resultado vai direto para a execução, antes de ser gravado no banco de registradores. Quando o dado ainda vem da memória, o processador espera só o necessário. E, se um desvio é tomado, as instruções buscadas no caminho errado são descartadas.",
 "Vejam neste waveform. O sinal retire indica que uma instrução terminou, e retire_pc mostra qual foi. Quando aparecem instruções terminando em ciclos seguidos, o pipeline está cheio. Os intervalos são as esperas por dado da memória ou por um desvio."]),
("Módulos", "Bruno", "Diagramas da ULA (Figura 7) e do multiplicador (Figura 12) no ChipInventor. Depois, o waveform da ULA (Figura 7).", [
 "Cada bloco foi escolhido por comparação. Na ULA, o somador antecipa o vai-um em blocos de 16 bits, o que reduz o caminho crítico. O multiplicador trabalha em quatro passos de 8 bits, com muito menos área do que um multiplicador de um só passo. Já o CRC é calculado em um único ciclo de execução.",
 "Aqui está o teste da ULA: a linha result é a saída do circuito, e a linha esperado é a resposta calculada pelo teste. As duas coincidem em todas as operações, com e sem sinal."]),
("Testes", "Bruno", "Terminal com os 26 resultados PASS. Depois, a Tabela 8 do relatório.", [
 "Cada um dos 26 módulos tem seu próprio testbench, com mais de 205 mil verificações no total. Também testamos os testes: colocamos um erro de propósito em cada módulo, e todos foram detectados.",
 "Além disso, o núcleo completo foi comparado, instrução por instrução, com um modelo independente escrito em Python e com o emulador QEMU. Variamos a velocidade da memória, as dependências e os desvios, porque é nessas combinações que um pipeline costuma falhar."]),
("Firmware oficial", "Sophia", "ChipInventor, projeto RISCos_Firmware: SIMULATE > Advanced Simulation, com o fim do log (RESULTADO PASS) e o waveform com retire_pc = 4003ec e x4 = 0.", [
 "Agora, o firmware oficial, rodando no ChipInventor. Ele testa as instruções em sequência e, se tudo der certo, escreve zero no registrador x4. Aqui está o fim da execução: o processador chega ao laço de sucesso, com x4 igual a zero, depois de 249 instruções em 379 ciclos. O resultado é aprovado.",
 "Fomos além: rodamos o mesmo firmware na netlist final, extraída depois do layout, ao lado do código original. Com mais 100 programas aleatórios, foram 75 mil ciclos sem nenhuma diferença."]),
("Resultados do OpenLane", "Lucas", "Tabela 9 do relatório (resultados físicos), destacando área, densidade, DRC, LVS e setup.", [
 "A implementação física foi feita no ChipInventor, com OpenLane. O chip ocupa 0,45 milímetro quadrado, com densidade de 35%, sem erros de DRC nem de LVS. O alvo foi 80 megahertz. Na condição típica, o circuito atende a esse clock com folga. Na condição mais lenta, ainda não: estimamos um limite perto de 62 megahertz. Também restam ajustes de antena e fanout. Mostramos isso com transparência, porque são os próximos passos para a fabricação.",
 "Antes de escolher esta versão, comparamos outras implementações, com clocks e ocupações diferentes. Reduzir a ocupação deu mais espaço para os fios e melhorou o tempo no pior caso, em troca de um chip um pouco maior."]),
("Layout final", "Luanna", "Figura 23 do relatório (layout), com zoom lento.", [
 "Este é o layout final do nosso processador, pronto para as próximas otimizações. Cada cor é uma camada do chip, e várias delas são de metal. As regiões mais densas concentram a lógica e as conexões, e o espaço livre ao redor facilita o roteamento."]),
("Encerramento", "Lucas", "Layout, nomes da equipe e link do repositório. Se possível, todos aparecem na tela.", [
 "Em resumo: 47 instruções, firmware oficial aprovado e um projeto que vai do código ao layout, todo documentado no repositório. Nós somos a equipe RISCos. Agradecemos a atenção!"]),
]

# pessoa: (como dizer, para entender, perguntas)
APOIO = {
"Lucas": (["SKY130: “sky um-três-zero”", "DRC, LVS: soletrar, “dê-erre-cê” e “ele-vê-esse”", "fanout: “fén-aut”"],
 ["DRC confere se o desenho respeita as regras de fabricação. LVS confere se o desenho corresponde ao circuito.",
  "Setup é a folga de tempo até a borda do clock. No típico sobram 3,90 ns; no pior caso faltam 3,67 ns, em um período de 12,5 ns.",
  "Os 62 MHz são uma estimativa: 12,5 + 3,67 = 16,2 ns. Não houve uma síntese nessa frequência."],
 [("Por que entregar com setup negativo?", "O clock de 80 MHz é atendido na condição típica, e declaramos o limite no pior caso. O circuito funciona em clock menor; refazer a síntese com outro alvo é o próximo passo."),
  ("O que mudou entre as duas sínteses?", "A ocupação alvo, de 35% para 30%. O pior setup melhorou de −4,35 para −3,67 ns, e a área subiu de 0,387 para 0,450 mm²."),
  ("O que é violação de antena?", "Um fio longo pode acumular carga durante a fabricação e danificar a porta de um transistor. Restam 75 nets para corrigir antes de fabricar.")]),
"Luanna": (["retire: “ritáier”", "waveform: “uêiv-form”", "pipeline: “páip-láin”"],
 ["Encaminhamento (forwarding) leva o resultado de um estágio adiantado direto para a entrada da execução.",
  "Se a instrução anterior é uma leitura da memória, o dado ainda não existe. Por isso o pipeline precisa esperar.",
  "Um desvio é resolvido na execução. Se ele é tomado, as instruções mais novas são jogadas fora."],
 [("O processador prevê desvios?", "Não. Ele segue buscando em sequência e descarta o que buscou se o desvio for tomado."),
  ("Como ele garante o resultado certo com tantas instruções ao mesmo tempo?", "As instruções terminam em ordem, e o controle detecta dependências, encaminha o valor mais recente ou espera."),
  ("O layout inclui as memórias?", "Não. Ele contém apenas o núcleo; ROM e RAM são modelos usados na simulação.")]),
"Sophia": (["RISC-V: “risc-faive”", "Zmmul: “zê-ême-mul”; Xicrc: “xis-i-cê-erre-cê”", "netlist: “nét-list”"],
 ["O firmware oficial tem 259 palavras. O fim com sucesso é no endereço 0x004003ec; se algo falha, x4 recebe 0xFFFFFFFF.",
  "Netlist é a lista das portas lógicas e conexões do chip. Ela mostra que o circuito sintetizado se comporta como o código.",
  "Essa comparação é funcional, sem atrasos. O tempo é avaliado separadamente, na análise de timing."],
 [("Por que 379 ciclos para 249 instruções?", "Porque há esperas por dados da memória, desvios tomados e multiplicações. A média é de 1,52 ciclo por instrução."),
  ("O que rodou no ChipInventor?", "O código RTL do processador com memórias de simulação e o firmware oficial. O log é igual ao da execução local."),
  ("Quais instruções são suportadas?", "As 47 pedidas: a base RV32I, quatro multiplicações e três de CRC. ECALL e EBREAK param a execução e ativam trap.")]),
"Diego": (["pipeline: “páip-láin”", "0x00400000: “zero xis, zero zero, quarenta, zero zero zero zero” ou só mostrar na tela", "datapath: “dêita-péf”"],
 ["Os cinco estágios são IF, ID, EX, MEM e WB.",
  "Monociclo: uma instrução inteira por ciclo, com clock lento. Multiciclo: vários ciclos por instrução. Pipeline: várias instruções em andamento.",
  "Pedido e resposta (ready/valid): a transferência só acontece quando os dois lados estão prontos."],
 [("Por que pipeline, e não multiciclo?", "No mesmo firmware, foram 379 ciclos em vez de 835. O Block Guide descreve um multiciclo, mas admite outras organizações."),
  ("Só dividir em estágios já resolveu?", "Não. Sem encaminhamento, eram 815 ciclos. O grande ganho veio do encaminhamento e da busca de instruções."),
  ("O que é CPI?", "Ciclos por instrução. O nosso é 1,52 no firmware oficial; o ideal de um pipeline simples é 1.")]),
"Bruno": (["testbench: “test-bentch”", "QEMU: “quiú-ému”", "ULA: “ula”; CRC: “cê-erre-cê”"],
 ["O somador calcula o vai-um (carry) antecipadamente, em blocos. Com blocos de 16 bits, o atraso estimado do núcleo caiu de 11,0 para 5,3 ns em relação a blocos de 4 bits.",
  "O multiplicador soma parciais sem propagar o vai-um a cada passo (carry-save). São quatro passos, mais alguns ciclos de controle.",
  "Testar os testes: se um defeito colocado de propósito não fosse detectado, o teste não serviria."],
 [("Por que não multiplicar em um ciclo só?", "Na comparação isolada, ele ocupava 10,4 contra 3,8 mil portas equivalentes e tinha atraso maior: 2,45 contra 0,72 ns."),
  ("O CRC também foi comparado com o QEMU?", "Não, porque a extensão Xicrc é própria da competição. Ela foi conferida com o modelo em Python e com o firmware oficial."),
  ("Para que serve o comparador?", "Para as instruções SLT e SLTU e para todos os desvios condicionais, com e sem sinal.")]),
}
CHECK = ["Fechar abas pessoais e notificações. Não mostrar e-mail nem senha.",
         "Ensaiar em voz alta duas vezes, com cronômetro.",
         "Gravar em local silencioso, com o celular ou microfone na mesma distância.",
         "Gravar cada cena em um arquivo separado, com dois segundos de silêncio no começo e no fim."]

def tempos():
    t, out = 0, []
    for _, _, _, f in CENAS:
        d = round(len(" ".join(f).split()) / PPM * 60); out.append((t, t + d)); t += d + TROCA
    return out
TP = tempos(); mmss = lambda s: f"{s//60}:{s%60:02d}"
palavras = lambda i: len(" ".join(CENAS[i][3]).split())

def sombra(el, cor):
    s = OxmlElement("w:shd"); s.set(qn("w:val"), "clear"); s.set(qn("w:color"), "auto"); s.set(qn("w:fill"), cor); el.append(s)

def novo(titulo, sub):
    d = Document(); s = d.sections[0]
    s.page_width, s.page_height = Cm(21), Cm(29.7); s.left_margin = s.right_margin = Cm(2.2); s.top_margin = s.bottom_margin = Cm(1.7)
    n = d.styles["Normal"]; n.font.name = "Calibri"; n.font.size = Pt(11); n.paragraph_format.space_after = Pt(6)
    for k, tam in (("Title", 24), ("Heading 1", 15), ("Heading 2", 12)):
        st = d.styles[k]; st.font.name = "Calibri"; st.font.size = Pt(tam); st.font.color.rgb = AZUL; st.font.bold = True
        rf = st.element.get_or_add_rPr().get_or_add_rFonts()
        for a in ("asciiTheme", "hAnsiTheme", "eastAsiaTheme", "cstheme"): rf.attrib.pop(qn("w:" + a), None)
    d.core_properties.title = titulo; d.core_properties.author = "Equipe RISCos"
    d.add_paragraph(titulo, style="Title"); d.add_paragraph(sub)
    p = s.footer.paragraphs[0]; p.alignment = WD_ALIGN_PARAGRAPH.CENTER; r = p.add_run("Equipe RISCos – ChampionCHIP-RV32"); r.font.size = Pt(9)
    return d

def rotulo(d, nome, texto):
    p = d.add_paragraph(); p.paragraph_format.keep_with_next = True; p.add_run(nome + " ").bold = True; p.add_run(texto)

def fala(d, pars):
    t = d.add_table(1, 1); c = t.rows[0].cells[0]; sombra(c._tc.get_or_add_tcPr(), "E8F1F8")
    cs = OxmlElement("w:cantSplit"); t.rows[0]._tr.get_or_add_trPr().append(cs)
    for i, x in enumerate(pars):
        p = c.paragraphs[0] if i == 0 else c.add_paragraph()
        r = p.add_run(x); r.font.size = Pt(13); p.paragraph_format.line_spacing = 1.25; p.paragraph_format.space_before = Pt(4)
    e = d.add_paragraph(); e.paragraph_format.space_after = Pt(0); e.paragraph_format.line_spacing = Pt(8)

def tabela(d, cab, linhas, larg):
    t = d.add_table(1, len(cab)); t.style = "Table Grid"; t.autofit = False
    h = OxmlElement("w:tblHeader"); t.rows[0]._tr.get_or_add_trPr().append(h)
    for c, x in zip(t.rows[0].cells, cab):
        c.paragraphs[0].add_run(x).bold = True; sombra(c._tc.get_or_add_tcPr(), "D5E5F0")
    for l in linhas:
        for c, x in zip(t.add_row().cells, l): c.text = str(x)
    for c, w in zip(t.columns, larg): c.width = Cm(w)
    for r in t.rows:
        for c, w in zip(r.cells, larg): c.width = Cm(w)
        for c in r.cells: c.paragraphs[0].paragraph_format.space_after = Pt(2)
    d.add_paragraph()

def lista(d, itens, marca=None):
    for x in itens:
        d.add_paragraph(("☐ " if marca else "") + x, style=None if marca else "List Bullet").paragraph_format.space_after = Pt(2)

def completo():
    d = novo("Roteiro do vídeo – completo", "ChampionCHIP eXperience, Fase 2. O vídeo deve ter de 5 a 7 minutos e ficar no YouTube.")
    d.add_heading("Quem fala o quê", 1)
    tabela(d, ["Cena", "Quem", "Tempo", "Assunto"], [(i+1, c[1], f"{mmss(TP[i][0])} a {mmss(TP[i][1])}", c[0]) for i, c in enumerate(CENAS)], (1.5, 3, 3.6, 8.4))
    tot = {}
    for i, c in enumerate(CENAS): tot[c[1]] = tot.get(c[1], 0) + palavras(i)
    d.add_paragraph(f"Duração prevista: {mmss(TP[-1][1])}, com {PPM} palavras por minuto e {TROCA} segundos por troca de cena. "
                    "Palavras por pessoa: " + ", ".join(f"{k} {v}" for k, v in tot.items()) + ".")
    d.add_paragraph("As falas são sugestões. Cada pessoa adapta a sua e precisa entender o que diz, pois pode haver arguição oral. Os números são da síntese de 17/12/2026 (80 MHz, 30%); se ela mudar, as cenas 7 e 8 mudam.")
    d.add_heading("Roteiro", 1)
    for i, (t, q, tela, f) in enumerate(CENAS):
        d.add_heading(f"Cena {i+1} – {t} – {q} ({mmss(TP[i][0])} a {mmss(TP[i][1])})", 2)
        rotulo(d, "Na tela:", tela); fala(d, f)
    d.add_heading("Antes de gravar", 1); lista(d, CHECK + ["Cena 6: no projeto RISCos_Firmware, não clicar em BLOCKS, porque isso substitui o código."], 1)
    d.add_heading("Antes de enviar", 1)
    lista(d, ["Duração entre 5:00 e 7:00.", "Vídeo público ou não listado, nunca privado. Testar em janela anônima.",
              "Link em relatorio/config.json e PDF recompilado.", "Toda a equipe assistiu e aprovou."], 1)
    d.save(AQUI / "Roteiro_completo.docx")

def individual(q):
    ix = [i for i, c in enumerate(CENAS) if c[1] == q]; dur = sum(TP[i][1] - TP[i][0] for i in ix)
    grupos = len(ix); dizer, entender, perg = APOIO[q]
    d = novo(f"Roteiro do vídeo – {q}", f"Você tem {grupos} {'cena' if grupos == 1 else 'cenas'}, com cerca de {mmss(dur)} de fala. O vídeo todo tem {mmss(TP[-1][1])}.")
    d.add_heading("Suas falas", 1)
    for i in ix:
        t, _, tela, f = CENAS[i]
        d.add_heading(f"Cena {i+1} – {t} ({mmss(TP[i][0])} a {mmss(TP[i][1])})", 2)
        if i == 0: rotulo(d, "Você entra:", "abrindo o vídeo.")
        else:
            ant = CENAS[i-1]; fim = " ".join(ant[3][-1].split()[-7:])
            rotulo(d, "Você entra:", f"depois de {ant[1]} terminar com “… {fim}”" if ant[1] != q else "em seguida, continuando a sua fala da cena anterior.")
        rotulo(d, "Na tela:", tela); fala(d, f)
        rotulo(d, "Depois de você:", f"{CENAS[i+1][1]}, com a cena {i+2} ({CENAS[i+1][0]})." if i+1 < len(CENAS) and CENAS[i+1][1] != q else ("você continua." if i+1 < len(CENAS) else "fim do vídeo."))
    d.add_heading("Como dizer", 1); lista(d, dizer)
    d.add_heading("Para entender a sua parte", 1); lista(d, entender)
    d.add_heading("Perguntas possíveis", 1)
    for p, r in perg:
        a = d.add_paragraph(); a.paragraph_format.keep_with_next = True; a.paragraph_format.space_after = Pt(0); a.add_run(p).bold = True; d.add_paragraph(r)
    d.add_heading("Antes de gravar", 1)
    lista(d, CHECK + (["Deixar o projeto RISCos_Firmware aberto em Advanced Simulation. Não clicar em BLOCKS, porque isso substitui o código."] if q == "Sophia" else []), 1)
    d.save(AQUI / f"Roteiro_{q}.docx")

if __name__ == "__main__":
    completo()
    for q in APOIO: individual(q)
    print("duração", mmss(TP[-1][1]), {q: sum(palavras(i) for i, c in enumerate(CENAS) if c[1] == q) for q in APOIO})
