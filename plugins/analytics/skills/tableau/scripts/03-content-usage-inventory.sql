-- Purpose:        Rank workbooks by view usage among users active in the last 90 days and flag dormant content
-- Applies to:     Tableau Server (self-hosted) - PostgreSQL repository "workgroup", readonly user
-- Read-only:      yes
-- Inputs:         connect: psql -h __TABLEAU_HOST__ -p 8060 -U readonly workgroup
-- How to run:     any PostgreSQL client against the repository
-- Interpretation: _views_stats holds one cumulative counter (nviews) and last_view_time per user and view, so
--                 cumulative_views is all-time (not 90-day) traffic from users seen in the last 90 days.
--                 Workbooks in result set 2 (no view in 90 days) are archive candidates. Check owners and embedded/API
--                 access before removing; extract-refresh schedules on dormant workbooks are waste - stop those first.
-- Next step:      Disable refresh schedules on dormant workbooks, then archive; re-run quarterly

-- Result set 1: most-viewed workbooks among those active in the last 90 days
SELECT
    w.name                        AS workbook,
    w.project_name                AS project,
    SUM(vs.nviews)                AS cumulative_views,
    COUNT(DISTINCT vs.users_id)   AS distinct_users_90d
FROM _views_stats vs
JOIN _workbooks w ON w.id = vs.views_workbook_id
WHERE vs.last_view_time >= NOW() - INTERVAL '90 days'
GROUP BY w.id, w.name, w.project_name
ORDER BY cumulative_views DESC
LIMIT 25;

-- Result set 2: workbooks with no views in 90 days
SELECT w.name AS workbook, w.project_name AS project, w.created_at, w.updated_at
FROM _workbooks w
WHERE NOT EXISTS (
    SELECT 1
    FROM _views_stats vs
    WHERE vs.views_workbook_id = w.id
      AND vs.last_view_time >= NOW() - INTERVAL '90 days'
)
ORDER BY w.updated_at;
