#Include 'Protheus.ch'
#Include 'Parmtype.ch'
#Include 'FWPrintSetup.ch'
#Include 'RPTDef.ch'
#Include 'TBIConn.ch'
#Include 'FwMBrowse.ch'
#Include 'FwMVCDef.ch'

/***********************************************************************
Autor: Vinicius N. de Oliveira
Data: 11/04/2023
Uso: Iannuzzi
Tipo: Atualizações
Rotina: Financeiro
Função: BLTSICOOB
Info: Impressão de boletos do banco Sicoob
************************************************************************/
User Function BLTSICOOB()

	Local cPerg  := Padr("BLTSICOOB",10)  

	Private aTitulos   := {}	
	Private cDiretorio := GetMv("XX_BOLDIR",.F.,"C:\temp\Sicoob\")

	//Verifico se há a pasta existe no computador do usuário, caso não exista eu crio a mesma
	If !ExistDir(cDiretorio)
		MakeDir(cDiretorio)
	Endif
	
	If ExistDir(cDiretorio)
	
		//Crio perguntas na SX1
		AjustaSX1(cPerg)
		
		If Pergunte(cPerg,.T.)
			FWMsgRun(,{||xFiltraBol()}, "Aguarde", "Filtrando os títulos conforme os dados informados nos parâmetros...")
		Endif
		
	Else 	
		MsgAlert("Erro ao criar pasta favor informar o administrador do sistema!","Atenção")
	Endif 	
		
Return 

/*=================================================================
Autor: Vinicius N. de Oliveira
Uso: Iannuzzi
Data: 11/04/2023
Info: Filtro os boletos conforme os dados informados nos parâmetros
*==================================================================*/
Static Function xFiltraBol()
	
	Local cQuery   := ""
	Local cTemp    := GetNextAlias()
	
	cQuery := "SELECT * FROM "+RetSQLName("SE1")
	cQuery += "	WHERE E1_FILIAL = '"+xFilial("SE1")+"'"
	cQuery += "		AND E1_PREFIXO BETWEEN '"+mv_par01+"' AND '"+mv_par02+"'"
	cQuery += "		AND E1_NUM BETWEEN '"+mv_par03+"' AND '"+mv_par04+"'"
	cQuery += "		AND E1_PARCELA BETWEEN '"+mv_par05+"' AND '"+mv_par06+"'"
	cQuery += "		AND E1_NUMBOR BETWEEN '"+ mv_par07+"' AND '"+ mv_par08+"'"
	cQuery += "		AND E1_SALDO > 0"
	cQuery += "		AND E1_NUMBOR <> ''"
	cQuery += "		AND E1_PORTADO = '756'"
	cQuery += "		AND D_E_L_E_T_ <> '*'"
	cQuery += " ORDER BY E1_FILIAL, E1_NUM"
	
	cQuery	:= ChangeQuery(cQuery)

	// Busca um novo alias
	While Select(cTemp) > 0
		(cTemp)->(DbCloseArea())
		cTemp := GetNextAlias()
	EndDo
	// ---

	//-- Executa query
	DbUseArea(.T., "TOPCONN", TCGenQry(,,cQuery),cTemp,.F., .T.)

	DbSelectArea(cTemp)
	(cTemp)->(DbGoTop())

	While !(cTemp)->(EOF())		
		aAdd(aTitulos,{.F.,(cTemp)->E1_PREFIXO,(cTemp)->E1_NUM,(cTemp)->E1_PARCELA,(cTemp)->E1_CLIENTE,(cTemp)->E1_LOJA,AllTrim((cTemp)->E1_NOMCLI),Transform((cTemp)->E1_VALOR, "@E 999,999,999.99"),AllToChar(SToD((cTemp)->E1_VENCREA)),(cTemp)->R_E_C_N_O_})
		(cTemp)->(DbSkip())
	EndDo	

	(cTemp)->(DbCloseArea())
	
	If Len(aTitulos) > 0
		xCriaTela()
	Else 
		MsgAlert("Não foram encontrados dados para processamento com os parâmetros informados!","Atenção")
	Endif 

Return

/*=================================================================
Autor: Vinicius N. de Oliveira
Uso: Iannuzzi
Data: 11/04/2023
Info: Interface de escolha de títulos
*==================================================================*/
Static Function xCriaTela()

	Local cTitulo := "BOLETO SICOOB"
	Local oTela   := Nil
	Local oDlg    := Nil
	Local oButton := Nil
	Local oPanel  := Nil

	DEFINE DIALOG oDlg TITLE cTitulo FROM 100,000 TO 600,1000 PIXEL
	
	oPanel := TPanel():New(00,00,,oDlg,,,,,,60,45)
	
	oPanel:Align := CONTROL_ALIGN_BOTTOM
	
	oButton := TButton():New(010,440,"Confirmar",oPanel,{|| FWMsgRun(,{||xMontaRel(oDlg)}, "Aguarde", "Gerando os boletos na pasta "+AllTrim(cDiretorio)+"...")},045,018,,,.F.,.T.,.F.,,.F.,,,.F.)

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
	
	oButton := TButton():New(010,020,"Cancelar",oPanel,{|| oDlg:End() },040,018,,,.F.,.T.,.F.,,.F.,,,.F.)
	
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

	DEFINE FWBROWSE oTela DATA ARRAY ARRAY aTitulos NO CONFIG NO REPORT NO LOCATE OF oDlg

	Add MarkColumn oColumn DATA {|| IIf(aTitulos[oTela:At(),1],'LBOK','LBNO')} HEADERCLICK {|| xMarca(oTela)} OF oTela
	Add Column oColumn DATA { || aTitulos[oTela:At(),2] } TITLE "Prefixo"     SIZE 004 HEADERCLICK { || .T. } OF oTela
	Add Column oColumn DATA { || aTitulos[oTela:At(),3] } TITLE "Numero"      SIZE 010 HEADERCLICK { || .T. } OF oTela
	Add Column oColumn DATA { || aTitulos[oTela:At(),4] } TITLE "Parcela"     SIZE 004 HEADERCLICK { || .T. } OF oTela
	Add Column oColumn DATA { || aTitulos[oTela:At(),5] } TITLE "Cliente"     SIZE 005 HEADERCLICK { || .T. } OF oTela
	Add Column oColumn DATA { || aTitulos[oTela:At(),6] } TITLE "Loja"        SIZE 003 HEADERCLICK { || .T. } OF oTela
	Add Column oColumn DATA { || aTitulos[oTela:At(),7] } TITLE "Nome"        SIZE 030 HEADERCLICK { || .T. } OF oTela
	Add Column oColumn DATA { || aTitulos[oTela:At(),8] } TITLE "Valor"       SIZE 010 HEADERCLICK { || .T. } OF oTela
	Add Column oColumn DATA { || aTitulos[oTela:At(),9] } TITLE "Vencimento"  SIZE 006 HEADERCLICK { || .T. } OF oTela

	oTela:GetBackColor(16777215)
	oTela:GetClrAlterRow(16770250)
	oTela:bLDblClick := {|| IIf( Len(aTitulos) > 0,aTitulos[oTela:At(),01] := !aTitulos[oTela:At(),01],oTela:Refresh())}

	ACTIVATE FWBROWSE oTela

	ACTIVATE DIALOG oDlg CENTERED
	
Return 

/*=================================================================
Autor: Vinicius N. de Oliveira
Uso: Iannuzzi
Data: 11/04/2023
Info: Marca e desmarca todos os títulos na interface
*==================================================================*/
Static Function xMarca(oTela)

	Local nX := 0

	If aTitulos[oTela:At(),1]
		For nX := 1 To Len(aTitulos)
			aTitulos[nX,1] := .F.
		Next nX
	Else
		For nX := 1 To Len(aTitulos)
			aTitulos[nX,1] := .T.
		Next nX
	Endif
	
	oTela:Refresh()

Return

/*=================================================================
Autor: Vinicius N. de Oliveira
Uso: Iannuzzi
Data: 11/04/2023
Info: Marca e desmarca todos os títulos na interface
*==================================================================*/
Static Function xMontaRel(oDlg)

	Local oPrint      := Nil
	Local cData       := StrTran(DToS(Date()),"/","")
	Local cHora       := StrTran(Time(),":","")
	Local cArquivo    := AllTrim("Sicoob_"+cData+"_"+cHora)
	Local cNroDoc 	  := ""
	Local cParcela    := ""
	Local cCodBanco   := "756"
	Local cAgencia    := "5004"
	Local cConta      := "1164436"
	Local cDigConta   := "2"
	Local cCarteira   := "1"
	Local cMoeda      := "9"
	Local nX		  := 0
	Local nY          := 0
	Local nVlrAbat	  := 0
	Local nVlrTitulo  := 0
	Local aBoletos    := {}
	Local aCB_RN_NN   := {}
	Local aDadosTit   := {}
	Local aDadosSac   := {}
	Local aDadosEmp   := {}
	
	aEval(aTitulos,{|x,y|IIf(x[1],aAdd(aBoletos,x[10]),)})

	oPrint := FWMSPrinter():New(cArquivo,IMP_PDF,.T.,cDiretorio,.T.,,,,,,.F.,)
	oPrint:SetPortrait()

	For nX := 1 To Len(aBoletos)	

		DbSelectArea("SE1")
		SE1->(DbGoTo(aBoletos[nX]))
		
		aDadosEmp := {;
						SM0->M0_NOMECOM                                                           ,; //[1]Nome da Empresa
						SM0->M0_ENDCOB                                                            ,; //[2]Endereço
						AllTrim(SM0->M0_BAIRCOB)+", "+AllTrim(SM0->M0_CIDCOB)+", "+SM0->M0_ESTCOB ,; //[3]Complemento
						"CEP: "+Subs(SM0->M0_CEPCOB,1,5)+"-"+Subs(SM0->M0_CEPCOB,6,3)             ,; //[4]CEP
						"TELEFONE: "+SM0->M0_TEL                                                  ,; //[5]Telefone
						"CNPJ: "+Transform(SM0->M0_CGC,"@R 99.999.999/9999-99")			          ,; //[6]CNPJ
						"I.E.: "+Subs(SM0->M0_INSC,1,3)+"."+Subs(SM0->M0_INSC,4,3)+"."+            ; //[7]
						Subs(SM0->M0_INSC,7,3)+"."+Subs(SM0->M0_INSC,10,3)                        }  //[7]I.E
						
		cNroDoc	:= StrZero(Val(AllTrim(SE1->E1_NUM)+cParcela),8)
		
		If Empty(SE1->E1_NUMBCO)
	
			//Posiciona na Arquivo de Parametros CNAB
			DbSelectArea("SEE")
			SEE->(DbSetOrder(1))

			If SEE->(DbSeek(xFilial("SEE")+AvKey("756","EE_CODIGO")+AvKey("5004","EE_AGENCIA")+Avkey("1164436","EE_CONTA")+AvKey("001","EE_SUBCTA")))	

				//Geração do nosso número - E1_NUMBCO
				NossoNum() 
				// ---
		 
				For nY := 1 To 20			
					
					If xValNumBCO(AllTrim(SEE->EE_FAXATU))
					
						RecLock('SE1',.F.)
						SE1->E1_NUMBCO := AllTrim(SEE->EE_FAXATU)
						SE1->(MsUnlock())
							
						RecLock("SEE",.F.)
						SEE->EE_FAXATU := StrZero((Val(AllTrim(SEE->EE_FAXATU))+1),8)
						SEE->(MsUnlock())

						Exit //Caso ele encontre um número na faixa atual da SEE que não tenha na SE1 então eu atualizo o campo E1_NUMBCO e saio forçado do looping	
							
					Endif 
						
				Next nY
					
			Endif 
		
		Endif 

		nVlrAbat   := SomaAbat(SE1->E1_PREFIXO,SE1->E1_NUM,SE1->E1_PARCELA,"R",1,,SE1->E1_CLIENTE,SE1->E1_LOJA)
		nVlrTitulo := (SE1->E1_SALDO + SE1->E1_SDACRES) - nVlrAbat
		
		If !Empty(SE1->E1_PARCELA)
			cParcela := '00'+AllTrim(SE1->E1_PARCELA)
		Else
			cParcela := '001'
		Endif
	
		//Monta codigo de barras
		aCB_RN_NN := xLinhaDig(cCodBanco,cMoeda,cCarteira,cAgencia,cConta,cDigConta,nVlrTitulo,SE1->E1_VENCREA,cNroDoc) // Numero do Documento no Contas a Receber
		
		//Array contendo os dados do título
		aDadosTit := {;
					AllTrim(SE1->E1_NUM)+AllTrim(SE1->E1_PARCELA) ,; //[1] Número do título
					SE1->E1_EMISSAO                          	  ,; //[2] Data da emissão do título
					dDataBase                    		          ,; //[3] Data da emissão do boleto
					SE1->E1_VENCREA                           	  ,; //[4] Data do vencimento
					nVlrTitulo		               	              ,; //[5] Valor do título
					aCB_RN_NN[3]                        	      ,; //[6] Nosso número (Ver fórmula para calculo)
					SE1->E1_PREFIXO                          	  ,; //[7] Prefixo da NF
					SE1->E1_TIPO	                           	   ; //[8] Tipo do Titulo
					}  
		// ----			

		//Posiciona no cadastro de clientes
		DbSelectArea("SA1")
		SA1->(DbSetOrder(1))

		If SA1->(DbSeek(xFilial("SA1")+SE1->E1_CLIENTE+SE1->E1_LOJA))	

			//Array contendo os dados do sacado
			aDadosSac := {;
						AllTrim(SA1->A1_NOME)           	    ,; //[1]Razão Social
						AllTrim(SA1->A1_COD)+"-"+SA1->A1_LOJA   ,; //[2]Código
						AllTrim(SA1->A1_END)				    ,; //[3]Endereço
						AllTrim(SA1->A1_MUN)                    ,; //[4]Cidade
						SA1->A1_EST                             ,; //[5]Estado
						SA1->A1_CEP                             ,; //[6]CEP
						SA1->A1_CGC								,; //[7]CGC
						SA1->A1_PESSOA							,; //[8]PESSOA
						AllTrim(SA1->A1_BAIRRO)                  ; //[9]Bairro
						}   
			// ----

		Endif 

		If Len(aDadosTit) > 0 .And. Len(aDadosSac) > 0				
		
			//Função de criação da interface gráfica do boleto
			xImprimir(oPrint,aDadosEmp,aDadosTit,aDadosSac,aCB_RN_NN)
			// ----

		Else 	
			MsgAlert("Não foi possível realizar a criação do boleto: "+AllTrim(SE1->E1_NUM)+" / Prefixo: "+AllTrim(SE1->E1_PREFIXO)+" / Parcela: "+AllTrim(SE1->E1_PARCELA)+"!","Atenção")
		Endif 
		
	Next nX 

	//Fecho a tela de marcação dos títulos
	oDlg:End()	

	//Visualiza o registro antes de imprimir
	oPrint:Preview() 

Return

/*=================================================================
Autor: Vinicius N. de Oliveira
Uso: Iannuzzi
Data: 11/04/2023
Info: Montagem do boleto Sicoob em PDF
*==================================================================*/
Static Function xImprimir(oPrint,aDadosEmp,aDadosTit,aDadosSac,aCB_RN_NN)

	Local cCgc   := ""
	Local cLogo  := "sicoob.png"
	Local oFont1 := Nil
	Local oFont2 := Nil
	Local oFont4 := Nil
	Local oFont5 := Nil
	Local oFont6 := Nil
	Local oFont7 := Nil
	Local oFont8 := Nil
	Local aBolText     := {"Após o vencimento cobrar multa de R$ "                ,;
								"Mora Diaria de R$ "                                   ,;
								"Sujeito a Protesto apos 05 (cinco) dias do vencimento"}
	Local cMsgDesc := "" 
						
	oFont1 := TFont():New("Arial",09,08,,.F.,,,,,.F.)
	oFont2 := TFont():New("Arial",09,09,,.T.,,,,,.F.)
	oFont4 := TFont():New("Arial",09,12,,.T.,,,,,.F.)
	oFont5 := TFont():New("Arial",09,18,,.T.,,,,,.F.)
	oFont6 := TFont():New("Arial",09,15,,.T.,,,,,.F.)
	oFont7 := TFont():New("Arial",09,10,,.T.,,,,,.F.)
	oFont8 := TFont():New("Arial",09,09,,.F.,,,,,.F.)
	
	oPrint:StartPage()  //Inicia uma nova página
	
	// --- Início da geração do layout do boleto em PDF
	oPrint:SayBitmap(000160,0100,cLogo,300,150)
	oPrint:Say(000280,0700," |  756  | ",oFont5)
	oPrint:Say(000250,1700,"RECIBO DO PAGADOR",oFont4)
	oPrint:Box(000290,0100,0370,1500) //Box Local de Pagamento
	oPrint:Say(000310,0120,"Local de Pagamento",oFont1)
	oPrint:Say(000342,0120,"ATÉ O VENCIMENTO PAGUE PREFERENCIALMENTE NO SICOOB",oFont2)
	oPrint:Say(000360,0120,"APÓS O VENCIMENTO PAGUE SOMENTE NO SICOOB",oFont2)
	oPrint:Box(000290,1500,0370,2200) //Box Vencimento
	oPrint:Say(000310,1520,"Vencimento",oFont1)
	oPrint:Say(000355,2000,StrZero(Day(aDadosTit[4]),2) +"/"+ StrZero(Month(aDadosTit[4]),2) +"/"+ Right(Str(Year(aDadosTit[4])),4),oFont7)
	oPrint:Box(000370,0100,0450,1500) //Box Beneficiário
	oPrint:Say(000390,0120,"Beneficiário",oFont1)
	oPrint:Say(000430,0120,AllTrim(aDadosEmp[1])+" ("+AllTrim(aDadosEmp[6])+")",oFont2)
	oPrint:Box(000370,1500,0450,2200) //Box Agencia/Codigo
	oPrint:Say(000390,1520,"Agência / Código Beneficiário",oFont1)
	oPrint:Say(000430,1700,"5004/5747201",oFont7)
	oPrint:Box(000450,0100,0530,0350) //Box Data Documento
	oPrint:Say(000470,0120,"Dt Documento",oFont1)
	oPrint:Say(000515,0120,StrZero(Day(aDadosTit[4]),2) +"/"+ StrZero(Month(aDadosTit[4]),2) +"/"+ Right(Str(Year(aDadosTit[4])),4),oFont2)
	oPrint:Box(000450,0350,0530,0700) //Box No Documento
	oPrint:Say(000470,0390,"Nº.Do Documento",oFont1)
	oPrint:Say(000515,0370,aDadosTit[7]+aDadosTit[1],oFont2)
	oPrint:Box(000450,0690,0530,0853) //Box Especie Doc
	oPrint:Say(000470,0720,"Esp.Doc.",oFont1)
	oPrint:Say(000515,0720,"DM",oFont2)
	oPrint:Box(000450,0850,0530,1060) //Box Aceite
	oPrint:Say(000470,0870,"Aceite",oFont1)
	oPrint:Say(000515,0870," N",oFont2)
	oPrint:Box(000450,1060,0530,1500) //Box Data do Processamento
	oPrint:Say(000470,1080,"Data do Processamento",oFont1)
	oPrint:Say(000515,1090,StrZero(Day(aDadosTit[3]),2) +"/"+ StrZero(Month(aDadosTit[3]),2) +"/"+ Right(Str(Year(aDadosTit[3])),4),oFont2)
	oPrint:Box(000450,1500,0530,2200) //Box Nosso Numero	
	oPrint:Say(000470,1520,"Nosso Número",oFont1)
	oPrint:Say(000515,1700,/*Right(AllTrim(SE1->E1_NUMBCO),7)*/Right(AllTrim(SE1->E1_IDCNAB),7)+'-'+SE1->E1_XDVBOL,oFont7) //E1_NUMBCO
	oPrint:Box(000525,0100,0610,0350) //Box Uso do Banco
	oPrint:Say(000560,0120,"Uso do Banco",oFont1)
	oPrint:Box(000525,0350,0610,0500) //Box Carteia
	oPrint:Say(000560,0370,"Carteira",oFont1)
	oPrint:Say(000600,0370,"1",oFont2)
	oPrint:Box(000525,0480,0610,0700) //Box Especie
	oPrint:Say(000560,0520,"Espécie",oFont1)
	oPrint:Say(000600,0520,"REAL",oFont2)
	oPrint:Box(000525,0685,0610,1060) //Box Quantidade
	oPrint:Say(000560,0720,"Quantidade",oFont1)
	oPrint:Box(000525,1060,0610,1500) //Box Valor
	oPrint:Say(000560,1090,"Valor",oFont1)
	oPrint:Box(000525,1500,0610,2200) //Box Valor do Documento
	oPrint:Say(000560,1520,"(=) Valor do Documento",oFont1)
	oPrint:Say(000600,1750,AllTrim(Transform(aDadosTit[5],"@E 99,999,999.99")),oFont7)
	oPrint:Box(000610,0100,1010,1500) //Box Instrucoes
	oPrint:Say(000640,0120,"Instruções (TODAS AS INFORMAÇÕES DESTE BOLETO SÃO DE EXCLUSIVA RESPONSABILIDADE DO BENEFICIÁRIO)",oFont1)
	
	oPrint:Say(000680,0120,aBolText[1]+" "+AllTrim(Transform((aDadosTit[5]*0.02),"@E 99,999.99")) 		,oFont7,100)  //"Após o Vencimento Mora diária 0,33%",oFont7,100)
	oPrint:Say(000710,0120,aBolText[2]+" "+AllTrim(Transform(((aDadosTit[5]*0.33)/100),"@E 99,999.99")) ,oFont7,100)  //"Multa de 2% ao mês",oFont7,100)
	oPrint:Say(000740,0120,aBolText[3]																	,oFont7,100)

	If SE1->E1_DESCFIN > 0
		cMsgDesc := "ATÉ " + DToC(aDadosTit[4]) + " DESCONTO DE R$" + AllTrim(Transform(((aDadosTit[5]*SE1->E1_DESCFIN)/100),"@E 99,999.99"))
		oPrint:Say(000800, 120, cMsgDesc, oFont7)
	Elseif SE1->E1_DECRESC > 0
		cMsgDesc := "ATÉ " + DToC(aDadosTit[4]) + " DESCONTO DE R$" + AllTrim(Transform(SE1->E1_DECRESC,"@E 99,999.99"))
		oPrint:Say(000800, 120, cMsgDesc, oFont7)
	Endif 
	
	oPrint:Box(000610,1500,0690,2200) //Box Desconto
	oPrint:Say(000640,1520,"(-) Desconto / Abatimento",oFont1)
	oPrint:Box(000690,1500,0770,2200) //Box Outras Deducoes
	oPrint:Box(000770,1500,0850,2200) //Box Mora/Multa
	oPrint:Say(000800,1520,"(+) Mora / Multa",oFont1)
	oPrint:Box(000850,1500,0930,2200) //Box Outros Acrescimos
	oPrint:Box(000930,1500,1010,2200) //Box Valor Cobrado
	oPrint:Say(000950,1520,"(=) Valor Cobrado",oFont1)

	oPrint:Box(001010,0100,1185,2200) //Box Pagador
	oPrint:Say(001050,0120,"Pagador:",oFont1)
	oPrint:Say(001050,0250,AllTrim(aDadosSac[1])+" ("+AllTrim(aDadosSac[2])+")",oFont8)

	// Verifico a quantidade de caracteres do CNPJ do cliente para tratar com máscara
	If aDadosSac[8] = "J"
		cCgc := Transform(aDadosSac[7],"@R 99.999.999/9999-99")
	Else
		cCgc := Transform(aDadosSac[7],"@R 999.999.999-99")
	EndIf
	// ---

	oPrint:Say(001050,1300,"CPF/CNPJ:",oFont1)
	oPrint:Say(001050,1430,cCgc,oFont1)
	oPrint:Say(001090,0120,"Endereço: ",oFont1,100)
	oPrint:Say(001090,0250,AllTrim(aDadosSac[3])+" "+AllTrim(aDadosSac[9])+" - "+Transform(aDadosSac[6],"@R 99999-999")+Space(2)+RTrim(aDadosSac[4])+"-"+aDadosSac[5],oFont8,100)
	oPrint:Say(001170,0120,"Sacador/Avalista:",oFont1)
	oPrint:Say(001170,0330,Alltrim(aDadosSac[1]),oFont8,100)
	oPrint:Say(001210,1450,"Autenticação Mecânica",oFont1)
	oPrint:Say(001420,0010,Replicate("- -",1800),oFont1)

	// Segunda parte do boleto
	oPrint:SayBitmap(001450,0100,cLogo,300,150)
	oPrint:Say(001565,0700," |  756  | ",oFont5,100)

	oPrint:Say(001565,1000,Transform(aCB_RN_NN[2],"@R 99999.99999 99999.999999 99999.999999 9 99999999999999"),oFont6,100) //Impressão da Linha Digitavel
	oPrint:Box(001580,0100,1660,1500)//Local de Pagamento
	oPrint:Say(001605,0120,"Local de Pagamento",oFont1,100)
	oPrint:Say(001632,0120,"ATÉ O VENCIMENTO PAGUE PREFERENCIALMENTE NO SICOOB",oFont2,100)
	oPrint:Say(001650,0120,"APÓS O VENCIMENTO PAGUE SOMENTE NO SICOOB",oFont2,100)
	oPrint:Box(001580,1500,1660,2200)// Vencimento
	oPrint:Say(001605,1520,"Vencimento",oFont1,100)
	oPrint:Say(001640,2000,StrZero(Day(aDadosTit[4]),2) +"/"+ StrZero(Month(aDadosTit[4]),2) +"/"+ Right(Str(Year(aDadosTit[4])),4),oFont7,100)
	oPrint:Box(001660,0100,1740,1500)//Beneficiário
	oPrint:Say(001680,0120,"Beneficiário",oFont1,100)
	oPrint:Say(001720,0120,AllTrim(aDadosEmp[1])+" ("+AllTrim(aDadosEmp[6])+")",oFont2,100)
	oPrint:Box(001660,1500,1740,2200)//Agência / Código Beneficiário
	oPrint:Say(001680,1520,"Agência / Código Beneficiário",oFont1,100)
	oPrint:Say(001720,1700,"5004/5747201",oFont7,100)
	oPrint:Box(001740,0100,1820,0350)//Data do Documento
	oPrint:Say(001760,0120,"Dt Documento",oFont1,100)
	oPrint:Say(001810,0120,StrZero(Day(dDataBase),2) +"/"+ StrZero(Month(dDataBase),2) +"/"+ Right(Str(Year(dDataBase)),4),oFont2,100)
	oPrint:Box(001740,0350,1820,0700)//Número do documento.
	oPrint:Say(001760,0370,"Nº. Do Documento",oFont1,100)
	oPrint:Say(001810,0370,aDadosTit[7]+aDadosTit[1],oFont2,100)
	oPrint:Box(001740,0696,1820,0850)//Espécie do Documento
	oPrint:Say(001760,0720,"Esp.Doc.",oFont1,100)
	oPrint:Say(001810,0720,"DM",oFont2,100)
	oPrint:Box(001740,0850,1820,1060)//Aceite
	oPrint:Say(001760,0870,"Aceite",oFont1,100)
	oPrint:Say(001810,0870," N",oFont2,100)
	oPrint:Box(001740,1060,1820,1500)//Data do Processamento
	oPrint:Say(001760,1080,"Data do Processamento",oFont1,100)
	oPrint:Say(001810,1090,StrZero(Day(aDadosTit[3]),2) +"/"+ StrZero(Month(aDadosTit[3]),2) +"/"+ Right(Str(Year(aDadosTit[3])),4),oFont2,100)
	oPrint:Box(001740,1500,1820,2200)//Nosso Número
	oPrint:Say(001760,1520,"Nosso Número",oFont1,100)
	oPrint:Say(001810,1700,/*Right(AllTrim(SE1->E1_NUMBCO),7)*/Right(AllTrim(SE1->E1_IDCNAB),7)+'-'+SE1->E1_XDVBOL,oFont7,100) //E1_NUMBCO
	oPrint:Box(001820,0100,1900,0350)//Uso do banco
	oPrint:Say(001840,0120,"Uso do Banco",oFont1,100)
	oPrint:Box(001820,0350,1900,0500)//Carteira
	oPrint:Say(001840,0370,"Carteira",oFont1,100)
	oPrint:Say(001880,0370,"1",oFont2,100)
	oPrint:Box(001820,0496,1900,0700)//Espécie
	oPrint:Say(001840,0520,"Espécie",oFont1,100)
	oPrint:Say(001880,0520,"REAL",oFont2,100)
	oPrint:Box(001820,0700,1900,1060)//Quantidade
	oPrint:Say(001840,0720,"Quantidade",oFont1,100)
	oPrint:Box(001820,1060,1900,1500)//Valor
	oPrint:Say(001840,1090,"Valor",oFont1,100)
	oPrint:Box(001820,1500,1900,2200)//(=) Valor do documento
	oPrint:Say(001840,1520,"(=) Valor do Documento",oFont1,100)
	oPrint:Say(001880,1750,AllTrim(Transform(aDadosTit[5],"@E 99,999,999.99")),oFont7,100)
	oPrint:Box(001900,0100,2300,1500)//Instruções
	oPrint:Say(001920,0120,"Instruções (TODAS AS INFORMAÇÕES DESTE BOLETO SÃO DE EXCLUSIVA RESPONSABILIDADE DO BENEFICIÁRIO)",oFont1,100)
	
	oPrint:Say(001960,0120,aBolText[1]+" "+AllTrim(Transform((aDadosTit[5]*0.02),"@E 99,999.99")) 		,oFont7,100)  //"Após o Vencimento Mora diária 0,33%",oFont7,100)
	oPrint:Say(001990,0120,aBolText[2]+" "+AllTrim(Transform(((aDadosTit[5]*0.33)/100),"@E 99,999.99")) ,oFont7,100)  //"Multa de 2% ao mês",oFont7,100)
	oPrint:Say(002020,0120,aBolText[3]																	,oFont7,100)

	If SE1->E1_DESCFIN > 0
		cMsgDesc := "ATÉ " + DToC(aDadosTit[4]) + " DESCONTO DE R$" + AllTrim(Transform(((aDadosTit[5]*SE1->E1_DESCFIN)/100),"@E 99,999.99"))
		oPrint:Say(002080, 120, cMsgDesc, oFont7)
	Elseif SE1->E1_DECRESC > 0
		cMsgDesc := "ATÉ " + DToC(aDadosTit[4]) + " DESCONTO DE R$" + AllTrim(Transform(SE1->E1_DECRESC,"@E 99,999.99"))
		oPrint:Say(002080, 120, cMsgDesc, oFont7)
	Endif 
	
	oPrint:Box(001900,1500,1982,2200)//Desconto / Abatimento
	oPrint:Say(001920,1520,"(-) Desconto / Abatimento",oFont1,100)
	oPrint:Box(001980,1500,2060,2200)
	oPrint:Box(002060,1500,2140,2200)//(+) Mora / Multa
	oPrint:Say(002080,1520,"(+) Mora / Multa",oFont1,100)
	oPrint:Box(002140,1500,2220,2200)
	oPrint:Box(002220,1500,2300,2200)//(=) Valor Cobrado
	oPrint:Say(002240,1520,"(=) Valor Cobrado",oFont1,100)
	oPrint:Box(002300,0100,2475,2200)//Pagador

	oPrint:Say(002340,0120,"Pagador:",oFont1,100)
	oPrint:Say(002340,0250,AllTrim(aDadosSac[1])+" ("+AllTrim(aDadosSac[2])+")",oFont8,100)
	oPrint:Say(002460,0120,"Sacador/Avalista:",oFont1,100)
	oPrint:Say(002460,0330,AllTrim(aDadosSac[1])+" ("+AllTrim(aDadosSac[2])+")",oFont8,100)
	oPrint:Say(002500,1450,"Autenticação Mecânica / FICHA DE COMPENSAÇÃO",oFont1,100)
	oPrint:Say(002340,1300,"CPF/CNPJ: ",oFont1,100)
	oPrint:Say(002340,1430,cCgc,oFont1,100)
	oPrint:Say(002380,0120,"Endereço: ",oFont1,100)
	oPrint:Say(002380,0250,AllTrim(aDadosSac[3])+" "+AllTrim(aDadosSac[9])+" - "+Transform(aDadosSac[6],"@R 99999-999")+Space(2)+RTrim(aDadosSac[4])+"-"+aDadosSac[5],oFont8,100)

	//Impressao do Codigo de Barras
	oPrint:FWMsBar("INT25",60,1.5,aCB_RN_NN[1],oPrint,.F.,,.T.,0.035,1.3,.F.,oFont2,Nil,.F.)
	
	oPrint:EndPage() // Finaliza a página
	
Return

/*=================================================================
Autor: Vinicius N. de Oliveira
Uso: Iannuzzi
Data: 11/04/2023
Info: Montagem da linha digitável e do código de barras
*==================================================================*/
Static Function xLinhaDig(cCodBanco,cCodMoeda,cCarteira,cAgencia,cConta,cDvConta,nValor,dVencto,cNroDoc)

	Local cValorFinal := StrZero(Int(nValor*100),10)
	Local cFator      := cValToChar(dVencto - CToD("29/05/2022")) //StrZero((dVencto - CtoD("03/07/2000")) + 1000,4)
	Local cTemp       := ""
	Local cDV		  := "" 
	Local cLinDig	  := ""
	Local cNumDoBco   := Right(RTrim(SE1->E1_IDCNAB),7) /*Right(RTrim(SE1->E1_NUMBCO), 7)*/ // Nosso numero
	Local cParcela    := ""
	Local cCodCliente := "5747201"
	Local cCodCar 	  := "01"
	Local cDvCB	      := ""
	Local cDvNumBco   := ""
	Local cNossoNum   := ""

	If !Empty(SE1->E1_PARCELA)
		cParcela := '00'+AllTrim(SE1->E1_PARCELA)
	Else
		cParcela := '001'
	Endif 

	//Nosso númeor centralizado na mesma função da remessa
	cNossoNum := U_xNossoNum()
	cDvNumBco := AllTrim(SE1->E1_XDVBOL)
	// ----
		
	/*****************************
	Definicao do CODIGO DE BARRAS
	*******************************/
	
	//Campo Obrigatório: determinado pelo BACEN
	cCodBar := AllTrim(cCodBanco)        // 01 a 03
	cCodBar += AllTrim(cCodMoeda)        // 04 a 04
	cCodBar += "0"					     // 05 a 05 - DV (será preenchido após o cálculo, conforme função delphi
	cCodBar += cFator		             // 06 a 09
	cCodBar += AllTrim(cValorFinal)      // 10 a 19
	
	//Campo Livre, conforme definição de cada banco
	cCodBar += cCarteira             // 20 a 20
	cCodBar += cAgencia		   		 // 21 a 24
	cCodBar += cCodCar				 // 25 A 26
	cCodBar += cCodCliente			 // 27 a 33
	cCodBar += cNumDoBco + cDvNumBco // 34 a 41
	cCodBar += cParcela			     // 32 a 35
	
	cDvCB   := Modulo11(cCodBar)	
	cCodBar := Left(cCodBar,4) + cDvCB + SubStr(cCodBar,6)
	
	/****************************************************
	Definicao da LINHA DIGITAVEL (Representacao Numerica)
	
	Campo 1			Campo 2			Campo 3			Campo 4		Campo 5
	AAABC.CCDDX		DDDDD.DDFFFY	FGGGG.GGHHHZ	K			UUUUVVVVVVVVVV
	
	CAMPO 1:
	AAA = Codigo do banco na Camara de Compensacao                   
	B = Codigo da moeda, sempre 9
	CCC = Codigo da Carteira de Cobranca
	DD = Dois primeiros digitos no nosso numero
	X = DAC que amarra o campo, calculado pelo Modulo 10 da String do campo
	****************************************************/
	
	cTemp   := cCodBanco + cCodMoeda + cCarteira + Right(AllTrim(SE1->E1_AGEDEP),4)
	cDV		:= AllTrim(Str(Modulo10(cTemp)))	
	cCampo1 := SubStr(cTemp,1,5) + AllTrim(SubStr(cTemp,6)) + cDV
	
	/**************************************************
	CAMPO 2:
	DDDDDD = Restante do Nosso Numero
	E = DAC do campo Agencia/Conta/Carteira/Nosso Numero
	FFF = Tres primeiros numeros que identificam a agencia
	Y = DAC que amarra o campo, calculado pelo Modulo 10 da String do campo
	****************************************************/
	
	cTemp	:= PadL(AllTrim(cCodCar),2,"0") + Right(cCodCliente,7) + Left(cNumDoBco,1)
	cDV		:= AllTrim(Str(Modulo10(cTemp)))
	cCampo2 := SubStr(cTemp,1,5) + Substr(cTemp,6) + cDV
	
	/**************************************************
	CAMPO 3:
	F = Restante do numero que identifica a agencia
	GGGGGG = Numero da Conta + DAC da mesma
	HHH = Zeros (Nao utilizado)
	Z = DAC que amarra o campo, calculado pelo Modulo 10 da String do campo
	****************************************************/
	
	cTemp   := Substr(cNumDoBco,2) + cDvNumBco + cParcela
	cDV	    := AllTrim(Str(Modulo10(cTemp)))	
	cCampo3	:= Substr(cTemp,1,5) + Substr(cTemp,6) + cDV
	
	/**************************************************
	CAMPO 4:
	K = DAC do Codigo de Barras
	****************************************************/

	cCampo4 :=  cDvCB

	/**************************************************
	CAMPO 5:
	UUUU = Fator de Vencimento
	VVVVVVVVVV = Valor do Titulo
	***************************************************/
	
	cCampo5 := cFator + cValorFinal
	
	cLinDig := cCampo1 + cCampo2 + cCampo3 + cCampo4 + cCampo5
	
	cTemp := SubStr(cLinDig,01,03) //Codigo do banco
	cTemp += SubStr(cLinDig,04,01) //Moeda
	cTemp += SubStr(cLinDig,33,01) //Digito verificador
	cTemp += SubStr(cLinDig,34,04) //Fator de vencimento
	cTemp += SubStr(cLinDig,38,10) //Valor do documento
	cTemp += SubStr(cLinDig,05,01) //Carteira
	cTemp += SubStr(cLinDig,06,04) //Agencia
	cTemp += SubStr(cLinDig,11,02) //Modalidade de cobrança
	cTemp += SubStr(cLinDig,13,07) //Código do cliente
	cTemp += SubStr(cLinDig,20,01) //Nosso número inicio
	cTemp += SubStr(cLinDig,22,07) //Nosso número fim
	cTemp += SubStr(cLinDig,29,03) //Parcela
	
	cLinDig := cCampo1 + cCampo2 + cCampo3 + Modulo11(cTemp) + cCampo5

Return{cCodBar,cLinDig,cNossoNum}

/*=================================================================
Autor: Vinicius N. de Oliveira
Uso: Iannuzzi
Data: 11/04/2023
Info: Cálculo do Modulo 10 para obtenção do DV dos campos dos código 
de barras
*==================================================================*/
Static Function Modulo10(cData)

	Local nL  := Len(cData)
	Local nD  := 0
	Local nP  := 0
	Local lB  := .T.
	
	While nL > 0
	
		nP := Val(SubStr(cData,nL,1))
		
		If lB
		
			nP := nP * 2
			
			If nP > 9
				nP := nP - 9
			Endif
			
		Endif
		
		nD := nD + nP
		nL := nL - 1
		lB := !lB
		
	EndDo
	
	nD := 10 - (Mod(nD,10))
	
	If nD = 10
		nD := 0
	Endif 
	
Return(nD)

/*=================================================================
Autor: Vinicius N. de Oliveira
Uso: Iannuzzi
Data: 11/04/2023
Info: Valido a existência do nosso número que consta na SEE
*==================================================================*/
Static Function xValNumBCO(cNumBCO)

	Local aArea    := GetArea()
	Local lRetorno := .T.
	Local cTemp    := GetNextAlias()
	Local cQuery   := ""	

	cQuery := "SELECT * FROM "+RetSQLName("SE1")
	cQuery += " WHERE E1_NUMBCO = '"+cNumBCO+"'"
	cQuery += " 	AND D_E_L_E_T_ <> '*'"
	
	If Select(cTemp) > 0
    	(cTemp)->(DbCloseArea())
    	cTemp := GetNextAlias()
    Endif
	
	cQuery := ChangeQuery(cQuery)
    
    DbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cTemp,.F.,.T.)

	DbSelectArea(cTemp)
	
	(cTemp)->(DbGoTop())
	
	//Caso entre no while significa que já possui registr na SE1 com esse código de nosso número  
	While !((cTemp)->(Eof()))
	
		lRetorno := .F.
	
		(cTemp)->(DbSkip())
	
	EndDo

	If !lRetorno
		RecLock("SEE",.F.)
		SEE->EE_FAXATU := StrZero((Val(Alltrim(SEE->EE_FAXATU))+1),8)
		SEE->(MsUnlock())
	Endif 

	RestArea(aArea)

