/*
####################
Obter detalhes dos índices de uma tabela específica
Descrição:
Este script retorna informações sobre os índices de uma tabela específica no banco de dados. Ele inclui o nome da tabela, o nome do índice, o tipo de índice (como Clustered, Nonclustered), se o índice é chave primária ou único, e as colunas que fazem parte de cada índice.

Como executar:
Substitua o nome da tabela no filtro WHERE t.name = 'tb_ato' pela tabela desejada.
Execute o script em sua instância do SQL Server.

Resultado Esperado:
Você verá uma lista das tabelas, índices e colunas associadas, incluindo informações sobre se o índice é primário ou único.
O script ordenará os resultados por nome da tabela, nome do índice e ordem das colunas.

Como atuar com as respostas:
Use essa consulta para verificar quais índices estão presentes em uma tabela e como as colunas estão distribuídas entre os índices.
Essa informação é útil para entender a estrutura do banco e planejar otimizações ou manutenção de índices.
####################
*/

SELECT 
    t.name AS TableName,
    i.name AS IndexName,
    i.type_desc AS IndexType,
    i.is_primary_key AS IsPrimaryKey,
    i.is_unique AS IsUnique,
    c.name AS ColumnName
FROM 
    sys.indexes i
JOIN 
    sys.tables t ON i.object_id = t.object_id
JOIN 
    sys.index_columns ic ON i.object_id = ic.object_id AND i.index_id = ic.index_id
JOIN 
    sys.columns c ON ic.object_id = c.object_id AND ic.column_id = c.column_id
WHERE 
    t.name = 'tb_ato' -- Substitua pelo nome da tabela que você deseja verificar
    AND i.type_desc <> 'HEAP' -- Filtra apenas índices, excluindo heaps (que são tabelas sem índice)
ORDER BY 
    t.name, i.name, ic.key_ordinal, c.name;
	
/*
####################
Atualizar estatísticas e reconstruir índices
Descrição:
Este script atualiza as estatísticas e reconstrói todos os índices das tabelas tb_ato e tb_MATERIA. A atualização de estatísticas ajuda o otimizador de consultas a fazer escolhas mais eficientes, e a reconstrução de índices melhora o desempenho de consultas e reduz a fragmentação dos índices.

Como executar:
Execute este script diretamente no SQL Server.
Não é necessário modificar, a menos que o nome das tabelas deva ser alterado.

Resultado Esperado:
O SQL Server atualizará as estatísticas e reconstruirá os índices das tabelas mencionadas.
Não haverá um retorno direto de resultados, mas você pode verificar o status da operação no SQL Server Management Studio (SSMS).

Como atuar com as respostas:
Esse script deve ser executado periodicamente ou após grandes mudanças nos dados, como inserções massivas ou exclusões.
Após a execução, a performance do banco de dados pode melhorar, pois a reconstrução de índices reduz a fragmentação.
####################
*/	

UPDATE STATISTICS dbo.TB_ATO;
ALTER INDEX ALL ON dbo.tb_ato REBUILD;
UPDATE STATISTICS dbo.tb_MATERIA;
ALTER INDEX ALL ON dbo.tb_MATERIA REBUILD;

/*	
####################
Identificar índices duplicados
Descrição:
Esse script ajuda a identificar índices duplicados em uma tabela específica, neste caso, a tabela tb_ato. Ele verifica os índices existentes e concatena as colunas que pertencem a cada índice. Se houver índices com as mesmas colunas, eles serão considerados duplicados.

Como executar:
O nome da tabela já está especificado como tb_ato, mas você pode ajustar o filtro t.name LIKE 'tb_ato' para outra tabela, se necessário.
Execute o script.

Resultado Esperado:
O script retornará uma lista de índices duplicados, mostrando o nome da tabela, a lista de colunas e o número de vezes que o índice foi duplicado.
O retorno incluirá apenas índices com a mesma combinação de colunas.

Como atuar com as respostas:
Se o script retornar índices duplicados, você pode considerar remover ou combinar esses índices para otimizar o banco de dados.
Duplicatas de índice podem afetar negativamente a performance, pois o SQL Server pode ter que gerenciar índices desnecessários.
####################
*/	

WITH IndexColumns AS (
    SELECT 
        t.name AS TableName,
        i.name AS IndexName,
        STRING_AGG(c.name, ',') AS ColumnList -- Concatena as colunas do índice
    FROM 
        sys.indexes i
    INNER JOIN 
        sys.tables t ON i.object_id = t.object_id
    INNER JOIN 
        sys.index_columns ic ON i.object_id = ic.object_id AND i.index_id = ic.index_id
    INNER JOIN 
        sys.columns c ON ic.object_id = c.object_id AND ic.column_id = c.column_id
    WHERE 
        i.type_desc <> 'HEAP'  -- Exclui índices de heap
        AND t.is_ms_shipped = 0  -- Exclui tabelas de sistema
		AND t.name LIKE 'tb_ato'
    GROUP BY 
        t.name, i.name
)
SELECT 
    TableName, 
    ColumnList,
    COUNT(*) AS DuplicateCount
