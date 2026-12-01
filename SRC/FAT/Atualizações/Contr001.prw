#INCLUDE "topconn.ch"
#INCLUDE "SHELL.CH"
#INCLUDE "Protheus.ch"                                
#INCLUDE "TBICONN.CH"
#INCLUDE "FWPrintSetup.ch"

#DEFINE IMP_SPOOL 2
                                                                          

User Function Contr001()   
Local   cPerg     := 'CONTR001'    
Local aRetPerg  
Local cPedido     := ""
Local cCliente    := ""
Local cCGC        := ""
Local cIE         := ""
Local cEndereco   := ""
Local cBCUF       := ""
Local cCEP        := ""
Local nTotal1     := 0
Local nTotal2     := 0  
Local cMun        := ''
Local cEmissao    := ''
Local cQry      := ''
Local nQry      := 0
Local nLinFim	:= 0	// Linha final para montar a caixa dos itens
Local Fol       := 1  

Private nLin      := 0100	// Controla a linha por extenso
Private oPrinter      

AjustarX1()     

aRetPerg := Pergunte(cPerg,.T.)    
if aRetPerg == .F.
   return
endif	 

cPedido     := MV_PAR01

oFont1 := TFont():New( "Courier New", , -18, .T.)
oFont10	:= TFont():New('Courier New',10,10,,.F.,,,,.T.,.F.)
oFont10n := TFont():New('Courier New',10,10,,.T.,,,,.T.,.F.)
oFont11	:= TFont():New('Tahoma' ,11,11,,.F.,,,,.T.,.F.)
oFont11n := TFont():New('Tahoma' ,11,11,,.T.,,,,.T.,.F.)
oFont15	:= TFont():New('Courier New',15,15,,.T.,,,,.T.,.F.)

If oPrinter == Nil
     lPreview := .T.
     oPrinter      := FWMSPrinter():New('Contrato',6,.F.,,.T.)
     oPrinter:SetPortrait()
     //oPrinter:Setup()
     oPrinter:SetPaperSize(9)
     //oPrinter:SetMargin(60,60,60,60)
     oPrinter:cPathPDF :="C:\TEMP\"       
EndIf       

oPrinter:StartPage()
//oPrinter:Box(10,10,400,501)
//oPrinter:Say( 30, 30, "texto para visualização", oFont1)
cQry := "select C6_ITEM, C6_PRODUTO, C6_DESCRI,  C6_SEGUM, C6_UM, C6_UNSVEN,  C6_QTDVEN, C6_PRCVEN, C6_VALOR, C6_ENTREG, C6_PEDCLI, C6_PRUNIT, "
cQry += " A1_NOME, A1_CGC, A1_CONTATO,A1_INSCR, A1_TEL, A1_END, A1_BAIRRO,A1_MUN, A1_CEP,  "
cQry += " A1_EMAIL, A1_EST, A1_COD, A3_NOME, "
cQry += " (C5_DESC1 + C5_DESC2 + C5_DESC3 + C5_DESC4 + case when ACO_PERDES is null then 0 else ACO_PERDES end) AS DESCONTO, "
cQry += " C5_NUM, C5_EMISSAO, C5_CONDPAG, C5_MENNOTA, E4_CODIGO, E4_COND, E4_DESCRI, cast(C6_ENTREG AS DATE) AS ENTREGA"
cQry += " from " + RetSqlName("SC5")       
cQry += " left join " + RetSqlName("SC6") + " on C5_NUM = C6_NUM AND C5_FILIAL = C6_FILIAL AND " + RetSqlName("SC6") +".D_E_L_E_T_ <> '*' "
cQry += " left join " + RetSqlName("SA1") + " ON C5_CLIENTE = A1_COD AND C5_LOJACLI = A1_LOJA and " + RetSqlName("SA1") +".D_E_L_E_T_ <> '*' "
cQry += " left join " + RetSqlName("SA3") + " ON A3_COD = C5_VEND1 and " + RetSqlName("SA3") +".D_E_L_E_T_ <> '*' "
cQry += " left join " + RetSqlName("SE4") + " ON E4_CODIGO = C5_CONDPAG and " + RetSqlName("SE4") +".D_E_L_E_T_ <> '*' "
cQry += " left  join " + RetSqlName("ACO") + " ON ACO_FILIAL = C5_FILIAL and ACO_CODCLI = C5_CLIENTE and ACO_LOJA = C5_LOJACLI and ACO_CODTAB = C5_TABELA and " + RetSqlName("ACO") +".D_E_L_E_T_ <> '*' "
cQry += " where C5_NUM = '" + cPEDIDO + "'"     
cQry += " and "+ RetSqlName("SC5") +".D_E_L_E_T_ <> '*' "
cQry += " order by C6_ITEM, C6_PRODUTO"

