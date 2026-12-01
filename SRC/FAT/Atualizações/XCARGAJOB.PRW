#Include 'Protheus.ch'
#Include 'Parmtype.ch'

/***********************************************************************
Autor: Vinicius N. de Oliveira
Data: 28/05/2026
Consultoria: TecSistem Soluções em Sistemas de Informação 
Tipo: Ponto de Entrada 
Rotina: Faturamento
Função: XCARGAJOB
Info: Validação do cadastro de Tabelas e Preços
************************************************************************/
User Function XCARGAJOB()

	Private aDadosTab := {}

	RpcSetEnv("01","01")

	xFilTabs() 

	RpcClearEnv()

Return

/*=================================================================
Autor: Vinicius N. de Oliveira
Data: 28/05/2026
Consultoria: TecSistem Soluções em Sistemas de Informação 
Info: Filtro as tabelas de preços para envio
*==================================================================*/
Static Function xFilTabs()

	Local cQuery   := ""
	Local cCodTab  := ""
	Local cNomeTab := ""
	Local cTemp    := ""
	Local aTabelas := {}
	Local nX       := 0
	
	DbSelectArea("DA0")
	DA0->(DbGoTop())
	
	While !DA0->(EOF())
	
		aAdd(aTabelas,DA0->DA0_CODTAB)
		
		DA0->(DbSkip())
	
	EndDo 
	
	For nX := 1 To Len(aTabelas)
	
		aDadosTab := {}	
		cCodTab   := ""
		cNomeTab  := ""
		cQuery    := ""
		cTemp     := GetNextAlias()

		cQuery += " SELECT DISTINCT"
		cQuery += " 	DA0_CODTAB,"
		cQuery += " 	DA0_DESCRI,"
		cQuery += " 	DA1_CODPRO,"
		cQuery += " 	DA1_PRCVEN,"
		cQuery += " 	DA1_VLRDES,"
		cQuery += " 	DA1_PERDES"
		cQuery += " FROM "+RetSQLName("DA0")+" DA0"
		cQuery += " INNER JOIN "+RetSQLName("DA1")+" DA1"
		cQuery += " ON DA1_FILIAL = DA0_FILIAL"
		cQuery += " AND DA1_CODTAB = DA0_CODTAB"
		cQuery += " AND DA1.D_E_L_E_T_ <> '*'"
		cQuery += " WHERE DA0_CODTAB = '"+aTabelas[nX]+"'"
		cQuery += " AND DA0.D_E_L_E_T_ <> '*'"
		cQuery += " AND DA1_DATVIG = ("
		cQuery += " 	SELECT MAX(DA1X.DA1_DATVIG)"
		cQuery += " 	FROM "+RetSQLName("DA1")+" DA1X"
		cQuery += " 	WHERE DA1X.DA1_FILIAL = DA1.DA1_FILIAL"
		cQuery += " 	AND DA1X.DA1_CODTAB  = DA1.DA1_CODTAB"
		cQuery += " 	AND DA1X.DA1_CODPRO  = DA1.DA1_CODPRO"
		cQuery += " 	AND DA1X.DA1_DATVIG  <= '"+DTOS(Date())+"'"
		cQuery += " 	AND DA1X.D_E_L_E_T_  <> '*'"
		cQuery += " )"
		cQuery += " ORDER BY DA0_CODTAB,DA1_CODPRO"

		If Select(cTemp) > 0
			(cTemp)->(DbCloseArea())
			cTemp := GetNextAlias()
		Endif
		
		DbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cTemp,.T.,.T.)
		
		DbSelectArea(cTemp)
		
		(cTemp)->(DbGoTop())
		
		While !(cTemp)->(EOF())
		
			cCodTab  := AllTrim((cTemp)->DA0_CODTAB)
			cNomeTab := AllTrim((cTemp)->DA0_DESCRI)

			aAdd(aDadosTab,{(cTemp)->DA0_CODTAB,AllTrim((cTemp)->DA0_DESCRI),AllTrim((cTemp)->DA1_CODPRO),(cTemp)->DA1_PRCVEN,(cTemp)->DA1_VLRDES,(cTemp)->DA1_PERDES})

			(cTemp)->(DbSkip())

		EndDo	
		
		(cTemp)->(DbCloseArea())

		If Len(aDadosTab) > 0

			xProcessa(cCodTab,cNomeTab)

		Endif 
	
	Next nX 

Return 

/*=================================================================
Autor: Vinicius N. de Oliveira
Data: 28/05/2026
Consultoria: TecSistem Soluções em Sistemas de Informação 
Info: Processamento das tabelas de preços
*==================================================================*/
Static Function xProcessa(cCodTab,cNomeTab)

	Local cJson    := ""
	Local cURL     := ""
	Local oGetCons := Nil
	Local nX       := 0
	Local nY       := Len(aDadosTab)
	
	cJson += ' {'
	cJson += ' "items": ['

	For nX := 1 To Len(aDadosTab)

		cJson += ' 	{'
		cJson += '  "item_type": "product",'
		cJson += ' 	"item_identifier": "'+xJsonStr(aDadosTab[nX,3])+'",'
		cJson += ' 	"base_unit_price": '+xJsonNum(aDadosTab[nX,4])+','
		cJson += ' 	"discount_type": null,'
		cJson += ' 	"discount_value": 0'
		cJson += ' 	}'

		If nX < nY
			cJson += ','
		Endif

	Next nX

	cJson += ' ],'
	cJson += ' "code": "'+xJsonStr(cCodTab)+'",'
	cJson += ' "name": "'+xJsonStr(cNomeTab)+'",'
	cJson += ' "discount_type": null,'
	cJson += ' "discount_value": 0'
	cJson += ' }'
	
	cURL := "/v1/price-lists/"+cCodTab

	ConOut("XCARGAJOB - TABELA DE PRECO: "+cCodTab)
	ConOut(cJson)
	ConOut("XCARGAJOB - TABELA DE PRECO: "+cCodTab)

	oGetCons := U_XCONTCLYNK(cURL)

	If ValType(oGetCons) == "O" .And. AttIsMemberOf(oGetCons,"data")

		cURL := "/v1/price-lists/"+cCodTab

		U_XUPDTCLYNK(cURL,cJson)

	Elseif ValType(oGetCons) == "O" .And. AttIsMemberOf(oGetCons,"message")

		cURL := "/v1/price-lists"

		U_XINCTCLYNK(cURL,cJson)

	Else

		ConOut("XCARGAJOB - SEM RETORNO DA API PARA A TABELA: "+cCodTab)

	Endif

Return

/*=================================================================
Autor: Vinicius N. de Oliveira
Data: 06/08/2026
Consultoria: TecSistem Soluções em Sistemas de Informação
Info: Escapa caracteres especiais para uso seguro em string JSON
*==================================================================*/
Static Function xJsonStr(cTexto)

	Local cRet := cTexto

	cRet := StrTran(cRet,'\','\\')
	cRet := StrTran(cRet,'"','\"')
	cRet := StrTran(cRet,Chr(13),'\r')
	cRet := StrTran(cRet,Chr(10),'\n')
	cRet := StrTran(cRet,Chr(9),'\t')

Return cRet

/*=================================================================
Autor: Vinicius N. de Oliveira
Data: 06/08/2026
Consultoria: TecSistem Soluções em Sistemas de Informação
Info: Converte valor numérico para JSON usando ponto como separador
      decimal, independente da configuração regional do Protheus
*==================================================================*/
Static Function xJsonNum(nValor)

Return StrTran(cValToChar(nValor),",",".")
