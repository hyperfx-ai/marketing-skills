---
name: hyper-ads-reporting
description: Read ad accounts, campaigns, ad sets, ads and performance across Meta, Google, TikTok, Snapchat, Reddit, X and other connected ad platforms with the Hyper Ads tools. Use when the user asks how their ads are doing, wants spend, CPA, ROAS or CTR by campaign or day, wants top or worst ads, wants to see what is live, or asks for an account overview, a timeline or the change history.
requires_toolkits:
  - ads_ops
icon: ads_ops
short_description: Read accounts, structure and performance across every connected ad platform.
---

# Hyper Ads: accounts and reporting

Read-only work on connected ad accounts. Nothing in this skill changes an account.

One set of tools covers every platform. Each call takes `platform` (for example `meta`, `google`, `tiktok`, `snapchat`, `reddit`, `x`; the tool's `platform` list shows every platform the server has) and `account_id`. A platform that has no connection in the workspace answers with a clear "no connection" error. Tell the user to connect it in Hyper.

## Requirements

- **Hyper MCP connected** — [https://app.hyperfx.ai/mcp](https://app.hyperfx.ai/mcp), or the Hyper Ads plugin.
- At least one ad account connected in the user's Hyper workspace.
- The tool definitions on the server are the source of truth for argument names. When a skill and a tool definition disagree, follow the tool definition.

## Out of scope

| Request | Use |
| --- | --- |
| Change a budget, bid or status, or delete something | [`hyper-ads-changes`](../hyper-ads-changes) |
| Build a new campaign, ad set or ad | [`hyper-ads-build`](../hyper-ads-build) |
| Audiences, targeting, lead forms | [`hyper-ads-audiences`](../hyper-ads-audiences) |
| Your own uploaded results, cost per lead, ROAS and profit | [`hyper-ads-results`](../hyper-ads-results) |
| Competitor ads in the Meta Ad Library | The `meta_ad_library_*` tools, or the [`meta-ads-library`](../meta-ads-library) skill where it is installed |

## Tool surface

| Tool | What it returns |
| --- | --- |
| `connections_list`, `connections_use` | The workspace's connections; pick one when a platform has several |
| `ads_accounts_list` | Accounts on a platform, with name, currency and time zone |
| `ads_tree_get` | Campaigns with their ad sets and ads, one page at a time |
| `ads_campaigns_list`, `ads_ad_sets_list`, `ads_list` | One level, filtered by status or parent |
| `ads_ad_get`, `ads_ad_review_get`, `ads_ad_set_targeting_get` | One ad, its review state, one ad set's targeting |
| `ads_account_live_entities_get` | What is set to run now |
| `ads_insights_query` | Metrics for every object at a `level`, or for chosen `object_ids`, with `breakdowns` and `daily` rows |
| `ads_campaign_analytics_get`, `ads_analytics_get` | One campaign, one ad |
| `ads_timeline_get` | A daily series for one campaign, ad set or ad |
| `ads_by_performance_list` | Objects ranked by one metric |
| `ads_creatives_list` | Creatives and media in the account |
| `ads_activity_log_get`, `ads_changes_list`, `ads_change_get` | Platform history, and the writes made through Hyper |
| `ads_alerts_list`, `ads_labels_list` | Platform alerts and labels, where the platform has them |
| `result_read`, `tool_job_read` | The next page of a large result, the result of a call that ran in the background |

## Workflow

### 1. Find the account

1. Call `ads_accounts_list` for the platform. Note each account's **currency** and **time zone**. Objects often return `currency: null`, so the account's currency is the one to show.
2. If the user names a business, match it to an account name. If two match, ask.
3. On Google, a manager account (MCC) holds no campaigns. Pick a client account under it.

### 2. Read the structure

- Start with `ads_tree_get` and a small `limit` (at most 25 campaigns a page). Follow `next_cursor` only when the user needs more.
- Filter with `statuses: ["ACTIVE"]` or `["PAUSED"]`. Hyper uses these two words on every platform, including Google (where the platform says `ENABLED`).
- A status is the object's **own** status. An `ACTIVE` ad under a `PAUSED` campaign does not deliver. Before you say "this is live", check the parents, or use `ads_account_live_entities_get`.
- An object whose `end_time` is in the past still reads `ACTIVE` but does not deliver. Check `end_time` too.
- A `start_time` of `1969-12-31` (or `1970-01-01`) means no start time is set.

### 3. Read performance

1. Pick the window. Give `since` and `until` as dates (the default is the last 7 days). `since` must not be after `until`.
2. For a whole account, call `ads_insights_query` with a `level` (`campaign`, `ad_set` or `ad`). For named objects, pass their ids in `object_ids`. Set `daily: true` for one row per day. Without ids, some platforms return every campaign, including ones with zero spend, so filter out zero rows before you show them.
3. Metric names:
   - Every platform reads `spend`, `impressions`, `clicks`, `ctr` (a percent), `cpc` and `cpm`.
   - Google and TikTok also read `conversions` and `cpa`.
   - Meta also reads `reach` and `frequency`. Meta has no single conversions metric (it counts per action type), so it refuses `conversions` and `cpa`.
   - Other names go to the platform as they are. When a call refuses a metric, the error lists the names it takes: retry with those.
4. Money in results is in the account currency. Budgets and bids on objects are in **cents** (minor units).
5. `ads_by_performance_list` returns ids and the metric only. Read names with `ads_list` or `ads_campaigns_list` before you show the ranking.
6. A rank by a cost metric (CPC, CPA) puts tiny-spend objects first. Set a minimum spend or impressions before you call something "best".

### 4. Explain what changed

- `ads_changes_list` shows the writes made through Hyper, with who asked and the before/after values. `ads_change_get` reads one.
- `ads_activity_log_get` shows the platform's own history where the platform has one (Meta does; TikTok does not).

## Large and slow results

- A large result comes back in pages. The first page carries a continuation: read the rest with `result_read`.
- A call that takes longer than about 30 seconds goes on as a background job. Read its result with `tool_job_read` and the job id it returned. Do not call the tool again.

## Platform notes

| Platform | Note |
| --- | --- |
| Meta | Audience sizes of `-1` mean unknown, and `1000` can be a lower bound. Alerts list old disapprovals too; check the date. |
| Google | Labels and targeting search answer "not supported". Pick a client account, not the manager. |
| TikTok | No activity log or alerts. A list without `object_ids` can return many zero rows. |
| Snapchat | No live delivery under a paused campaign, even if ad squads read `ACTIVE`. |
| X | Ad names can be empty. Objects carry a currency. |

## Report shape

Lead with the answer to the question. Then a small table: object name, spend, the metric the user asked for, and the change against the previous period when you have it. Name the window, the account and the currency. Say when the data is partial (a page limit, a refused metric, a platform that does not report something).
