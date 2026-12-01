#Include 'Protheus.ch'
#Include 'Parmtype.ch'
#Include 'FWPrintSetup.ch'
#Include 'RPTDef.ch'
#Include 'TBIConn.ch'
#Include 'FwMBrowse.ch'
#Include 'FwMVCDef.ch'

/***********************************************************************
Autor: Vinicius N. de Oliveira
Data: 15/11/2024
Consultoria: Anikel
Uso: FigoPlus
Tipo: Atualizações
Rotina: Faturamento
Função: ROM005
Info: Romaneio
************************************************************************/
User Function ROM005()

	Local aArea := GetArea()
	Local cPerg := Padr("ROM005",10)
	
	Private cLocal    := "\TEMP" // diretorio no servidor onde sera gerado o arquivo.rel
	Private cNameArq  := "Rom_005_"+AllTrim(StrTran(AllToChar(Date()),"/",""))+"_"+AllTrim(StrTran(Time(),":",""))
	Private cUsu      := ''
	Private cDtini    := ''
	Private cDtfim    := ''
	Private cPlaca    := ''
	Private cMotoris  := ''
	Private cRota     := ''
	Private cArmazDe  := ''
	Private cArmazAte := ''
	Private nOrdem    := ''
	Private cPedido   := ''
	Private lAdjust   := .F.
	Private lRetPerg  := .F.
	Private nTotal1   := 0
	Private nTotal2   := 0
	Private nTotal3   := 0
	Private nCx       := 0
	Private nQry      := 0
	Private nLin      := 100
	Private nFol      := 1
	Private nTpRel    := 0
	Private oPrint 	  := Nil
	Private oFont1    := TFont():New('Courier New',,-18,.T.)
	Private oFont11   := TFont():New('Tahoma',11,11,,.F.,,,,.T.,.F.)
	Private oFont10	  := TFont():New('Courier New',,-10,,.F.,,,,.T.,.F.)
	Private oFont10n  := TFont():New('Courier New',10,10,,.T.,,,,.T.,.F.)
	Private oFont11n  := TFont():New('Tahoma',11,11,,.T.,,,,.T.,.F.)
	Private oFont15	  := TFont():New('Courier New',15,15,,.T.,,,,.T.,.F.)
	
	Private aPedidos  := {}

	//Gero a pergunta de modo oculto, ficando disponível no botão ações relacionadas
	If Pergunte(cPerg,.T.)
		
		//Definição dos valores das variáveis 		
		cDtini    := AllToChar(mv_par01)
		cDtfim    := AllToChar(mv_par02)
		cPlaca    := Upper(mv_par03)
		cMotoris  := Upper(mv_par04)
		cRota     := 'RelatorioResumoVenda'
		nOrdem    := mv_par07
		cUsu  	  := mv_par09
		nTpRel    := mv_par10
		// ---
	
		FWMsgRun(, {|| xFilPedidos() }, "Aguarde", "Filtrando os registros conforme os dados informados nos parâmetros...")		
		
	Endif 	
	
	RestArea(aArea)
	
Return