cQry := ChangeQuery( cQry )


If Select("TMPPED") != 0
	TMPPED->(dbCloseArea())
EndIf
                  
dbUseArea(.T.,"TOPCONN", TCGenQry(,,cQry),"TMPPED", .F., .T.)

Count to nQry                   
if nQry > 0     
	TMPPED->(dbgotop())   

    cPedido     := TMPPED->C5_NUM
    cCliente    := TMPPED->A1_NOME
    cCGC        := TMPPED->A1_CGC
    cIE         := TMPPED->A1_INSCR
    cEndereco   := TMPPED->A1_END
    cBCUF       := alltrim(TMPPED->A1_BAIRRO) + "  " + alltrim(TMPPED->A1_MUN) + "  " + alltrim(TMPPED->A1_EST)
    cMun        := alltrim(SM0->M0_CIDCOB)
    cCEP        := TMPPED->A1_CEP
    cEmissao    := TMPPED->C5_EMISSAO
    xCabec1(cPedido, cCliente, cCGC, cIE, cEndereco, cBCUF, cCEP)
    
    nlin := 305
	While ! TMPPED->(Eof())
            
            oPrinter:Box(nLin -10,15,nLin + 5,500)
            oPrinter:Box(nLin -10,70,nLin + 5,70)
            oPrinter:Box(nLin -10,400,nLin + 5,400)

			//oPrinter:Say(nLin,0020,TRANSFORM(TMPPED->C6_UNSVEN,"@E 999.99"),oFont10)
			oPrinter:Say(nLin,0020,TRANSFORM(TMPPED->C6_QTDVEN,"@E 999.99"),oFont10)
			oPrinter:Say(nLin,0080,TMPPED->C6_DESCRI ,oFont10)
                              
            //nTotal1 := (TMPPED->C6_PRCVEN * TMPPED->C6_UNSVEN)
            nTotal1 := (TMPPED->C6_PRCVEN * TMPPED->C6_QTDVEN)
            
			oPrinter:Say(nLin,0420,TRANSFORM(nTotal1,"@E 99,999,999.99"),oFont10)     
			  
			ntotal2 := nTotal2 + nTotal1


			nLin += 15
            
			If	( nLin >= 700 )
				oPrinter:Line(nLin,005,nLin,600)
				oPrinter:EndPage()
				nLin:= 10
				oPrinter:StartPage()
				nLin := 030
			EndIf
		//ENDIF
		TMPPED->(DbSkip())
	End  
	/*   
    oPrinter:Box(nLin -10,15,nLin + 5,500)
    oPrinter:Box(nLin -10,70,nLin + 5,70)
    oPrinter:Box(nLin -10,400,nLin + 5,400)
	oPrinter:Say(nLin,0320,"TOTAL " ,oFont10n)
    oPrinter:Say(nLin,0420,TRANSFORM(nTotal2,"@E 99,999,999.99"),oFont10n)     
    */
    xFinal(nlin,cPedido, cCliente, cCGC, cIE, cEndereco, cBCUF, cCEP, cMun, cEmissao)        
    oPrinter:EndPage()

endif

If lPreview
     oPrinter:Preview()
EndIf                      

FreeObj(oPrinter)
oPrinter := Nil


Return
        

Static Function xCabec1(cPedido, cCliente, cCGC, cIE, cEndereco, cBCUF, cCEP)

Local nlin := 001    
     
