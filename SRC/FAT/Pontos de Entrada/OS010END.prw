#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} OS010END
Executado apos a inclusao ou alteracao da Tabela de Preco (OMSA010).
Chama a rotina U_XCARGATAB para atualizar a carga da tabela.
@type function
/*/
User Function OS010END()

    // Chama a rotina de carga apos a gravacao da tabela de preco
    U_XCARGATAB()

Return
