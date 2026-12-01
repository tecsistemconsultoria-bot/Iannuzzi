#Include 'Protheus.ch'
#Include 'Parmtype.ch'

/***********************************************************************
Autor: Vinicius N. de Oliveira
Data: 21/03/2023
Consultoria: TecSistem Soluções em Sistemas de Informação
Uso: Iannuzzi
Tipo: Atualizações
Rotina: Financeiro
Função: xNossNum
Info: Calcula o "Nosso Número" do banco Sicoob
************************************************************************/
User Function xNossoNum()

	Local cAgencia  := AllTrim(SE1->E1_AGEDEP)
	Local cCodCli   := PadL("5747201",10,'0') 
	Local cIDCNAB   := Right(RTrim(SE1->E1_IDCNAB),7) /*Right(RTrim(SE1->E1_NUMBCO),7)*/ 
	Local cNosNum   := ""
	Local cDVNumBCo := ""
	Local cTemp     := ""
	Local cConstant := "319731973197319731973" //Constante fornecida pelo SICOOB "3197"
	Local nX        := 0
	Local nResult   := 0
	Local nRestOper := 0
	Local nDgtA     := 0
	Local nDgtB     := 0
	
	cTemp := cAgencia + cCodCli + cIDCNAB
	
	For nX := 1 To 21 Step 1
	
		nDgtA := Val(SubStr(cTemp,nX,1)) //Pega um digito do nosso número
		nDgtB := Val(SubStr(cConstant,nX,1)) //Pega um digito da constante repetida

		nResult += 	nDgtA * nDgtB
	
	Next nX 
	
	nRestOper := Mod(nResult,11)
	
	If nRestOper == 0 .Or. nRestOper == 1
		cDVNumBCo := "0"
	Else 	
		cDVNumBCo := Str(11 - nRestOper,1) //Digito verificador do número do banco
	Endif 
	
	cNosNum := cIDCNAB + cDVNumBCo
	
	//Grava o dígito verificador do nosso número
	RecLock("SE1",.F.)
	SE1->E1_XDVBOL := cDvNumBco
	SE1->(MsUnlock())	
	// ----

Return(cNosNum) 
