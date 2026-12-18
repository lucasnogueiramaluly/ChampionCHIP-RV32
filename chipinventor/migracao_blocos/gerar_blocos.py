from pathlib import Path
import re, hashlib, csv, shutil, json
out=Path(__file__).resolve().parent
root=out.parents[1]
src=root/'experiments/pipeline_cla16/rtl'
rtl=out/'rtl_original'
shutil.copytree(src,rtl,dirs_exist_ok=True)
modules={}
for f in sorted(src.iterdir()):
    t=f.read_text()
    # modules are not commented out in the frozen sources; check names below
    for m in re.finditer(r'(?m)^\s*module\s+(\w+)\b[\s\S]*?\bendmodule\b', t):
        name=m.group(1)
        assert name not in modules,name
        modules[name]=(f.name,m.group().strip()+'\n')
assert len(modules)==29,len(modules)
def balance(s,i):
    assert s[i]=='('
    level=1
    for j in range(i+1,len(s)):
        if s[j]=='(': level+=1
        elif s[j]==')':
            level-=1
            if level==0: return j
    raise ValueError(s[i:i+100])
def header(s):
    m=re.search(r'\bmodule\s+\w+\s*',s); i=m.end()
    if s[i]=='#':
        i=s.index('(',i); i=balance(s,i)+1
    i=s.index('(',i); j=balance(s,i)
    return i,j,s[i+1:j]
def ports(s):
    i,j,h=header(s)
    h=re.sub(r"//[^\n]*|/\*[\s\S]*?\*/","",h)
    pars=[]
    mode=width=None
    for item in h.split(','):
        item=item.strip()
        m=re.match(r'(input|output|inout)\b\s*(?:(?:wire|logic|reg|signed)\s+)*(\[[^\]]+\])?\s*(\w+)\s*$',item)
        if m: mode,width,name=m.groups()
        else:
            assert re.fullmatch(r'\w+',item),item
            name=item
        pars.append((name,mode,width or ''))
    return pars
core=modules['rv32im_core'][1]
core_ports=ports(core)
# Derive single-module block variants only; do not modify frozen original.
# Default changes bind the known competition profile without relying on GUI macros.
changes={
'adder_subtractor': [('parameter int BLOCK_WIDTH = `ADDER_BLOCK_WIDTH','parameter int BLOCK_WIDTH = 16')],
'cla_block':[('parameter int N = 4','parameter int N = 16')],
'xicrc':[('SWAP_OPERANDS=0','SWAP_OPERANDS=1')],
'rv32im_core':[('ENABLE_DIV=1','ENABLE_DIV=0'),('CRC_SWAP_OPERANDS=0','CRC_SWAP_OPERANDS=1')],
'championchip_system':[('CRC_SWAP_OPERANDS=0','CRC_SWAP_OPERANDS=1')],
}
blocks=out/'blocos'
blocks.mkdir(exist_ok=True)
sets={}
for name,(f,t) in modules.items():
    for old,new in changes.get(name,[]):
        assert t.count(old)==1,(name,old)
        t=t.replace(old,new)
    if name=='alu': t='`timescale 1ns/1ps\n'+t
    sets[name]=t
    (blocks/(name+'.sv')).write_text(t)
# Parse real core submodule instances, keeping all expressions and port mappings.
insts=[]
for m in re.finditer(r'(?m)^\s*('+'|'.join(re.escape(n) for n in modules)+r')\s+(?:(#)\s*)?',core):
    typ=m.group(1)
    if typ=='rv32im_core': continue
    i=m.end(); params=''
    if m.group(2):
        assert core[i]=='('
        j=balance(core,i); params=core[i+1:j]; i=j+1
    n=re.match(r'\s*(\w+)\s*\(',core[i:]); assert n,(typ,core[i:i+100])
    instance=n.group(1); a=i+n.end()-1; b=balance(core,a)
    assert core[b+1]==';'
    conns={}
    k=a+1
    while k<b:
        p=re.match(r'\s*\.(\w+)\s*\(',core[k:]); assert p,core[k:k+100]
        start=k+p.end()-1; end=balance(core,start)
        conns[p.group(1)]=core[start+1:end]
        k=end+1
        if k<b:
            comma=re.match(r'\s*,\s*',core[k:]); assert comma,core[k:k+30]; k+=comma.end()
    decls=ports(modules[typ][1])
    assert set(conns)=={v[0] for v in decls},(typ,conns,decls)
    insts.append((m.start(),b+2,typ,instance,params,decls,conns))
