# Search Terms Waste

Search terms report showing query-level cost, clicks, conversions, and
conversion value.

## When to use

- "What search terms are getting spend?"
- "Which search terms converted?"
- "Show search terms by campaign/ad group."
- Before discussing negatives, inspect the actual search-term evidence.

## Inputs

- `customer_id` (required).
- `date_range` (default: `LAST_30_DAYS`).
- Optional: `campaign_ids` to scope.
- Threshold: cost-without-conversion floor (default: $10 / 10_000_000
  micros over the window).

For an ad-hoc report, use the typed tools:

- `google_ads_search_terms_get(customer_id, date_range, campaign_ids)`:
  one row per search term, ad group and matched keyword, sorted by cost.
  `status` is Google's value: `ADDED` is already a keyword, `EXCLUDED`
  is already a negative, `NONE` is neither.
- `google_ads_search_term_proposals_get(customer_id, date_range,
  campaign_ids, min_conversions_for_keyword, min_cost_micros_for_negative,
  never_add_terms, conversion_name_contains)`: keyword and negative
  proposals from `NONE` terms. Each proposal is one term in one ad group
  with its complete totals. It changes nothing. Defaults: 2 conversions
  for a keyword; 0 conversions and 50,000,000 micros cost for a negative.
- When `row_limit_reached` is true, narrow the dates or the campaigns.

How to use the proposals:

- `conversions` counts every event that the campaign bids on. For one
  event, such as the first purchase, pass `conversion_name_contains`:
  texts of the conversion action names, in any case. Then
  `matched_conversions` decides a keyword, and also protects a term from
  the negatives. Without it, `matched_conversions` is null and
  `conversions` decides.
- `matched_conversions` is the count of the one source that counted the
  most, so an event that two sources report counts once. It is a lower
  bound when app and web events are separate people.
- A text that is in no conversion action name of the account is refused.
  Read the names first: `SELECT conversion_action.name FROM
  conversion_action` through `google_ads_gaql_query`.
- A term that converts in any Search campaign in these dates is never a
  negative, also when that campaign is outside `campaign_ids`.
- A term that contains one of `never_add_terms` (any case) is never a
  keyword proposal. It can still be a negative proposal.
- When `row_limit_reached` is true and a list is empty, the list is
  withheld. Do not report it as "no proposals". Use fewer days, or a
  longer `conversion_name_contains` text. Fewer campaigns do not help:
  the reads that protect a term cover every Search campaign.
- Show each proposal with its clicks, cost and conversions. Add a keyword
  only when the user asks.

If these tools are not found, or for a refreshable dashboard, use the
GAQL below through `google_ads_gaql_query`.

## GAQL

```sql
SELECT
  search_term_view.search_term,
  search_term_view.status,
  campaign.name,
  ad_group.name,
  metrics.cost_micros,
  metrics.clicks,
  metrics.conversions,
  metrics.conversions_value
FROM search_term_view
WHERE segments.date BETWEEN '{start}' AND '{end}'
```

## Before proposing negatives

Read the negatives the account already has. Run each query through `google_ads_gaql_query`. Do this also for the negatives from `google_ads_search_term_proposals_get`: that tool removes each term that converts, but it does not read negative keyword lists.

```sql
SELECT shared_set.id, shared_set.name, shared_set.type, shared_criterion.keyword.text, shared_criterion.keyword.match_type
FROM shared_criterion
WHERE shared_set.type IN ('NEGATIVE_KEYWORDS', 'ACCOUNT_LEVEL_NEGATIVE_KEYWORDS')
```

```sql
SELECT campaign.name, shared_set.name
FROM campaign_shared_set
WHERE shared_set.type = 'NEGATIVE_KEYWORDS' AND campaign_shared_set.status = 'ENABLED'
```

```sql
SELECT campaign.name, campaign_criterion.keyword.text, campaign_criterion.keyword.match_type
FROM campaign_criterion
WHERE campaign_criterion.negative = TRUE AND campaign_criterion.type = 'KEYWORD'
```