Return(lRetorno)

/*=================================================================
Autor: Vinicius N. de Oliveira
Uso: Iannuzzi
Data: 11/04/2023
Info: Calculo do Modulo 11 para obtencao do DV do Codigo de Barras
*==================================================================*/
Static Function Modulo11(cCodBarra)

	Local cDvMod11  := ""
	Local cIndice 	:= "43290876543298765432987654329876543298765432"
	Local nContador	:= 0
	Local nSoma		:= 0
	
	For nContador := 1 To 44 STEP 1
	
		nSoma += Val(SubStr(cCodBarra,nContador,1)) *  Val(SubStr(cIndice,nContador,1)) // SOMATÓRIA PARA COMPOR A BASE DE CÁLCULO PARA O DÍGITO VERIFICADOR
		
	Next nContador
	
	cDvMod11 := AllTrim(Str(11 - Mod(nSoma,11)))
	
	If cDvMod11 <= '1' .Or. cDvMod11 > '9'
		cDvMod11 := '1'
	Endif 

Return(cDvMod11)

/*=================================================================
Autor: Vinicius N. de Oliveira
Uso: Iannuzzi
Data: 11/04/2023
Info: Inclui as perguntas na SX1
*==================================================================*/
Static Function AjustaSX1(cPerg)

	Local aRegs := {}
	Local I, J

	//Adiciono um novo elemento no final do array
	aAdd(aRegs,{cPerg,"01","Prefixo de?"  ,"","","mv_ch1","C",03,00,0,"G","","mv_par01","","","","","","","","","","","","","","","","","","","","","","","","",""})
	aAdd(aRegs,{cPerg,"02","Prefixo até?" ,"","","mv_ch2","C",03,00,0,"G","","mv_par02","","","","","","","","","","","","","","","","","","","","","","","","",""})
	aAdd(aRegs,{cPerg,"03","Número de?"   ,"","","mv_ch3","C",09,00,0,"G","","mv_par03","","","","","","","","","","","","","","","","","","","","","","","","",""})
	aAdd(aRegs,{cPerg,"04","Número até?"  ,"","","mv_ch4","C",09,00,0,"G","","mv_par04","","","","","","","","","","","","","","","","","","","","","","","","",""})
	aAdd(aRegs,{cPerg,"05","Parcela de?"  ,"","","mv_ch5","C",03,00,0,"G","","mv_par05","","","","","","","","","","","","","","","","","","","","","","","","",""})
	aAdd(aRegs,{cPerg,"06","Parcela até?" ,"","","mv_ch6","C",03,00,0,"G","","mv_par06","","","","","","","","","","","","","","","","","","","","","","","","",""})	
	Aadd(aRegs,{cPerg,"07","Do Bordero?"  ,"","","mv_ch7","C",06,00,0,"G","","mv_par07","","","","","","","","","","","","","","","","","","","","","","","","",""})
	Aadd(aRegs,{cPerg,"08","Ate Bordero?" ,"","","mv_ch8","C",06,00,0,"G","","mv_par08","","","","","","","","","","","","","","","","","","","","","","","","",""})

	DbSelectArea("SX1")
	SX1->(DbSetOrder(1))

	For I := 1 To Len(aRegs)
		If !DbSeek(cPerg + aRegs[ I, 2 ])
			RecLock("SX1",.T.)
			For J := 1 To FCount()
				If J <= Len(aRegs[ I ])
					FieldPut(J, aRegs[ I, J ])
				Endif
			Next
			SX1->(MsUnlock())
		Endif
	Next

Return