oPrinter:SayBitmap(nLin,220,'\system\lgmid0101.png',150,080 )
nlin := 070
oPrinter:Say(nLin,200,OemToAnsi('CNPJ: 58.938.239/0001-97 - IE: 190.487.155.116'),oFont11n)
//oPrinter:Say(nLin,500,OemToAnsi(dtoc(cDtdia)),oFont10)
nLin += 10
oPrinter:Say(nLin,180,OemToAnsi('RUA ANTONIO DA CUNHA LEITE, 2374 - BAIRRO PORTAO - ATIBAIA - SP'),oFont11n)
nLin += 20
oPrinter:Say(nLin,220,OemToAnsi('CONTRATO DE COMODATO PED ' + cPedido),oFont11n)
nLin += 30
oPrinter:Say(nLin,0020,OemToAnsi('Comodante: IANNUZZI PAES CONGELADOS INDUSTRIA LTDA'),oFont10)
oPrinter:Say(nLin,0020,OemToAnsi('__________________________________________________'),oFont10)   
nLin += 10
oPrinter:Say(nLin,0020,OemToAnsi('CNPJ: 58.938.239/0001-97 - IE: 190.487.155.116'),oFont10)  
nLin += 10
oPrinter:Say(nLin,0020,OemToAnsi('RUA ANTONIO DA CUNHA LEITE, 2374 - BAIRRO PORTAO - ATIBAIA - SP'),oFont10)  
nLin += 20
oPrinter:Say(nLin,0020,OemToAnsi('Comodatário: ' + alltrim(cCliente)),oFont10)     
oPrinter:Say(nLin,0020,OemToAnsi('____________ ' + Replicate('_',len(alltrim(cCliente)))),oFont10) 
nLin += 10
oPrinter:Say(nLin,0020,OemToAnsi('CNPJ: ' + Alltrim(cCGC) + ' - IE: ' + alltrim(cIE)),oFont10)  
nLin += 10
oPrinter:Say(nLin,0020,OemToAnsi(alltrim(cEndereco)),oFont10)  
nLin += 10
oPrinter:Say(nLin,0020,OemToAnsi(cBCUF + "  " + cCEP),oFont10)  
nLin += 20  
oPrinter:Say(nLin,0020,OemToAnsi('As partes acima qualificadas têm, entre si, pelo presente contrato particular de comodato, acordado o seguinte:'),oFont10)         
nLin += 20    
oPrinter:Say(nLin,0020,OemToAnsi('a) COMODATANTE, neste ato, entrega em comodato para a COMODATARIA, que declara que recebeu em perfeitas condições de uso'),oFont10)
nLin += 10
oPrinter:Say(nLin,0020,OemToAnsi('para sua exclusiva posse e para ser utilizado exclusivamente para nosso produto, os bens.'),oFont10)
nLIn += 20    
xCabec2(nLin) 

Return 

Static Function xCabec2(nLin)  
nLin  := 290
oPrinter:Box(nLin -10,15,nLin + 5,500)
oPrinter:Say(nLin,0020,OemToAnsi("QUANT"),oFont10n)
oPrinter:Say(nLin,0080,OemToAnsi("EQUIPAMENTOS"),oFont10n)
oPrinter:Say(nLin,0420,OemToAnsi("VALOR"),oFont10n)
oPrinter:Box(nLin -10,70,nLin + 5,70)
oPrinter:Box(nLin -10,400,nLin + 5,400)
nLin+=10
Return 
     
Static Function xFinal(nLin,cPedido, cCliente, cCGC, cIE, cEndereco, cBCUF, cCEP, cMun, cEmissao)    
Local cMesExt:= ''
Local cDtdia := ''
if substr(cEmissao,5,2) == '01'
   cMesExt:= 'Janeiro'
elseif substr(cEmissao,5,2) == '02'
   cMesExt:= 'Fevereiro'
elseif substr(cEmissao,5,2) == '03'
   cMesExt:= 'Março'
elseif substr(cEmissao,5,2) == '04'
   cMesExt:= 'Abril'
elseif substr(cEmissao,5,2) == '05'
   cMesExt:= 'Maio'          
elseif substr(cEmissao,5,2) == '06'
   cMesExt:= 'Junho'
elseif substr(cEmissao,5,2) == '07'
   cMesExt:= 'Julho'
elseif substr(cEmissao,5,2) == '08'
   cMesExt:= 'Agosto'
elseif substr(cEmissao,5,2) == '09'
   cMesExt:= 'Setembro'
elseif substr(cEmissao,5,2) == '10'
   cMesExt:= 'Outubro'
elseif substr(cEmissao,5,2) == '11'
   cMesExt:= 'Novembro'
elseif substr(cEmissao,5,2) == '12'
   cMesExt:= 'Dezembro'
endif   

cDtdia := cMun + ', ' +substr(cEmissao,7,2) + ' de ' + cMesExt + ' de ' + substr(cEmissao,1,4) + '.' 
//nLin := 330 //////////   alterar
nLin += 30
If	( nLin >= 700 )
	oPrinter:Line(nLin,005,nLin,600)
	oPrinter:EndPage()
	nLin:= 10
	oPrinter:StartPage()
	nLin := 030
EndIf

oPrinter:Say(nLin,0020,OemToAnsi("b) Os bens acima descritos entreguem em comodato, destinam-se ao estabelecimento comercial da comodatária, que se obriga"),oFont10)

nlin += 10
oPrinter:Say(nLin,0020,OemToAnsi("   o mantido no uso que lhes são inerentes, comercializando em seu estabelecimento exclusivamente os produtos da IANNUZZI"),oFont10)