/*=================================================================
Autor: Vinicius N. de Oliveira
Data: 15/11/2024
Consultoria: Anikel
Uso: FrigoPlus
Info: Filtro de pedidos conforme os dados dos parâmetros
*==================================================================*/	
Static Function xFilPedidos()

	Local cQuery := ""
	Local cTemp  := GetNextAlias()

	cQuery := "SELECT DISTINCT D2_PEDIDO, D2_DOC, D2_SERIE,C5_CLIENTE,C5_LOJACLI,C5_XNOME, C5_USUARIO"
	cQuery += "	FROM "+RetSQLName("SD2")+" SD2" 
	cQuery += "	INNER JOIN "+RetSQLName("SC5")+" SC5"
	cQuery += "		ON C5_FILIAL = D2_FILIAL"
	cQuery += "		AND C5_NUM = D2_PEDIDO"
	cQuery += "		AND SC5.D_E_L_E_T_ <> '*'"
	cQuery += "	INNER JOIN "+RetSQLName("SC6")+" SC6"
	cQuery += "		ON C5_FILIAL = C6_FILIAL"
	cQuery += "		AND C5_NUM = C6_NUM"
	cQuery += "		AND SC6.D_E_L_E_T_ <> '*'"
	cQuery += "	WHERE D2_FILIAL = '"+xFilial("SD2")+"'"
	cQuery += "		AND D2_EMISSAO BETWEEN '"+DToS(mv_par01)+"'"+" AND '"+DToS(mv_par02)+"'"
	//cQuery += "	AND C5_EMISSAO BETWEEN '"+DToS(mv_par01)+"'"+" AND '"+DToS(mv_par02)+"'"
	//cQuery += "   AND C6_ENTREG BETWEEN '"+DToS(mv_par01)+"'"+" AND '"+DToS(mv_par02)+"'"
	cQuery += "		AND D2_LOCAL BETWEEN '"+mv_par11+"'"+" AND '"+mv_par12+"'"
	cQuery += "		AND D2_TES BETWEEN '"+mv_par13+"'"+" AND '"+mv_par14+"'"
	cQuery += "		AND C5_TIPO <> 'D'"

	If !Empty(cUsu)

		cQuery += " AND C5_USUARIO LIKE '%"+Upper(AllTrim(cUsu))+"%' "

	Endif 

	cQuery += "		AND SD2.D_E_L_E_T_ <> '*'"
	cQuery += "	ORDER BY D2_DOC, D2_SERIE" 

	cQuery	:= ChangeQuery(cQuery)

	// Busca um novo alias
	While Select(cTemp) > 0
		(cTemp)->(DbCloseArea())
		cTemp := GetNextAlias()
	EndDo
	// ---

	//-- Executa query
	DbUseArea(.T.,"TOPCONN",TCGenQry(,,cQuery),cTemp,.F.,.T.)

	DbSelectArea(cTemp)
	(cTemp)->(DbGoTop())

	While !(cTemp)->(EOF())		
		aAdd(aPedidos,{.F.,(cTemp)->D2_PEDIDO,(cTemp)->D2_DOC,(cTemp)->D2_SERIE,(cTemp)->C5_CLIENTE,(cTemp)->C5_LOJACLI,(cTemp)->C5_XNOME,(cTemp)->C5_USUARIO})
		(cTemp)->(DbSkip())
	EndDo	

	(cTemp)->(DbCloseArea())
	
	If Len(aPedidos) > 0
		xCriaTela()
	Else
		MsgAlert("Não foram encontrados dados para processamento com os parâmetros informados!","Atenção")
	Endif

Return

