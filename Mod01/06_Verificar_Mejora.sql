-- Ejecutar después de repetir 02 y 04 con los índices ya creados.
USE DiagnosticLab;
GO
IF DB_NAME() <> N'DiagnosticLab' OR NOT EXISTS (
    SELECT 1 FROM sys.extended_properties
    WHERE class = 0 AND name = N'SQLTuningLab'
      AND CONVERT(nvarchar(40), value) = N'65318A-Lab01'
)
    THROW 51001, N'Esta base no está identificada como 65318A-Lab01.', 1;

SET NOCOUNT ON;

SELECT i.name AS index_name,
       COALESCE(u.user_seeks, 0) AS user_seeks,
       COALESCE(u.user_scans, 0) AS user_scans,
       COALESCE(u.user_lookups, 0) AS user_lookups,
       u.last_user_seek
FROM sys.indexes AS i
LEFT JOIN sys.dm_db_index_usage_stats AS u
    ON u.database_id = DB_ID()
   AND u.object_id = i.object_id
   AND u.index_id = i.index_id
WHERE i.object_id = OBJECT_ID(N'dbo.SalesTransactions')
  AND i.index_id > 0
ORDER BY i.index_id;

PRINT N'Causa investigada: tres consultas selectivas sobre un heap sin índices.';
PRINT N'Intervención: tres índices de cobertura según los predicados de cada consulta.';
PRINT N'Evidencia: compare lecturas lógicas de STATISTICS IO, los planes reales y los planes en Query Store.';
PRINT N'Confirme el uso de los índices y documente las lecturas antes y después.';
