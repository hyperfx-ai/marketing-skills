# Meta Ads: Dashboard Building

When the user asks for a Meta dashboard or performance report interface, follow the workflow below.

---

## Workflow

### 1. Pick the source

Every figure on a dashboard comes from a dataset the server runs for each viewer. Pick the source in this order:

1. **Governed warehouse first.** When `warehouse_models_query` is among your tools, read the synced Meta data through it. Call `warehouse_models_describe(view_name=...)` for the exact measures and dimensions, then build each dataset on one of these views:

   | View | Use it for |
   |---|---|
   | `paid_media_overview` | Account and channel KPIs, daily spend trend, spend by channel. |
   | `campaign_performance` | Campaign table, campaign spend rises and falls. |
   | `creative_performance` | Ad and creative ranking with CMS `cover_url`, spend, CTR, CPC, `platform_purchases`, `platform_cpa`. |
   | `meta_conversion_windows` | Meta actions per campaign under the 1-day click, 7-day click and 1-day view windows. |

   A warehouse dataset runs under each viewer's workspace grants and needs no personal Meta connection, so it is the one source that works for every viewer and on a shared link.
2. **Live Meta reads for fields the warehouse does not hold yet.** `creative_performance` has no `inline_link_clicks`, `inline_link_click_ctr`, add-to-cart count or `preview_shareable_link`. Read those with `meta_ads_ad_list` (nested `insights`) or `meta_ads_insights_get` at `level="ad"`. Each viewer runs a live dataset with their own Meta connection.
3. **Neither is available:** tell the user, and answer in chat with the reads you have. Create nothing.

Never fall back to a static `/files/*.json` dump, a `calc_sql` of literal `VALUES` rows, or a raw HTML blob of numbers. Each one freezes the figures, cannot refresh, and puts private rows into the page.

Run each source once with the dashboard's own arguments before you create anything: confirm it returns rows and read the currency. When it returns no rows, tell the user and create nothing.

### 2. Create the dashboard

A dashboard is an Artifact: body HTML made of `<hyper-*>` blocks plus declarative `datasets` that the server runs read-only. The HTML holds no numbers.

1. Call `artifacts_templates_list`, and `artifacts_templates_get` for the blueprint that fits: `paid_media_warehouse_demo` for a cross-channel warehouse view (listed only when `warehouse_models_query` is on), `ads_overview` for an account view, `creative_leaderboard` for ranked ads with media, `table_report` for rows, `tabbed_report` for several sections.
2. Call `artifacts_create` with `template_name` or your own body, and the `datasets`. Name a tool in a dataset only when it is among your tools. A tool you do not have, such as a guessed `meta_ads_ads_list`, is refused. Invalid HTML or specs are refused and nothing is saved; fix every returned issue. Never create a scratch or test dashboard.
3. Call `artifacts_display`. Change it later with `artifacts_update`, and re-run the data with `artifacts_refresh`.

### 3. Freshness

The warehouse syncs today's numbers about every 15 minutes and the daily report tables once a day. A live Meta dataset calls the Meta API with each private viewer's own connection; `max_age_minutes` caches its rows per viewer. The host header shows freshness once, so add no timestamps to blocks.

### 4. Creatives asks need creative media

When the ask names creatives ("top creatives", "best ads", "creative performance"), the dashboard shows each creative's image or video cover. A table of ad names without media does not answer it.

1. Read `creative_performance` with `cover_url` in `dimensions` and show it in a `<hyper-creative-grid>` (or start from the `creative_leaderboard` blueprint).
2. When the warehouse has no rows for the window, or `warehouse_models_query` is not among your tools, read covers live: `meta_ads_ad_list` returns only `creative{id}` unless you ask for the media, so pass `fields="id,name,effective_status,creative{id,thumbnail_url,image_url}"` (and nested `insights` for the metrics, see Live ad-level fields). Map `cover` from `creative.thumbnail_url` and show it in `<hyper-creative-grid>` or `<hyper-table image="cover">`.
3. When neither read returns media, say so on the artifact in a `<hyper-note>` and in chat. Never say "no thumbnails came back" when no media field was requested.

### 5. Long windows such as 6 months