/*=================================================================
Autor: Vinicius N. de Oliveira
Data: 15/11/2024
Consultoria: Anikel
Uso: FrigoPlus
Info: Interface de escolha dos pedidos para o romaneio
*==================================================================*/	
Static Function xCriaTela()

	Local cTitulo := "Seleção de Faturamento"
	Local aSize2  := MsAdvSize(.F.)
	Local oTela   := Nil
	Local oDlg    := Nil
	Local oButton := Nil
	Local oPanel  := Nil

	DEFINE DIALOG oDlg TITLE cTitulo FROM aSize2[7],000 TO aSize2[6],aSize2[5] PIXEL
	
	oPanel := TPanel():New(00,00,,oDlg,,,,,,60,45)
	
	oPanel:Align := CONTROL_ALIGN_BOTTOM
	
	oButton := TButton():New(010,400,"Confirmar",oPanel,{|| xSetupPrint(oDlg) },045,018,,,.F.,.T.,.F.,,.F.,,,.F.)

	oButton:SetCss("QPushButton{" + ;
	"background-color: white;" + ;
	"border-style: solid;" + ;
	"border-width: 2px;" + ;
	"border-radius: 12px;" + ;
	"border-color: white;" + ;
	"padding: 6px;" + ;
	"text-align: left;" + ;
	"font: 16px arial, sans-serif;" + ;
	"color: rgb(10, 80, 201);" + ;
	"background-position: center right;" + ;
	"background-repeat: none}" + ;
	"QPushButton:hover {background-color: rgb(10, 201, 45); color: white}")
	
	oButton := TButton():New(010,280,"Cancelar",oPanel,{|| oDlg:End() },040,018,,,.F.,.T.,.F.,,.F.,,,.F.)
	
	oButton:SetCss("QPushButton{" + ;
	"background-color: white;" + ;
	"border-style: solid;" + ;
	"border-width: 2px;" + ;
	"border-radius: 12px;" + ;
	"border-color: white;" + ;
	"padding: 6px;" + ;
	"text-align: left;" + ;
	"font: 16px arial, sans-serif;" + ;
	"color: rgb(10, 80, 201);" + ;
	"background-position: center right;" + ;
	"background-repeat: none}" + ;
	"QPushButton:hover {background-color: rgb(173, 0, 0); color: white}")

	DEFINE FWBROWSE oTela DATA ARRAY ARRAY aPedidos NO CONFIG NO REPORT NO LOCATE OF oDlg

	Add MarkColumn oColumn DATA {|| IIf(aPedidos[oTela:At(),1],'LBOK','LBNO')} HEADERCLICK {|| xMarca(oTela)} OF oTela
	Add Column oColumn DATA { || aPedidos[oTela:At(),2] } TITLE "Pedido"         SIZE 010 HEADERCLICK { || .T. } OF oTela
	Add Column oColumn DATA { || aPedidos[oTela:At(),3] } TITLE "Nota"           SIZE 010 HEADERCLICK { || .T. } OF oTela
	Add Column oColumn DATA { || aPedidos[oTela:At(),4] } TITLE "Serie"          SIZE 010 HEADERCLICK { || .T. } OF oTela
	Add Column oColumn DATA { || aPedidos[oTela:At(),5] } TITLE "Cliente"        SIZE 010 HEADERCLICK { || .T. } OF oTela
	Add Column oColumn DATA { || aPedidos[oTela:At(),6] } TITLE "Loja"           SIZE 010 HEADERCLICK { || .T. } OF oTela
	Add Column oColumn DATA { || aPedidos[oTela:At(),7] } TITLE "N. Fantasia"    SIZE 250 HEADERCLICK { || .T. } OF oTela
	Add Column oColumn DATA { || aPedidos[oTela:At(),8] } TITLE "Usuário"        SIZE 250 HEADERCLICK { || .T. } OF oTela

	oTela:GetBackColor(16777215)
	oTela:GetClrAlterRow(16770250)
	oTela:bLDblClick := {|| IIf( Len(aPedidos) > 0,aPedidos[oTela:At(),01] := !aPedidos[oTela:At(),01],oTela:Refresh())}

	ACTIVATE FWBROWSE oTela

	ACTIVATE DIALOG oDlg CENTERED
	
Return

/*=================================================================
Autor: Vinicius N. de Oliveira
Data: 15/11/2024
Consultoria: Anikel
Uso: FrigoPlus
Info: Interface de escolha da opção de impressão do relatório
*==================================================================*/
Static Function xSetupPrint(oDlg)

	Local aMarcados := {}
	Local nX        := 0
	
	aEval(aPedidos,{|x,y| IIf(x[1],aAdd(aMarcados,x[2]),)})

	nX := Len(aMarcados)

	If nX > 0

		//Fecho a janela de escolha de pedidos 
		oDlg:End()

		oPrint := FWMSPrinter():New(cNameArq,IMP_SPOOL,lAdjust,cLocal,.F.,.F.,,,.F.,,,.T.)
			
		If oPrint:nModalResult <> 2
			FWMsgRun(, {|| xFiltRom() }, "Aguarde", "Filtrando dados marcados para o romaneio...")
		Endif
		
	Else 
		
		MsgAlert("Favor selecionar ao menos um registro para processamento na rotina!","Atenção")
	
	Endif 

Return 

