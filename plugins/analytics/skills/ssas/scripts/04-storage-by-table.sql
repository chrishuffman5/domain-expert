-- Purpose:        Row counts per table/partition and segment sizes per column in a Tabular model to find bloat and skew
-- Applies to:     SSAS Tabular 2016+ (compatibility 1200+); also Azure AS and Power BI via XMLA
-- Read-only:      yes
-- Inputs:         connect with the target model set as the current database (SSMS: pick it in the database dropdown)
-- How to run:     SSMS MDX query window or DAX Studio against the target database; run ONE statement at a time (highlight it)
-- Interpretation: DIMENSION_NAME = table. Statement 1 has row counts only (this rowset has no size column).
--                 RIVIOLATION_COUNT > 0 indicates referential integrity violations (blank row hits) worth fixing in the
--                 source. Statement 2 lists segment data bytes (USED_SIZE); sum per table client-side (DMVs have no
--                 GROUP BY). It excludes dictionaries (DISCOVER_STORAGE_TABLE_COLUMNS.DICTIONARY_SIZE).
-- Next step:      03-object-memory.sql for instance-wide view; VertiPaq Analyzer for per-column compression detail

-- Statement 1: rows per table
SELECT
    DIMENSION_NAME,
    TABLE_ID,
    TABLE_PARTITIONS_COUNT,
    ROWS_COUNT,
    RIVIOLATION_COUNT
FROM $SYSTEM.DISCOVER_STORAGE_TABLES
ORDER BY ROWS_COUNT DESC

-- Statement 2: segment sizes, largest first
SELECT
    DIMENSION_NAME,
    TABLE_ID,
    COLUMN_ID,
    USED_SIZE
FROM $SYSTEM.DISCOVER_STORAGE_TABLE_COLUMN_SEGMENTS
ORDER BY USED_SIZE DESC