- Propose a negative only for a term that no list and no campaign negative holds.
- When a list holds the term but the campaign does not use the list, propose attaching the list.
- Name the lists you read in the answer.

## How to interpret

- Highest spend with zero conversions over a meaningful window = top
  candidates for negatives.
- Off-intent terms (job seekers when you sell software, "free" when you
  sell paid, competitor names you don't want to bid on) deserve
  campaign- or account-level negatives, not ad-group-level.
- A single ad group surfacing many wasteful themes signals a structural
  problem; pair with [campaign-structure.md](campaign-structure.md).

## Building a dashboard from this report

```python
result = data_apps_build(
    name="Search Terms Waste",
    tool_data_sources={
        "raw": {
            "tool_name": "google_ads_gaql_query",
            "tool_args": {
                "customer_id": "123-456-7890",
                "query": (
                    "SELECT search_term_view.search_term, search_term_view.status, "
                    "campaign.name, ad_group.name, "
                    "metrics.cost_micros, metrics.clicks, "
                    "metrics.conversions, metrics.conversions_value "
                    "FROM search_term_view "
                    "WHERE segments.date DURING LAST_30_DAYS "
                    "AND metrics.cost_micros > 0 "
                    "ORDER BY metrics.cost_micros DESC LIMIT 10000"
                ),
            },
            "cache_table": "gads_search_terms_1234567890",
            "mode": "replace",
            "rows_path": "results",
        },
    },
    sql_data_sources={
        "top_waste": {
            "shape": "rows",
            "sql": (
                "SELECT search_term_view_search_term AS term, "
                "campaign_name AS campaign, "
                "SUM(metrics_cost_micros::numeric) / 1e6 AS spend, "
                "SUM(metrics_clicks::numeric) AS clicks, "
                "COUNT(*) OVER () AS flagged_terms, "
                "'$' || to_char(SUM(SUM(metrics_cost_micros::numeric)) OVER () / 1e6, 'FM999,999,990.00') AS flagged_spend "
                "FROM gads_search_terms_1234567890 "
                "GROUP BY 1, 2 "
                "HAVING SUM(metrics_conversions::numeric) = 0 "
                "AND SUM(metrics_cost_micros::numeric) > 10000000 "
                "ORDER BY spend DESC LIMIT 50"
            ),
        },
    },
    template_html="""
<div class="grid gap-3" style="grid-template-columns:repeat(auto-fit,minmax(160px,1fr));">
  <div class="card" data-size="sm"><section>
    <p class="text-xs text-muted-foreground">Flagged terms</p>
    <p class="text-2xl font-semibold tabular-nums">{{ top_waste[0].flagged_terms if top_waste else 0 }}</p>
  </section></div>
  <div class="card" data-size="sm"><section>
    <p class="text-xs text-muted-foreground">Flagged spend</p>
    <p class="text-2xl font-semibold tabular-nums">{{ top_waste[0].flagged_spend if top_waste else "$0.00" }}</p>
  </section></div>
</div>
<div class="card mt-4">
  <header><h2>Waste candidates</h2><p>The 50 costliest terms with over $10 and no conversion, last 30 days</p></header>
  <section><div class="table-container"><table class="table">
    <thead><tr><th>Search term</th><th>Campaign</th><th>Spend</th><th>Clicks</th></tr></thead>
    <tbody>
    {% for row in top_waste %}
      <tr><td class="break-words">{{ row.term }}</td><td class="break-words">{{ row.campaign }}</td>
        <td class="tabular-nums">${{ "%.2f"|format(row.spend) }}</td>
        <td class="tabular-nums">{{ "%.0f"|format(row.clicks) }}</td></tr>
    {% endfor %}
    </tbody>
  </table></div></section>
</div>
""",
)
```

`data_apps_refresh(data_app_id=...)` runs the GAQL again and re-renders
the app; the window stays the last 30 days.

## Variants

- Group by theme (regex patterns over `search_term`) to surface
  thematic waste rather than per-query waste.
- Add `metrics.average_cpc` to spot expensive-per-click terms even
  when total spend is small.