/*=================================================================
Autor: Vinicius N. de Oliveira
Data: 15/11/2024
Consultoria: Anikel
Uso: FrigoPlus
Info: Impressão do relatório de romaneio
*==================================================================*/
Static Function xFiltRom()

	Local nX        := 0
	Local nY        := 0
	Local cPedidos  := ""
	Local cQuery    := ""
	Local cTemp     := GetNextAlias()
	Local cTemp2    := ""
	Local aMarcados := {}

	aEval(aPedidos,{|x,y| IIf(x[1],aAdd(aMarcados,x[2]),)})

	nY := Len(aMarcados)
	
	//Incluo os pedidos marcados no filtro
	For nX := 1 To Len(aMarcados)
	
		cPedidos += "'"+aMarcados[nX]+"'"
	
		If nX < nY
			cPedidos += ","
		Endif 	
	
	Next nX 
	// ---
	
	cQuery := "SELECT D2_DOC, D2_SERIE, D2_EMISSAO, A1_NREDUZ, A1_END, SUM(D2_QUANT) QUANT, SUM(D2_QTSEGUM) QTSEGUM"
	cQuery += " FROM "+RetSQLName("SD2")+" SD2"
	cQuery += " INNER JOIN "+RetSQLName("SF2")+" SF2"
	cQuery += " 	ON F2_FILIAL = D2_FILIAL"
	cQuery += "		AND F2_DOC = D2_DOC"
	cQuery += "		AND F2_SERIE = D2_SERIE"
	cQuery += "		AND SF2.D_E_L_E_T_ <> '*'"
	cQuery += " INNER JOIN "+RetSQLName("SA1")+" SA1"
	cQuery += " 	ON A1_FILIAL = '"+xFilial("SA1")+"'"
	cQuery += "		AND A1_COD = F2_CLIENTE"
	cQuery += "		AND A1_LOJA = F2_LOJA"
	cQuery += "		AND SA1.D_E_L_E_T_ <> '*'"
	cQuery += " WHERE D2_FILIAL = '"+xFilial("SD2")+"'"
	cQuery += " 	AND D2_PEDIDO IN (" + cPedidos + ")"
	cQuery += " 	AND SD2.D_E_L_E_T_ <> '*'"
	cQuery += " GROUP BY D2_DOC, D2_SERIE, D2_EMISSAO, A1_NREDUZ, A1_END"
	cQuery += " ORDER BY D2_DOC"
	
	cQuery	:= ChangeQuery(cQuery)

	//Busca um novo alias
	While Select(cTemp) > 0
		(cTemp)->(DbCloseArea())
		cTemp := GetNextAlias()
	EndDo
	// ---

	//Executa query
	DbUseArea(.T.,"TOPCONN",TCGenQry(,,cQuery),cTemp,.F.,.T.)
	
	If nTpRel == 1 //Relatório Padrao será exibido tudo
	
		If Select(cTemp) > 0
		
			oPrint:StartPage()
		
			nLin := xCabec1(cPlaca,cMotoris,AllTrim(cRota),@nLin)
			
			DbSelectArea(cTemp)
			(cTemp)->(DbGoTop())
			
			nLin := xCabec4(@nLin)
			
			While !(cTemp)->(EOF())	
			
				oPrint:Box(nLin -10,10,nLin + 5,570)
				
				oPrint:Line(nLin -10,120,nLin + 5,120)
				oPrint:Line(nLin -10,175,nLin + 5,175)
				oPrint:Line(nLin -10,415,nLin + 5,415)
				oPrint:Line(nLin -10,475,nLin + 5,475)
				
				oPrint:Say(nLin,0020,AllTrim(SubStr((cTemp)->A1_NREDUZ,1,15)),oFont10)							
				oPrint:Say(nLin,0125,allTrim((cTemp)->D2_DOC) + '-' + allTrim((cTemp)->D2_SERIE),oFont10)							
				oPrint:Say(nLin,0180,(cTemp)->A1_END,oFont10)							
				oPrint:Say(nLin,0415,Transform((cTemp)->QTSEGUM,"@E 99,999,999"),oFont10)	
				
				ntotal1 := nTotal1 + (cTemp)->QTSEGUM			
				
				oPrint:Say(nLin,470,Transform((cTemp)->QUANT,"@E 99,999,999.99"),oFont10)
				
				ntotal2 := nTotal2 + (cTemp)->QUANT
				
				nLin += 15
				
				If nLin >= 650
					
					oPrint:EndPage()
					oPrint:StartPage()
					
					nLin := 10
					
					nFol++
					
					nLin += 10
					
				Endif			
			
				(cTemp)->(DbSkip())
			
			EndDo		
		
		Endif 	
		
		oPrint:Box(nLin -10,10,nLin + 5,570)
		
		oPrint:Line(nLin -10,415,nLin + 5,415)
		oPrint:Line(nLin -10,475,nLin + 5,475)
		
		oPrint:Say(nLin,0360,"TOTAL ",oFont10n)
		oPrint:Say(nLin,0415,Transform(nTotal1,"@E 99,999,999"),oFont10)
		oPrint:Say(nLin,0470,Transform(nTotal2,"@E 99,999,999.99"),oFont10)
		
		oPrint:EndPage()
		oPrint:StartPage()
		
		nlin := 001
	
	Endif 
	
	If nTpRel == 2 .Or. nTpRel == 3 
		nlin := 001
	Endif
	
	nLin += 10
	
	cTemp2 := GetNextAlias()
	
	cQuery := "SELECT TM01.PRODUTO, TM01.DESCR, TM01.SEGUM, TM01.UM,"
	cQuery += "	SUM(UNSVEN) AS UNSVEN, SUM(QTDEVEN) QTDEVEN,"
	cQuery += " 	SUM(D2_VALBRUT) AS D2_VALBRUT"
	cQuery += " FROM"
	cQuery += " 	(SELECT DISTINCT SC6.C6_NUM PEDIDO,SC5.C5_CLIENTE CLIENTE,"
	cQuery += "  		  SC6.C6_PRODUTO PRODUTO,SC6.C6_DESCRI DESCR,SC6.C6_SEGUM SEGUM ,SC6.C6_UM UM,"
	cQuery += "  		  SC6.C6_UNSVEN UNSVEN,SC6.C6_QTDVEN QTDEVEN,SD2.D2_VALBRUT"
	cQuery += "  	FROM "+RetSQLName("SC6")+" SC6"
	cQuery += "  	INNER JOIN "+RetSQLName("SC5")+" SC5"
	cQuery += "  		ON SC5.C5_FILIAL = SC6.C6_FILIAL"
	cQuery += "			AND SC5.C5_NUM = SC6.C6_NUM"
	cQuery += "			AND SC5.D_E_L_E_T_ <> '*'"
	cQuery += "   INNER JOIN "+RetSQLName("SD2")+" SD2"
	cQuery += "   		ON SD2.D2_FILIAL = SC6.C6_FILIAL"
	cQuery += "			AND SD2.D2_PEDIDO = SC6.C6_NUM"
	cQuery += "			AND SD2.D2_COD = SC6.C6_PRODUTO"
	cQuery += "			AND SD2.D_E_L_E_T_ <> '*'"
	cQuery += "   WHERE SC6.C6_FILIAL = '"+xFilial("SC6")+"'"
	cQuery += "		AND SC6.C6_NUM IN (" + cPedidos + ")"
	cQuery += "		AND SC6.D_E_L_E_T_ <> '*'"
	cQuery += ") TM01"
	cQuery += " GROUP BY TM01.PRODUTO, TM01.DESCR, TM01.SEGUM, TM01.UM"
		
	If nOrdem == 1
		cQuery += " ORDER BY TM01.PRODUTO"
	Else
		cQuery += " ORDER BY TM01.UNSVEN DESC, TM01.PRODUTO"
	Endif
		
	cQuery	:= ChangeQuery(cQuery)

	//Busca um novo alias
	While Select(cTemp2) > 0
		(cTemp2)->(DbCloseArea())
		cTemp2 := GetNextAlias()
	EndDo
	// ---

	//Executa query
	DbUseArea(.T.,"TOPCONN",TCGenQry(,,cQuery),cTemp2,.F.,.T.)
		
	If Select(cTemp2) > 0
		
		If nTpRel == 2
			oPrint:StartPage()
		Endif  
		
		//Relatório Padrão e Resumido       
		If nTpRel == 1 .Or. nTpRel == 2 
		
			If nLin >= 650
		
				oPrint:EndPage()
				oPrint:StartPage()
				
				nLin := 10
				nLin := nLin+10
		
				nFol++
		
				nLin := nLin+10
		
			Endif
		
			nLin    += 15
			nTotal1 := 0
			nTotal2 := 0
			nLin    := xCabec2(@nLin)
			
			DbSelectArea(cTemp2)
			(cTemp2)->(DbGoTop())
		
			While !(cTemp2)->(EOF())
			
				If nLin >= 650
			
					oPrint:EndPage()
					oPrint:StartPage()
			
					nLin := 10                 
					nLin := nLin+10
			
					nFol++
			
					nLin := nLin+10
			
				Endif
			
				nCx := 0
				
				oPrint:Box(nLin - 5,010,nLin + 15,590)
				oPrint:Line(nLin -05,060,nLin + 15,060) // Linha vertical do produto
				oPrint:Line(nLin -05,400,nLin + 15,400) // Linha vertical da descrição
				oPrint:Line(nLin -05,455,nLin + 15,455) // Linha vertical do pacote
				oPrint:Line(nLin -05,490,nLin + 15,490) // Linha vertical caixa
				oPrint:Line(nLin -05,560,nLin + 15,560) // Linha vertical kg
					
				oPrint:Say(nLin+10,0020,(cTemp2)->PRODUTO,oFont10)
				oPrint:Say(nLin+10,0070,SubStr((cTemp2)->DESCR,1,38) ,oFont10)
				oPrint:Say(nLin+10,0390,Transform((cTemp2)->UNSVEN,"@E 99,999,999"),oFont10)
			
				ntotal1 := nTotal1 + (cTemp2)->UNSVEN
			
				oPrint:Say(nLin+10,0450,Transform(nCx,"@E 9999.9"),oFont10)
				oPrint:Say(nLin+10,0480,Transform((cTemp2)->QTDEVEN,"@E 99,999,999.99"),oFont10)
			
				ntotal2 := nTotal2 + (cTemp2)->QTDEVEN
			
				oPrint:Say(nLin+10,0570,(cTemp2)->UM,oFont10)
			
				nLin += 10
				nLin += 8
			
				(cTemp2)->(DbSkip())
		
			EndDo
		
		Endif
		
		//Relatório Exclusivo para um só Usuário
		If nTpRel == 3 .And. __cUserId $ GetMV("FP_USUARIO")
			
			oPrint:StartPage()   
		
			If	nLin >= 650
		
				oPrint:EndPage()
				oPrint:StartPage()
		
				nLin := 10
				nLin := nLin+10
		
				nFol++
		
				nLin := nLin+10
		
			Endif
		
			nLin    += 15
			nTotal1 := 0
			nTotal2 := 0
			nTotal3 := 0
			nLin    := xCabec2(@nLin)
			
			DbSelectArea(cTemp2)
			(cTemp2)->(DbGoTop())
		
			While !(cTemp2)->(EOF())
					
				If nLin >= 650
				
					oPrint:EndPage()
					oPrint:StartPage()
					
					nLin := 10                 
					nLin := nLin+10
					
					nFol++
					
					nLin := nLin+10
					
				Endif
				
				nCx := 0
				
				//Box para o segundo relatório
				oPrint:Box(nLin - 05,010,nLin + 15,590)
				oPrint:Line(nLin -05,060,nLin + 15,060) // Linha vertical do produto
				oPrint:Line(nLin -05,310,nLin + 15,310) // Linha vertical da descrição
				oPrint:Line(nLin -05,365,nLin + 15,365) // Linha vertical do pacote
				oPrint:Line(nLin -05,400,nLin + 15,400) // Linha vertical caixa
				oPrint:Line(nLin -05,470,nLin + 15,470) // Linha vertical kg
				oPrint:Line(nLin -05,520,nLin + 15,520) // Linha vertical Unidade
				//Fim Box
				
				oPrint:Say(nLin+10,0020,(cTemp2)->PRODUTO,oFont10) //Produto
				oPrint:Say(nLin+10,0070,SubsTr((cTemp2)->DESCR,1,38) ,oFont10) //Descricao
				oPrint:Say(nLin+10,0300,Transform((cTemp2)->UNSVEN,"@E 99,999,999"),oFont10)	//Pacote
				
				ntotal1 := nTotal1 + (cTemp2)->UNSVEN	
				
				oPrint:Say(nLin+10,0370,Transform(nCx,"@E 9999.9"),oFont10)//Caixa
				oPrint:Say(nLin+10,0390,Transform((cTemp2)->QTDEVEN,"@E 99,999,999.99"),oFont10) //Kg
				
				ntotal2 := nTotal2 + (cTemp2)->QTDEVEN
				
				oPrint:Say(nLin+10,0480,(cTemp2)->UM,oFont10) //Unidade	
				oPrint:Say(nLin+10,0520,Transform((cTemp2)->D2_VALBRUT,"@E 99,999,999.99"),oFont10) //Valor
			
				ntotal3 := nTotal3 + (cTemp2)->D2_VALBRUT		
				nLin    += 10
				nLin    += 8
					
				(cTemp2)->(DbSkip())
		
			EndDo
			
		Elseif nTpRel == 3 .And. (!(__cUserId) $ GetMV("FP_USUARIO"))
		
			MsgAlert("Você não possui permissão para gerar esse relatório!", ":: ATENÇÃO ::" )
			
		Endif
		
	Endif

	nLin += 15

	//Totalizador do Relatório Padrão e Resumido
	If nTpRel == 1 .Or. nTpRel == 2  
	
		oPrint:Box(nLin -15,10,nLin + 7,590)
		oPrint:Say(nLin,0350,"TOTAL ",oFont10n)	
		oPrint:Say(nLin,0390,Transform(nTotal1,"@E 99,999,999"),oFont10)
		oPrint:Say(nLin,0480,Transform(nTotal2,"@E 99,999,999.99"),oFont10)
		
	Endif
		
	//Totalizador do Relatório Exclusivo
	If nTpRel == 3 .And. __cUserId $  GetMV("FP_USUARIO") 
	
		oPrint:Box(nLin -15,10,nLin + 7,590)
		oPrint:Say(nLin,210,"TOTAL ",oFont10n)	
		oPrint:Say(nLin,0300,Transform(nTotal1,"@E 99,999,999"),oFont10)	//Pacote
		oPrint:Say(nLin,0390,Transform(nTotal2,"@E 99,999,999.99"),oFont10)	//Kg
		oPrint:Say(nLin,0520,Transform(nTotal3,"@E 99,999,999.99"),oFont10)	//Valor
		
	Endif
		
	oPrint:EndPage()
	oPrint:Preview()

	(cTemp)->(DbCloseArea())	
	(cTemp2)->(DbCloseArea())

