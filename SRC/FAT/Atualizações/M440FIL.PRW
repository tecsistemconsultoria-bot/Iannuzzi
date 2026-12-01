#Include "RWMake.ch"

User Function M440FIL()  

	Local cRet    := ''
	Local cId     := RetCodUsr()
	local cNome   := UsrRetName(RetCodUsr())
	Local cNFull  := substr(UsrFullName(RetCodUsr()),1,15)
	Local cData   := dtoc(Date())  
	Local cFiltro := " dtoc(C5_EMISSAO) == dtoc(Date())" 

	if alltrim(cNome) <> 'Administrador' .and. alltrim(cNFull) <> 'KAYNAN' .and. alltrim(cNFull) <> 'ANNIE' .and. alltrim(cNFull) <> 'DARLENE' 
	   set filter to &(cFiltro)
	endif

Return nil     