assert len(insts)==15,len(insts)
# Generate routing/control shell and graphical assembly. Instance ports all explicit.
# The shell keeps the frozen sequential logic, parameter names and internal expressions.
extra=[]; assignments=[]; wires=[]; instances=[]; connections=[]; replacements=[]
for a,b,typ,name,params,decls,conns in insts:
    local=[]; imap=[]
    for port,direction,width in decls:
        wire=f'{name}__{port}'
        expr=conns[port]
        w=(width+' ') if width else ''
        shell_dir={'input':'output','output':'input'}[direction]
        extra.append(f' {shell_dir} wire {w}{wire}')
        wires.append(f' wire {w}{wire};')
        local.append(f' assign {wire} = {expr};' if direction=='input' else f' assign {expr} = {wire};')
        imap.append(f'.{port}({wire})')
        connections.append([name,typ,port,direction,width or '1 bit',wire,expr, f'pipeline_control.{wire} -> {name}.{port}' if direction=='input' else f'{name}.{port} -> pipeline_control.{wire}'])
    # Explicit CRC parameters preserve frozen profile; other instances had no overrides.
    if params:
        assert typ=='xicrc',typ
        params=".POLY(16'h1021),.LSB_FIRST(0),.SWAP_OPERANDS(1),.LOW_BYTE_FIRST(0),.XOR_OUT(16'h0000)"
    instances.append(f' {typ} '+(f'#({params}) ' if params else '')+f'{name}(\n  '+',\n  '.join(imap)+'\n );')
    replacements.append((a,b,'\n // Moved instance '+name+' to the graphical top. Original expressions preserved.\n'+'\n'.join(local)))
shell=core
for a,b,new in reversed(replacements): shell=shell[:a]+new+shell[b:]
i,j,h=header(shell)
shell=shell[:j]+',\n'+',\n'.join(extra)+'\n'+shell[j:]
shell=shell.replace('module rv32im_core','module pipeline_control',1)
shell=shell.replace('ENABLE_DIV=1','ENABLE_DIV=0',1).replace('CRC_SWAP_OPERANDS=0','CRC_SWAP_OPERANDS=1',1)
graph=out/'montagem_visual'
graph.mkdir(exist_ok=True)
(graph/'pipeline_control.sv').write_text('// Derived mechanically from frozen rv32im_core; state/control unchanged.\n'+shell)
# Reuse the original external ports; shell trap is an output reg, top is wire.
top_portdecls=[f' {direction} wire '+(width+' ' if width else '')+name for name,direction,width in core_ports]
top_header='module top(\n'+',\n'.join(top_portdecls)+'\n);\n'
extern=[n for n,d,w in core_ports]
shell_ports=extern+[r[5] for r in connections]
assert len(shell_ports)==len(set(shell_ports))
top=top_header+'\n'.join(wires)+'\n pipeline_control #(.ENABLE_DIV(0),.CRC_SWAP_OPERANDS(1),.FORWARD(1)) u_pipeline(\n  '+',\n  '.join(f'.{p}({p})' for p in shell_ports)+'\n );\n'+'\n'.join(instances)+'\nendmodule\n'
(graph/'top_esperado.sv').write_text('// Reference for the diagram generated by ChipInventor; not the native diagram itself.\n'+top)
with (graph/'ligacoes.csv').open('w',newline='') as f:
    w=csv.writer(f); w.writerow(['instancia','tipo','porta','direcao_no_bloco','largura','fio','expressao_original','ligacao']); w.writerows(connections)
with (graph/'portas_externas.csv').open('w',newline='') as f:
    w=csv.writer(f); w.writerow(['porta','direcao','largura','ligacao']); w.writerows((name,d,w or '1 bit',f'top.{name} <-> u_pipeline.{name}') for name,d,w in core_ports)