nlin += 10
oPrinter:Say(nLin,0020,OemToAnsi("   PAES CONGELADOS INDUSTRIA LTDA. respondendo pelos encargos da conservação dos bens, nos termos do artigo 1251 e seguintes do"),oFont10)

nlin += 10
oPrinter:Say(nLin,0020,OemToAnsi("   sua  código  civil  brasileiro  e  a  restituí-los,  desde  que  a(s)  circunstancia(s)  cesse(m)  a possibilidade do "),oFont10)

nlin += 10
oPrinter:Say(nLin,0020,OemToAnsi("   prosseguimento de utilização ou por deliberação exclusiva do comodante."),oFont10)

nlin += 10
If	( nLin >= 700 )
	oPrinter:Line(nLin,005,nLin,600)
	oPrinter:EndPage()
	nLin:= 10
	oPrinter:StartPage()
	nLin := 030
EndIf

oPrinter:Say(nLin,0020,OemToAnsi("c) A  comodatária  não  poderá  remover  o  bem  dado  para  outro local sem a anuência da coma Dante, bem como e vedado"),oFont10)

nlin += 10
oPrinter:Say(nLin,0020,OemToAnsi("   o empréstimo e ou cessão a terceiros a que titulo for."),oFont10)

nlin += 10
If	( nLin >= 700 )
	oPrinter:Line(nLin,005,nLin,600)
	oPrinter:EndPage()
	nLin:= 10
	oPrinter:StartPage()
	nLin := 030
EndIf

oPrinter:Say(nLin,0020,OemToAnsi("d) Fica acordado  entre as  partes que, no  caso de  extravio danificação dos bens descritos na clausula “a” acima, para"),oFont10)

nlin += 10
oPrinter:Say(nLin,0020,OemToAnsi("   efeito  indenizatório, o  valor  indica na  nota fiscal será corrigido pelo índice anual (IGPM/FGV), ou outro que por"),oFont10)

nlin += 10
oPrinter:Say(nLin,0020,OemToAnsi("    determinação federal venha a substituí-lo."),oFont10)

nlin += 10
If	( nLin >= 700 )
	oPrinter:Line(nLin,005,nLin,600)
	oPrinter:EndPage()
	nLin:= 10
	oPrinter:StartPage()
	nLin := 030
EndIf

oPrinter:Say(nLin,0020,OemToAnsi("e) O presente instrumento vigorara por prazo indeterminado, porem a emissão da nota fiscal de devolução pelo comodatário"),oFont10)

nlin += 10
oPrinter:Say(nLin,0020,OemToAnsi("   e a retirada dos bens pelo como  Dante caracteriza a rescisão do presente comodato."),oFont10)

nlin += 10
If	( nLin >= 700 )
	oPrinter:Line(nLin,005,nLin,600)
	oPrinter:EndPage()
	nLin:= 10
	oPrinter:StartPage()
	nLin := 030
EndIf

oPrinter:Say(nLin,0020,OemToAnsi("f) Fica  eleito o  foro da comarca de Atibaia/SP. No caso de ser necessária a intervenção  judicial quanto ao presente"),oFont10)

nlin += 10
oPrinter:Say(nLin,0020,OemToAnsi("   contrato."),oFont10)

nlin += 10
If	( nLin >= 700 )
	oPrinter:Line(nLin,005,nLin,600)
	oPrinter:EndPage()
	nLin:= 10
	oPrinter:StartPage()
	nLin := 030
EndIf

oPrinter:Say(nLin,0020,OemToAnsi("g) A manutenção e conserto que o equipamento possa precisar será por conta do como Dante."),oFont10)

nlin += 10
oPrinter:Say(nLin,0020,OemToAnsi("h) As partes  firmam o presente  contrato para  todos os  fins e efeitos de direito, o qual terá sua validade respeitada"),oFont10)

nlin += 10
oPrinter:Say(nLin,0020,OemToAnsi("   por eventuais herdeiros ou sucessores."),oFont10)

nlin += 10
If	( nLin >= 700 )
	oPrinter:Line(nLin,005,nLin,600)
	oPrinter:EndPage()
	nLin:= 10
	oPrinter:StartPage()
	nLin := 030
EndIf

oPrinter:Say(nLin,0020,OemToAnsi("i) Clausula Devolução: o comodatário tem o prazo de 30(trinta) dias para manter  uma media de 500 Paes por dia. Podendo"),oFont10)

nlin += 10
oPrinter:Say(nLin,0020,OemToAnsi("   ser prorrogado por mais 30 (trinta) dias."),oFont10)

nlin += 10
oPrinter:Say(nLin,0020,OemToAnsi("j) Fica por total responsabilidade de o cliente manter os bens citados em perfeito estado de conservação."),oFont10)