Return

/*=================================================================
Autor: Desconhecido
Data: 15/11/2024
Consultoria: Anikel
Uso: FrigoPlus
Info: Exibe o primeiro cabeçalho do relatório
*==================================================================*/
Static Function xCabec1(cPlaca,cMotoris,cRota,nLin)

	Local cDtdia := Date()

	nlin   := 001

	oPrint:SayBitmap(nLin,005,'\Logo\LogoFrigoplus.bmp',125,045 )

	nlin := 40

	oPrint:Say(nLin,200,OemToAnsi(AllTrim(Upper(FWFilialName()))),oFont11n) 
	oPrint:Say(nLin,500,OemToAnsi(DToC(cDtdia)),oFont10)

	nLin+=10

	oPrint:Say(nLin,229,OemToAnsi('Total por Produto '),oFont11n)

	nLin+=30

Return(nLin)

/*=================================================================
Autor: Desconhecido
Data: 15/11/2024
Consultoria: Anikel
Uso: FrigoPlus
Info: Exibe o segundo cabeçalho do relatório
*==================================================================*/
Static Function xCabec2(nLin)

	nlin := 30

	oPrint:SayBitmap(nLin,005,'\Logo\LogoFrigoplus.bmp',115,045 )
	oPrint:Say(nLin,225,OemToAnsi(AllTrim(Upper(FWFilialName()))),oFont11n)
	oPrint:Say(nLin,500,OemToAnsi(DToC(Date())),oFont10)

	nLin += 15

	oPrint:Say(nLin,235,OemToAnsi('Periodo: '),oFont11n)
	oPrint:Say(nLin,280,OemToAnsi(cDtini),oFont10)
	oPrint:Say(nLin,335,OemToAnsi(' a '),oFont11n)
	oPrint:Say(nLin,385,OemToAnsi(cDtfim),oFont10)

	nLin += 50

	//Cabeçalho do Relatório Padrão e Resumido
	If nTpRel == 1 .Or. nTpRel == 2  

		oPrint:Box(nLin - 0015,010,nLin + 20,590)
		oPrint:Say(nLin,0020,OemToAnsi("PROD."),oFont10n)
		oPrint:Say(nLin,0070,OemToAnsi("DESCRICAO"),oFont10n)
		oPrint:Say(nLin,0410,OemToAnsi("PACOTE"),oFont10n)
		oPrint:Say(nLin,0465,OemToAnsi("Cx"),oFont10n)
		oPrint:Say(nLin,0520,OemToAnsi("KG"),oFont10n)
		oPrint:Say(nLin,0570,OemToAnsi("UM"),oFont10n)	
		
		oPrint:Line(nLin - 015,060,nLin + 15,060) // Linha vertical do produto
		oPrint:Line(nLin - 015,400,nLin + 15,400) // Linha vertical da descrição
		oPrint:Line(nLin - 015,455,nLin + 15,455) // Linha vertical do pacote
		oPrint:Line(nLin - 015,490,nLin + 15,490) // Linha vertical caixa
		oPrint:Line(nLin - 015,560,nLin + 15,560) // Linha vertical kg
	
	Endif
	// ---

	//Cabeçalho do Relatório Exclusivo        
	If nTpRel == 3 .And. __cUserId $ GetMV("FP_USUARIO")  

		oPrint:Box(nLin - 0015,010,nLin + 20,590)
		oPrint:Say(nLin,0020,OemToAnsi("PROD."),oFont10n)
		oPrint:Say(nLin,0070,OemToAnsi("DESCRICAO"),oFont10n)
		oPrint:Say(nLin,0315,OemToAnsi("PACOTE"),oFont10n)
		oPrint:Say(nLin,0380,OemToAnsi("Cx"),oFont10n)
		oPrint:Say(nLin,0420,OemToAnsi("KG"),oFont10n)
		oPrint:Say(nLin,0480,OemToAnsi("UM"),oFont10n)
		oPrint:Say(nLin,0540,OemToAnsi("VALOR"),oFont10n)
		
		oPrint:Line(nLin - 015,060,nLin + 015,060) // Linha vertical do produto
		oPrint:Line(nLin - 015,310,nLin + 015,310) // Linha vertical da descrição
		oPrint:Line(nLin - 015,365,nLin + 015,365) // Linha vertical do pacote
		oPrint:Line(nLin - 015,400,nLin + 015,400) // Linha vertical caixa
		oPrint:Line(nLin - 015,470,nLin + 015,470) // Linha vertical kg
		oPrint:Line(nLin - 015,520,nLin + 015,520) // Linha vertical Unidade

	Endif
	// ---

	nLin += 15

