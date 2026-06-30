/**************************************************************************************************
* SCRIPT.......: Atualização de Referências em TRIGGERs
*
* AUTOR........: Adriano Dias
* VERSÃO.......: 1.0.0
* DATA.........: 30/06/2026
*
* DESCRIÇÃO....:
* Este script percorre as TRIGGERs existentes no banco de dados, obtém suas definições
* e substitui referências ao banco/esquema de origem por um novo banco/esquema informado
* na variável @varBase. Após a substituição, tenta recriar/alterar as TRIGGERs com a
* nova referência.
*
* OBJETIVO.....:
* Automatizar a atualização das referências utilizadas pelas TRIGGERs durante processos
* de migração, clonagem ou mudança de ambiente.
*
* PARÂMETROS...:
* @varBase (NVARCHAR(255))
*     Nome do banco ou esquema que substituirá a referência existente no código
*     das TRIGGERs.
*
* PRÉ-REQUISITOS:
* - Microsoft SQL Server.
* - Permissão para consultar as views de sistema.
* - Permissão para executar ALTER TRIGGER.
* - Recomenda-se realizar backup antes da execução.
*
* FUNCIONAMENTO:
* 1. Define o novo banco/esquema através da variável @varBase.
* 2. Armazena os nomes e definições das TRIGGERs em uma tabela temporária.
* 3. Percorre cada TRIGGER utilizando um cursor.
* 4. Substitui as referências de "[base1].[dbo].[" por
*    "[<NovoEsquema>].[dbo].[".
* 5. Executa a alteração da TRIGGER utilizando SQL dinâmico.
* 6. Remove os objetos temporários utilizados pelo processo.
*
* OBSERVAÇÕES:
* - O script altera apenas ocorrências encontradas na definição da TRIGGER.
* - Recomenda-se validar o código gerado antes de executá-lo em produção.
* - Testar previamente em ambiente de homologação.
*
* LIMITAÇÕES:
* - A view sys.triggers não possui a coluna "definition". Para obter o código
*   da TRIGGER deve-se utilizar a view sys.sql_modules.
* - O comando ALTER TRIGGER deve ser montado corretamente para evitar erros
*   de sintaxe.
* - O script fixa a tabela "tb_anexo" no comando ALTER TRIGGER, o que pode
*   tornar a recriação incorreta para outras TRIGGERs.
*
* IMPACTO:
* - Modifica a definição das TRIGGERs do banco de dados.
* - Pode causar indisponibilidade caso alguma TRIGGER seja recriada de forma
*   incorreta.
*
* ROLLBACK:
* - Restaurar backup do banco de dados; ou
* - Recriar as TRIGGERs utilizando seus scripts originais.
*
* HISTÓRICO DE VERSÕES:
* -----------------------------------------------------------------------------------------------
* Versão | Data       | Autor           | Descrição
* -----------------------------------------------------------------------------------------------
* 1.0.0  | dd/mm/aaaa | <Nome do Autor> | Criação inicial do script.
* -----------------------------------------------------------------------------------------------
**************************************************************************************************/


-- Defina a variável para o novo esquema
DECLARE @varBase NVARCHAR(255)
SET @varBase = 'NovoEsquema'

-- Crie uma tabela temporária para armazenar informações sobre as TRIGGERs
CREATE TABLE #tempTriggers
(
    TriggerName NVARCHAR(255),
    Definition NVARCHAR(MAX)
)

-- Insira os nomes e definições das TRIGGERs na tabela temporária
INSERT INTO #tempTriggers
SELECT
    name AS TriggerName,
    definition
FROM
    sys.triggers

-- Declare variáveis para percorrer a tabela temporária
DECLARE @triggerName NVARCHAR(255)
DECLARE @triggerDefinition NVARCHAR(MAX)

-- Loop através das TRIGGERs
DECLARE triggerCursor CURSOR FOR
SELECT
    TriggerName,
    Definition
FROM
    #tempTriggers

OPEN triggerCursor

FETCH NEXT FROM triggerCursor INTO @triggerName, @triggerDefinition

WHILE @@FETCH_STATUS = 0
BEGIN
    -- Altere o nome do esquema na definição da TRIGGER
    SET @triggerDefinition = REPLACE(@triggerDefinition, '[base1].[dbo].[', '[' + @varBase + '].[dbo].[')

    -- Atualize a definição da TRIGGER no sistema
    EXEC sp_executesql N'ALTER TRIGGER [' + @triggerName + '] ON [' + @varBase + '].[dbo].[tb_anexo] ' + @triggerDefinition

    FETCH NEXT FROM triggerCursor INTO @triggerName, @triggerDefinition
END

-- Feche e desfaça o cursor
CLOSE triggerCursor
DEALLOCATE triggerCursor

-- Limpeza da tabela temporária
DROP TABLE #tempTriggers