nlin += 20
oPrinter:Say(nLin,0020,OemToAnsi(cDtdia),oFont10)

nlin += 40
If	( nLin >= 700 )
	oPrinter:Line(nLin,005,nLin,600)
	oPrinter:EndPage()
	nLin:= 10
	oPrinter:StartPage()
	nLin := 030
EndIf
oPrinter:Say(nLin,0020,OemToAnsi("__________________________________"),oFont10)
oPrinter:Say(nLin,0350,OemToAnsi("__________________________________"),oFont10) 
nLin += 10
oPrinter:Say(nLin,0020,OemToAnsi("Comodante"),oFont10)
oPrinter:Say(nLin,0350,OemToAnsi("Comodatário"),oFont10)  
nLin += 10
oPrinter:Say(nLin,0020,OemToAnsi("IANNUZZI PAES CONGELADOS INDUSTRIA LTDA"),oFont10)
oPrinter:Say(nLin,0350,OemToAnsi(cCliente),oFont10)  
nLin += 10
oPrinter:Say(nLin,0020,OemToAnsi("CNPJ: 58.938.239/0001-97 - IE: 190.487.155.116"),oFont10)
oPrinter:Say(nLin,0350,OemToAnsi('CNPJ: ' + Alltrim(cCGC) + ' - IE: ' + alltrim(cIE)),oFont10)  

nlin += 30
If	( nLin >= 730 )
	oPrinter:Line(nLin,005,nLin,600)
	oPrinter:EndPage()
	nLin:= 10
   //	Fol++
	oPrinter:StartPage()
	nLin := 060
EndIf
oPrinter:Say(nLin,0020,OemToAnsi("__________________________________"),oFont10)
nLin += 10
oPrinter:Say(nLin,0020,OemToAnsi("Testemunha"),oFont10)
nLin += 10
oPrinter:Say(nLin,0020,OemToAnsi("ELTON MURAKAMI"),oFont10)
nLin += 10
oPrinter:Say(nLin,0020,OemToAnsi("CPF: 326.127.558-88 - RG: 35.070.082-5"),oFont10)

return                     

Static Function AjustarX1( cPerg )

PutSx1( "CONTR001" 	,; //-- 01 - X1_GRUPO
"01" 		,; //-- 02 - X1_ORDEM
"PEDIDO" ,; //-- 03 - X1_PERGUNT
""		,; //-- 04 - X1_PERSPA
""		,; //-- 05 - X1_PERENG
"mv_ch1"	,; //-- 06 - X1_VARIAVL
"C"		,; //-- 07 - X1_TIPO
06              ,; //-- 08 - X1_TAMANHO
00              ,; //-- 09 - X1_DECIMAL
1               ,; //-- 10 - X1_PRESEL
"G"		,; //-- 11 - X1_GSC
""		,; //-- 12 - X1_VALID
""		,; //-- 13 - X1_F3
""		,; //-- 14 - X1_GRPSXG
""		,; //-- 15 - X1_PYME
"MV_PAR01"	,; //-- 16 - X1_VAR01
""		,; //-- 17 - X1_DEF01 ( Primeiro Item da ComboBox )
""		,; //-- 18 - X1_DEFSPA1
""		,; //-- 19 - X1_DEFENG1
""		,; //-- 20 - X1_CNT01
""		,; //-- 21 - X1_DEF02 ( Segundo Item da ComboBox )
""		,; //-- 22 - X1_DEFSPA2
""		,; //-- 23 - X1_DEFENG2
""	    	,; //-- 24 - X1_DEF03 ( Terceiro Item da ComboBox )
""		,; //-- 25 - X1_DEFSPA3
""		,; //-- 26 - X1_DEFENG3
""		,; //-- 27 - X1_DEF04 ( Quarto Item da ComboBox )
""		,; //-- 28 - X1_DEFSPA4
""		,; //-- 29 - X1_DEFENG4
""		,; //-- 30 - X1_DEF05 ( Quinto Item da ComboBox )
""		,; //-- 31 - X1_DEFSPA5
""		,; //-- 32 - X1_DEFENG5
{ ""		,; //-- 33 - HelpPor1#3
""       	,; //--      HelpPor2#3
""   } 		,; //--      HelpPor3#3
{ ""            ,; //-- 34 - HelpEsp1#3
""		,; //--      HelpEsp2#3
""}		,; //--      HelpEsp3#3
{ ""		,; //-- 35 - HelpEng1#3
""		,; //--      HelpEng2#3
""	   } 	,; //--      HelpEng3#3
""               )	//-- 36 - X1_HELP

return