Return(nLin)

/*=================================================================
Autor: Desconhecido
Data: 15/11/2024
Consultoria: Anikel
Uso: FrigoPlus
Info: Exibe o quarto cabeçalho do relatório
*==================================================================*/
Static Function xCabec4(nLin)

	oPrint:Box(nLin -15,10,nLin + 5,570)
	oPrint:Line(nLin -15,120,nLin + 5,120)
	oPrint:Line(nLin -15,175,nLin + 5,175)
	oPrint:Line(nLin -15,415,nLin + 5,415)
	oPrint:Line(nLin -15,475,nLin + 5,475)

	oPrint:Say(nLin-5,0020,OemToAnsi("Cliente"),oFont10n)
	oPrint:Say(nLin-5,0125,OemToAnsi("NF/Serie"),oFont10n)
	oPrint:Say(nLin-5,0180,OemToAnsi("Endereco"),oFont10n)
	oPrint:Say(nLin-5,0425,OemToAnsi("Pacotes"),oFont10n)
	oPrint:Say(nLin-5,0530,OemToAnsi("KG"),oFont10n)

	nLin += 10

Return(nLin)

/*=================================================================
Autor: Vinicius N. de Oliveira
Data: 15/11/2024
Consultoria: Anikel
Uso: FrigoPlus
Info: Marca todos os registros na tela 
*==================================================================*/
Static Function xMarca(oTela)

	Local nX := 0

	If aPedidos[oTela:At(),1]
		For nX := 1 To Len(aPedidos)
			aPedidos[nX,1] := .F.
		Next nX
	Else
		For nX := 1 To Len(aPedidos)
			aPedidos[nX,1] := .T.
		Next nX
	Endif
	
	oTela:Refresh()

Return
