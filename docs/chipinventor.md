[Voltar ao índice](../README.md)

# ChipInventor: importação modular e implementação física

Existem dois objetivos distintos: conservar o projeto físico que já gerou GDS e produzir os diagramas nativos e testbenches que o guia exige. Não editar o projeto físico para tentar recuperar a hierarquia. Criar um projeto separado, quando o acesso à plataforma permitir.

## Importação planejada
1. Somador, comparador, shifter e ALU; depois register file, immediate generator e decode.
2. Branch e multiplexadores, load/store, CRC e multiplicador/wrapper.
3. Núcleo pipeline e, separadamente, sistema de memória para simulação. Preservar parâmetros e interfaces.
4. Testar cada módulo e capturar diagrama e waveform na plataforma. Se o editor não converter RTL em blocos, construir somente a representação hierárquica necessária sem reimplementar os circuitos. Confirmar aceitação do procedimento com a organização.
5. Recuperar o PASS histórico do firmware e repetir na montagem final; guardar resultado, PC final e x4; validar a correspondência com a versão física.

Os 23 arquivos originais estão em `experiments/pipeline_cla16/rtl/`. Alguns são auxiliares ou legados; não alegar que todos estão instanciados. Diagramas Mermaid são guias de estudo, não evidências nativas. A compatibilidade da importação modular ainda não foi demonstrada.

## Elaborar o top localmente
Execute `bash scripts/preparar_chipinventor.sh`. Ele verifica hashes, cria uma nova área `build/chipinventor/`, copia o RTL sem alteração e chama o script original de elaboração. Requer Yosys; Icarus/vvp são necessários para smoke. O teste smoke não substitui firmware oficial. O top preservado em `chipinventor/reference/top.v` é o snapshot do pacote de migração; não é afirmado ser o arquivo idêntico do build vencedor. Seu SHA-256 difere do top baixado da nuvem mencionado no dossiê.

O config da migração é histórico (125 MHz, DELAY 0). Para a run mais recente os valores efetivos são 80 MHz, 30%, 0,45, AREA 0. `config_80MHz_u30_exemplo.json` é uma reconstrução mínima baseada em métricas, não o arquivo original do servidor. O próximo teste DELAY 0 está apenas planejado.

Não clique em BLOCKS/Save All no projeto físico sem backup: o editor pode regenerar ou apagar HDL. O upload já mostrou sucesso aparente com arquivos ausentes. Salve e reabra cada arquivo, valide o hash se possível. O último estado registrado indicava limites de síntese/armazenamento; confirmar se o acesso foi restaurado. Preservar o build e tratar a renovação com a organização.

## Evidências da integração (ver [ROADMAP](../ROADMAP.md))
- GDSII e gate-level netlist da mesma run, configuração real e imagem do layout.
- Diagrama nativo de módulos, testbenches individuais e waveforms.
- Evidência de firmware oficial, inclusive PC e valor de x4 no ponto de sucesso.
- Fechamento multicorner/elétrico e de antena; ou declaração exata das limitações.

## Pacote de blocos nativos incorporado em 18/12

Use o [manual detalhado](migracao_blocos_nativos.md) e a pasta [migracao_blocos](../chipinventor/migracao_blocos/). Há duas opções de montagem (hierárquica e visual), 29 definições de módulos, 15 instâncias diretas e 92 conexões mapeadas. As alterações de defaults estão registradas em JSON. São candidatas derivadas, não substitutos já certificados. O primeiro gate é o piloto de mux e a comparação de smoke entre as três versões; o segundo é equivalência e firmware. A montagem visual não foi executada no ChipInventor nesta consolidação. Evite regenerar o top no projeto físico concluído.