# Reference wrapper matching public interface and frozen params.
ref=out/'montagem_hierarquica'
ref.mkdir(exist_ok=True)
(ref/'top.sv').write_text(top_header+" rv32im_core #(.ENABLE_DIV(0),.CRC_SWAP_OPERANDS(1),.FORWARD(1)) u_core(\n  "+',\n  '.join(f'.{p}({p})' for p in extern)+'\n );\nendmodule\n')
# Dependency graph manual audit, selective inclusion avoids inactive alternate modules.
deps={
'adder_subtractor':['cla_block'],'alu':['adder_subtractor','barrel_shifter','mag_comparator'],
'mag_comparator':['agtb'],'pc_plus_4':['adder_subtractor'],'pc_plus_imm':['adder_subtractor'],
'muldiv':['csa_step'],'rv32im_m_extension':['muldiv'],
'rv32im_core':list(dict.fromkeys(i[2] for i in insts)),
'champion_memory_map':['champion_rom','champion_ram'],
'championchip_system':['rv32im_core','champion_memory_map']}
ordered=[]
def add(x):
    if x in ordered:return
    for y in deps.get(x,[]):add(y)
    ordered.append(x)
# start with pilot and alu family then others
for x in ['alu_src_mux','alu','rv32im_core']:add(x)
core_set=ordered.copy()
for name in ['championchip_system','four_bit_adder','program_counter','rv32im_multicycle_control']:add(name)
assert set(ordered)==set(modules)
with (out/'inventario_blocos.csv').open('w',newline='') as f:
    w=csv.writer(f); w.writerow(['ordem','modulo','arquivo_original','dependencias','escopo','portas','linhas','codigo'])
    for num,name in enumerate(ordered,1):
        s=sets[name]; ps=ports(s)
        scope='core' if name in core_set else ('sistema_simulacao' if name in ['championchip_system','champion_memory_map','champion_rom','champion_ram'] else 'legado_nao_instanciado')
        w.writerow([num,name,modules[name][0],'; '.join(deps.get(name,[])),scope,len(ps),len(s.splitlines()),f'blocos/{name}.sv'])
with (out/'portas_blocos.csv').open('w',newline='') as f:
    w=csv.writer(f); w.writerow(['modulo','porta','direcao','largura']); w.writerows((name,p,d,width or '1 bit') for name in ordered for p,d,width in ports(sets[name]))
# files lists for tests; core and graphical alternatives mutually exclusive
(out/'core_sources.f').write_text('\n'.join('blocos/'+n+'.sv' for n in core_set)+'\nmontagem_hierarquica/top.sv\n')
(out/'visual_sources.f').write_text('\n'.join('blocos/'+n+'.sv' for n in core_set if n!='rv32im_core')+'\nmontagem_visual/pipeline_control.sv\nmontagem_visual/top_esperado.sv\n')
# Explicit system wrapper is existing, candidate default specialized; separate scenario.
(out/'sistema_sources.f').write_text('\n'.join('blocos/'+n+'.sv' for n in ordered if n in core_set or n in ['championchip_system','champion_memory_map','champion_rom','champion_ram'])+'\n')
# Structural checks: all original instances mapped, no original module instance left in shell.
assert len(insts)==15
assert len(connections)==sum(len(i[5]) for i in insts)
assert len(shell_ports)==len(ports(shell))
assert all((rtl/f.name).read_bytes()==f.read_bytes() for f in src.iterdir())
assert all(len(re.findall(r'\bmodule\s+'+name+r'\b',sets[name]))==1 for name in modules)
(out/'testbench').mkdir(exist_ok=True)
shutil.copy2(root/'chipinventor/template/design/testbench/tb_smoke.v',out/'testbench/tb_smoke.v')
(out/'alteracoes_defaults.json').write_text(json.dumps(changes,indent=2,ensure_ascii=False)+'\n')
(out/'auditoria_preparacao.txt').write_text(f'RTL original: 23 arquivos copiados byte a byte.\nDefinicoes: {len(modules)} modulos (inclui auxiliares e legados).\nModulos na hierarquia do core: {len(core_set)}.\nInstancias diretas do core: {len(insts)}.\nConexoes internas explicitas: {len(connections)}.\nPortas externas: {len(extern)}.\nVerificacoes estruturais de geracao: PASS.\nCompilacao, simulacao, equivalencia formal e importacao GUI: NAO EXECUTADAS neste ambiente.\n')
print((out/'auditoria_preparacao.txt').read_text())
