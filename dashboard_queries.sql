-- Example queries for the Metabase dashboard described in the assignment.
-- All run against event_cloud_analytics.analytics_events in ClickHouse.
-- Verified against seeded sample data — see README's "Verifying the
-- dashboard queries" section for how to reproduce.

-- Top viewed pages
SELECT page, count() AS views
FROM event_cloud_analytics.analytics_events
WHERE event_type = 'page_viewed'
GROUP BY page
ORDER BY views DESC;

-- Average session duration (sum of time_on_page per session, averaged)
SELECT avg(session_duration) AS avg_session_duration_seconds
FROM (
    SELECT session_id, sum(duration_seconds) AS session_duration
    FROM event_cloud_analytics.analytics_events
    WHERE event_type = 'time_on_page'
    GROUP BY session_id
);

-- Most clicked buttons
SELECT button, count() AS clicks
FROM event_cloud_analytics.analytics_events
WHERE event_type = 'button_click'
GROUP BY button
ORDER BY clicks DESC;

-- Scroll depth (average and distribution per page)
SELECT
    page,
    avg(scroll_percent) AS avg_scroll_percent,
    quantile(0.5)(scroll_percent) AS median_scroll_percent
FROM event_cloud_analytics.analytics_events
WHERE event_type = 'scroll_depth'
GROUP BY page
ORDER BY avg_scroll_percent DESC;

-- Registration funnel: attempted vs success vs failure
SELECT status, count() AS n
FROM event_cloud_analytics.analytics_events
WHERE event_type = 'registration_attempt'
GROUP BY status;

-- Differentiator: does seeing "Almost full" correlate with registering?
-- Sessions that saw a low-seats badge vs. sessions that then attempted
-- to register for that same event.
SELECT
    countIf(event_type = 'low_seats_exposure') AS scarcity_views,
    countIf(event_type = 'registration_attempt' AND status = 'success') AS successful_registrations
FROM event_cloud_analytics.analytics_events
WHERE event_id = 1;

-- Note: "Registrations per day" pulls from the Registration Service's MySQL
-- table (registrations.registered_at), not ClickHouse — Metabase can query
-- both data sources and combine them on one dashboard.