- Warehouse: give the window as `{"last_days": 183}` (or a `days` parameter). It rolls forward each day.
- Live Meta: `date_preset` takes only the presets in [analytics.md](analytics.md#valid-date-presets): `today`, `yesterday`, `last_3d`, `last_7d`, `last_14d`, `last_28d`, `last_30d`, `last_90d`, `last_week_mon_sun`, `last_week_sun_sat`, `last_month`, `last_quarter`, `last_year`, `this_week_mon_today`, `this_week_sun_today`, `this_month`, `this_quarter`, `this_year`, `maximum`, `data_maximum`. There is no `last_6_months` or `last_180d`. For 6 months pass `time_range: {"since": "YYYY-MM-DD", "until": "YYYY-MM-DD"}` instead, and never send both.
- A fixed `time_range` never rolls. Show its dates on the artifact (a heading or `<hyper-note>` such as "1 Sep 2025 to 31 May 2026"), and when you fall back to an earlier window because the asked one has no delivery, title the artifact with the window it shows, not the one asked for.

---

## Governed warehouse pattern

Give every warehouse dataset the window as `last_days`: the last N whole days ending yesterday (UTC). Pass `having: [{"measure": "spend", "operator": "gt", "value": 0}]` on every spend KPI, trend, breakdown and ranking dataset. Without it, a dormant account in a second currency adds a zero-spend row to every group: the spend KPI reads a dash and the daily line drops to 0 on alternate points.

```python
DAYS = {"days": {"label": "Days", "allowed": ["7", "14", "30", "90"], "default": "30"}}
SPENT = [{"measure": "spend", "operator": "gt", "value": 0}]
META = [{"dimension": "channel", "operator": "eq", "values": ["meta"]}]

def warehouse(view, measures, **args):
    return {
        "source": {
            "kind": "tool",
            "tool": "warehouse_models_query",
            "args": {
                "view": view,
                "measures": measures,
                "time_dimension": {"field": "date", "date_range": {"last_days": "{{days}}"}},
                **args,
            },
        },
        "loader": {"format": "json", "rows_path": "rows"},
        "params": DAYS,
    }

datasets = {
    "summary": {
        **warehouse("paid_media_overview", ["spend", "impressions", "clicks", "ctr"],
                    filters=META,
                    having=SPENT),
        "loader": {"format": "json", "rows_path": "totals"},
        "columns": {"spend": "currency", "impressions": "compact_count", "clicks": "compact_count", "ctr": "percent_unit"},
    },
    "creatives": {
        **warehouse("creative_performance", ["spend", "ctr", "platform_purchases", "platform_cpa"],
                    dimensions=["creative_name", "cover_url", "channel"],
                    filters=META,
                    having=SPENT, order=[{"field": "spend", "direction": "desc"}], limit=24),
        "calc_sql": (
            "SELECT creative_name, cover_url AS cover, channel AS platform, spend, ctr, "
            "COALESCE(platform_purchases, 0) AS purchases, platform_cpa AS cpa FROM data"
        ),
        "columns": {"creative_name": "text", "cover": "text", "platform": "text", "spend": "currency",
                    "ctr": "percent_unit", "purchases": "count", "cpa": "currency"},
    },
}
```

`DAYS`, `SPENT`, `META` and `warehouse(...)` are shorthands; expand them in the call. Take the exact measure, dimension and segment names from `warehouse_models_describe`, not from memory.

- `date` is the view's time dimension, not a member of `dimensions`: `"dimensions": ["account_id", "date"]` is refused with `unknown dimension 'date'`. For a series, set the grain on the time dimension instead: `"time_dimension": {"field": "date", "granularity": "month", "date_range": {"last_days": 183}}` (`granularity` is `day`, `week`, `month` or `quarter`). Each row then carries the bucket in its `date` column, ready for `x="date"` on a chart.

- Every `platform_*` measure (`platform_purchases`, `platform_cpa`, `platform_conversions`) needs the single-channel filter `{"dimension": "channel", "operator": "eq", "values": ["meta"]}`. Grouping by `channel` alone is refused.

- A warehouse ratio such as `ctr` is a fraction: format it as `percent_unit`, not `percent`.
- `platform_*` event counts are null for an account day that holds only intraday rows. Read them with the `daily_reports_only` segment when the window ends today, and say which days that leaves out.
- `COALESCE` a count to 0 so an ad with no purchases shows `0`, not a dash. Leave a cost such as CPA null when its denominator is 0.
- Use `cover_url` from `creative_performance` as the grid cover. It is workspace CMS media, so it loads on private and public views without a `csp.resource_domains` entry.
- One source per dataset: a dataset cannot join a warehouse view to a live Meta read. Put live-only fields in their own dataset and block.

---

## Live Meta pattern

Use this pattern when `warehouse_models_query` is not among your tools, or for account-level live reads. Each private viewer runs it with their own Meta connection.

```python
PERIOD = {
    "period": {
        "kind": "single",
        "label": "Period",
        "allowed": ["last_7d", "last_14d", "last_30d", "last_90d"],
        "options": [
            {"id": "last_7d", "label": "Last 7 days"},
            {"id": "last_14d", "label": "Last 14 days"},
            {"id": "last_30d", "label": "Last 30 days"},
            {"id": "last_90d", "label": "Last 90 days"},
        ],
        "default": "last_30d",
    }
}

def insights(**args):
    return {
        "kind": "tool",
        "tool": "meta_ads_insights_get",
        "args": {
            "object_id": "act_123456789",
            "object_type": "account",
            "date_preset": "{{period}}",
            "include_video_metrics": False,
            **args,
        },
    }

artifacts_create(
    type="dashboard",
    name="Meta Ads Performance",
    html="""
<main class="@container flex flex-col gap-2.5">
  <hyper-filter-bar params="period"></hyper-filter-bar>
  <hyper-kpis source="summary"
    values="spend:Spend:currency,impressions:Impressions:count,clicks:Clicks:count,ctr:CTR:percent"></hyper-kpis>
  <div class="grid grid-cols-1 gap-2.5 @3xl:grid-cols-2">
    <hyper-chart span="full" kind="line" source="daily" x="day" series="spend:Spend" format="currency" range-param="period" title="Spend"></hyper-chart>
    <hyper-chart kind="bar" source="top_campaigns" x="campaign" series="spend:Spend" format="currency" title="Spend by campaign"></hyper-chart>
    <hyper-chart kind="donut" source="by_platform" x="platform" series="spend:Spend" format="currency" title="Spend by platform"></hyper-chart>
  </div>
  <hyper-table source="campaigns" sort="spend:desc" page-size="20" title="Campaigns"
    columns="campaign:Campaign:text,spend:Spend:cents,impressions:Impressions:count,clicks:Clicks:count,ctr:CTR:percent,cpc:CPC:cents"></hyper-table>
</main>
""",
    datasets={
        "summary": {
            "source": insights(),
            "loader": {
                "rows_path": "detailed_insights",
                "map": {
                    "spend": {"from": "spend", "cast": "number"},
                    "impressions": {"from": "impressions", "cast": "number"},
                    "clicks": {"from": "clicks", "cast": "number"},
                },
            },
            "calc_sql": (
                "SELECT SUM(spend) AS spend, SUM(impressions) AS impressions, SUM(clicks) AS clicks, "
                "100.0 * SUM(clicks) / NULLIF(SUM(impressions), 0) AS ctr FROM data"
            ),
            "columns": {"spend": "currency", "impressions": "count", "clicks": "count", "ctr": "percent"},
            "params": PERIOD,
            "max_age_minutes": 30,
        },
        "daily": {
            "source": insights(time_increment="1"),
            "loader": {
                "rows_path": "detailed_insights",
                "map": {"day": "date_start", "spend": {"from": "spend", "cast": "number"}},
            },
            "columns": {"day": "date", "spend": "currency"},
            "params": PERIOD,
            "max_age_minutes": 30,
        },
        "top_campaigns": {
            "source": insights(level="campaign"),
            "loader": {
                "rows_path": "detailed_insights",
                "map": {"campaign": "campaign_name", "spend": {"from": "spend", "cast": "number"}},
            },
            "calc_sql": "SELECT campaign, SUM(spend) AS spend FROM data GROUP BY campaign ORDER BY spend DESC LIMIT 10",
            "columns": {"campaign": "text", "spend": "currency"},
            "params": PERIOD,
            "max_age_minutes": 30,
        },
        "by_platform": {
            "source": insights(breakdowns=["publisher_platform"]),
            "loader": {
                "rows_path": "detailed_insights",
                "map": {"platform": "publisher_platform", "spend": {"from": "spend", "cast": "number"}},
            },
            "columns": {"platform": "text", "spend": "currency"},
            "params": PERIOD,
            "max_age_minutes": 30,
        },
        "campaigns": {
            "source": insights(level="campaign"),
            "loader": {
                "rows_path": "detailed_insights",
                "map": {
                    "campaign": "campaign_name",
                    "spend": {"from": "spend", "cast": "number"},
                    "impressions": {"from": "impressions", "cast": "number"},
                    "clicks": {"from": "clicks", "cast": "number"},
                },
            },
            "calc_sql": (
                "SELECT campaign, spend, impressions, clicks, "
                "100.0 * clicks / NULLIF(impressions, 0) AS ctr, "
                "spend / NULLIF(clicks, 0) AS cpc FROM data ORDER BY spend DESC"
            ),
            "columns": {
                "campaign": "text", "spend": "cents", "impressions": "count",
                "clicks": "count", "ctr": "percent", "cpc": "cents",
            },
            "params": PERIOD,
            "max_age_minutes": 30,
        },
    },
)
```

`PERIOD` and `insights(...)` are shorthands; expand them in the call.

Data rules:

- Meta returns metrics as strings. Cast each one to `number` in the loader `map`. Amounts are already in currency units; apply no scale.
- `allowed` holds only presets from "Valid date presets" in [analytics.md](analytics.md). For reach breakdowns, use recent presets such as `last_30d` or `this_year`. Exclude `maximum`, `data_maximum` and `last_year`. Explicit ranges must start within the last 13 months. Declare the parameter on every dataset the filter should change.
- `calc_sql` is one read-only SQLite SELECT over the table `data`. It reads one dataset and takes no parameters. Empty inputs can yield no rows or a row with blank totals. Guard ratios with `NULLIF(x, 0)`; a missing value shows as a dash.
- Conversions are inside the `actions` list, one entry per `action_type`. Map `"actions": {"from": "actions"}` and sum one type in `calc_sql`: `(SELECT SUM(CAST(a.value ->> '$.value' AS REAL)) FROM json_each(data.actions) AS a WHERE a.value ->> '$.action_type' = '<action_type>')`. Always use `->>`, which returns unquoted text; `->` returns quoted JSON text, so `'"purchase"'` never equals `'purchase'` and every purchase, CPA and add-to-cart figure comes out null with no error. Read the real `action_type` values from your first call (`purchase` or `offsite_conversion.fb_pixel_purchase`, `add_to_cart` or `offsite_conversion.fb_pixel_add_to_cart`), and name the one you used in a `<hyper-note>`.
- Always declare `columns`. Only those columns leave the server, so a public snapshot carries no account ID or other raw field you did not choose.
- The currency formats write `$`. For an account in another currency use the `decimal` format and put the currency code in each label. Never add amounts of two currencies.
- For ranked ads with media, read `creative_performance` from the warehouse, or `meta_ads_ad_list` below for live-only fields, and show them in a `<hyper-creative-grid>` (see Creative grids). A `creatives` source reads the workspace's ad creatives and carries no performance metrics.

Layout rules:

- Keep the order of the example: filter bar, KPIs (four columns by default), one two-column grid with the full-width trend first, then tables. A single-series `kind="bar"` draws a ranked bar list.
- Body fragment only: no document wrapper, component classes such as `.card`, literal colors, external scripts or template loops. Colors come from theme tokens.
- Inline figures use `<hyper-value>`, methodology uses `<hyper-note>`, a missing source uses `<hyper-empty>`. For in-page tabs use `<hyper-tabs>` and copy its markup from `artifacts_templates_get("tabbed_report")`.

Never put Meta API credentials in a dataset or in HTML.

Keep custom dashboards focused on the user's question. Do not add extra panels or metrics unless asked.

Do not mention internal dashboard implementation details to the user unless they explicitly ask.

### Live ad-level fields

Read live-only fields (`inline_link_clicks`, `inline_link_click_ctr`, add-to-cart actions, `preview_shareable_link`) with `meta_ads_ad_list` and nested insights. Take the argument names from the tool's descriptor; this is the shape that validates:

```json
{
  "source": {
    "kind": "tool",
    "tool": "meta_ads_ad_list",
    "args": {
      "ad_account_id": "123456789",
      "fields": "id,name,campaign{name},creative{thumbnail_url},preview_shareable_link,insights.date_preset({{period}}){spend,impressions,inline_link_clicks,actions}",
      "limit": 500
    }
  },
  "loader": {
    "format": "json",
    "rows_path": "data",
    "map": {
      "name": {"from": "name"},
      "campaign": {"from": "campaign.name"},
      "cover": {"from": "creative.thumbnail_url"},
      "preview_url": {"from": "preview_shareable_link"},
      "spend": {"from": "insights.data.0.spend", "cast": "number"},
      "impressions": {"from": "insights.data.0.impressions", "cast": "number"},
      "link_clicks": {"from": "insights.data.0.inline_link_clicks", "cast": "number"},
      "actions": {"from": "insights.data.0.actions"}
    }
  },
  "calc_sql": "SELECT name, campaign, cover, preview_url, spend, 100.0 * link_clicks / NULLIF(impressions, 0) AS link_ctr, COALESCE((SELECT SUM(CAST(a.value ->> '$.value' AS REAL)) FROM json_each(data.actions) AS a WHERE a.value ->> '$.action_type' = 'purchase'), 0) AS purchases, spend / NULLIF((SELECT SUM(CAST(a.value ->> '$.value' AS REAL)) FROM json_each(data.actions) AS a WHERE a.value ->> '$.action_type' = 'purchase'), 0) AS cpa FROM data WHERE spend > 0",
  "columns": {"name": "text", "campaign": "text", "cover": "image", "preview_url": "url", "spend": "currency", "link_ctr": "percent", "purchases": "count", "cpa": "currency"},
  "params": {"period": {"label": "Period", "allowed": ["last_7d", "last_30d", "last_90d"], "default": "last_30d"}},
  "max_age_minutes": 60
}
```

- The real tool is `meta_ads_ad_list` (singular `ad`). There is no `meta_ads_ads_list`.
- Use `meta_ads_insights_get(level="ad")` instead when you need only metrics and no ad fields.
- A Meta `thumbnail_url` is a signed `fbcdn` URL that expires. It shows for private viewers, but a public link drops external image origins (see Sharing), so prefer the warehouse `cover_url` for a grid that will be shared.

### Creative grids

`<hyper-creative-grid>` reads `name` (or `creative_name`), `cover` (or `thumbnail_url` / `image_url`), `video_url`, `platform` and `format` from each row. Write `metrics` as JSON so a cost can carry `lowerIsBetter: true`. A grid tints each metric green when it beats the grid's middle value, and without the flag it tints the highest CPA green:

```html
<hyper-creative-grid source="top_ads" sort="cpa:asc" limit="12"
  metrics='[{"key": "spend", "label": "Spend", "format": "currency"}, {"key": "link_ctr", "label": "Link CTR", "format": "percent"}, {"key": "cpa", "label": "Cost per purchase", "format": "currency", "lowerIsBetter": true}]'></hyper-creative-grid>
```

- Set `lowerIsBetter: true` on every cost: CPA, cost per purchase, cost per add to cart, CPC, CPM.
- Set `limit` (12 to 15). The panel beside the chat is about 480 px wide and shows two cards per row, so an unlimited grid still grows into a long page. Put the full list in a `<hyper-table image="cover">` under the grid.
- Meta feed creatives are square (`1:1`) or `4:5`. Set `ratio` on `<hyper-creative-grid>` (`ratio="1:1"`, `ratio="4:5"`, or `ratio="auto"` to show each whole) so square art is not cropped into tall tiles.
- Use the `url` column format for `preview_url` to render a clickable link showing the shortened host and path.

## Sharing

A new dashboard is private. Share or publish with `artifacts_share` only when the user asks, and tell them what audience and data will become visible first. Published views serve only the declared `columns` for allowed filter values and never grant direct access to the underlying Meta connection.

**Never set `csp.resource_domains` on a dashboard that will be published or shared.** A published artifact that declares `csp.resource_domains` (or `connect_domains`) is refused at publish, and a published page, or one holding a shared dataset, drops both keys when it is served. External images such as Meta `fbcdn` thumbnails then fail to load. For any published or shared view, show workspace CMS media (`cover_url` from `creative_performance`, or creatives saved to the workspace) or leave the cover out. Never add an external origin to make a public grid load.

---

## Ad preview handling

After campaign creation, call `meta_ads_ad_previews_get(creative_ids=["<creative_id>"])`. Section 13 of [constraints.md](constraints.md) says where the creative id comes from.

- Never paste or render iframe/html preview snippets directly in chat.
- Summarize which preview formats succeeded or failed.
- Direct the user to the UI artifact to view previews.