FROM 
    IndexColumns
GROUP BY 
    TableName, ColumnList
HAVING 
    COUNT(*) > 1 -- Apenas índices duplicados
ORDER BY 
    TableName, ColumnList;
	
	

/*	
####################
Mostrar o plano de execução de uma consulta
Descrição:
Este script permite que você veja o plano de execução de uma consulta. Isso ajuda a entender como o SQL Server executa uma consulta, mostrando as etapas do processamento e como os índices são utilizados.

Como executar:
Coloque a consulta que você deseja analisar onde está indicado -- Sua consulta aqui.
Execute o script. O SQL Server retornará o plano de execução detalhado.

Resultado Esperado:
O plano de execução será exibido, mostrando cada passo da execução da consulta e o custo estimado de cada operação.

Como atuar com as respostas:
Analise o plano de execução para identificar possíveis gargalos de desempenho, como operações de leitura de disco (table scans) que podem ser otimizadas.
A partir do plano, você pode identificar se há índices ausentes ou se algum índice existente está sendo subutilizado.
####################
*/	

SET SHOWPLAN_ALL ON;
-- Sua consulta aqui
SET SHOWPLAN_ALL OFF;


/*	
####################
Verificar fragmentação dos índices
Descrição:
Esse script exibe informações sobre a fragmentação de índices no banco de dados, identificando índices com mais de 20% de fragmentação (ajustável). Se um índice tiver fragmentação significativa, ele pode ser reconstruído para melhorar o desempenho.

Como executar:
Execute o script diretamente.
Para índices com fragmentação superior a 20%, o script sugerirá que eles sejam reconstruídos (como mostrado no exemplo).

Resultado Esperado:
A consulta retornará uma lista dos índices que têm fragmentação superior ao valor configurado (20% por padrão).
Caso haja índices fragmentados, o script fornecerá as informações necessárias para reconstruí-los.

Como atuar com as respostas:
Se um índice estiver fragmentado, você pode optar por reconstruí-lo, o que melhorará o desempenho das consultas que utilizam esse índice.
O comando ALTER INDEX ... REBUILD deve ser usado para reconstruir os índices mencionados na consulta.
####################
*/	


SELECT 
    index_id, 
    name AS index_name, 
    avg_fragmentation_in_percent
FROM sys.dm_db_index_physical_stats (NULL, NULL, NULL, NULL, 'DETAILED')
WHERE database_id = DB_ID() AND avg_fragmentation_in_percent > 20; -- Ajuste o valor conforme necessário

-- Para reconstruir um índice
ALTER INDEX IX_tb_ato_co_materia ON dbo.tb_ato REBUILD;

/*
####################
Listar índices e colunas de todas as tabelas (exceto sistema)
Descrição:
Este script exibe os índices e as colunas que os compõem para todas as tabelas do banco de dados (exceto as de sistema), com detalhes sobre a ordem das colunas nos índices.

Como executar:
Execute o script diretamente. Caso deseje buscar outra tabela, altere o filtro t.name LIKE 'tb_ato' para a tabela desejada.
O script retorna uma lista de índices, incluindo o nome da tabela, o nome do índice, o tipo de índice, o nome da coluna e a ordem da coluna no índice.

Resultado Esperado:
A consulta retornará uma lista de tabelas, índices e as colunas associadas, incluindo a ordem das colunas em cada índice.
O resultado será útil para entender como os índices são compostos e como as colunas estão ordenadas dentro deles.

Como atuar com as respostas:
Use esses dados para revisar a estrutura dos índices e garantir que as colunas estejam organizadas de maneira eficiente.
A ordem das colunas nos índices é crucial para o desempenho das consultas, especialmente em consultas com filtros compostos.

####################
*/	


SELECT 
    t.name AS TableName,
    i.name AS IndexName,
    i.type_desc AS IndexType,
    c.name AS ColumnName,
    ic.key_ordinal AS ColumnOrder
FROM 
    sys.indexes i
INNER JOIN 
    sys.tables t ON i.object_id = t.object_id
INNER JOIN 
    sys.index_columns ic ON i.object_id = ic.object_id AND i.index_id = ic.index_id
INNER JOIN 
    sys.columns c ON ic.object_id = c.object_id AND ic.column_id = c.column_id
WHERE 
    i.type_desc <> 'HEAP'  -- Exclui índices de heap (sem índice)
    AND t.is_ms_shipped = 0  -- Exclui tabelas de sistema
ORDER BY 
    t.name, i.name, ic.key_ordinal;
