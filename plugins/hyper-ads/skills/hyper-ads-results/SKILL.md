---
name: hyper-ads-results
description: Track first-party results and profit against ad spend with the Hyper Ads tools — upload leads, qualified leads, sales and revenue per campaign and day, set which conversion events count, add custom metrics, set margin, and read cost per lead, ROAS, profit and POAS. Use when the user wants to bring in CRM or backend results, see real cost per sale or profit by campaign, or define a custom result metric.
requires_toolkits:
  - ads_ops
icon: ads_ops
short_description: Upload your own results and read cost per result, ROAS and profit by campaign.
---

# Hyper Ads: results and profit

Ad platforms count conversions their own way. These tools let the workspace store its own numbers (from a CRM, a store or a backend) per campaign and day. Hyper then joins them to spend and computes cost per result, ROAS and profit.

The settings belong to the whole workspace. A change affects every report that reads them, so change them only on the user's request.

## Requirements

- **Hyper MCP connected** — [https://app.hyperfx.ai/mcp](https://app.hyperfx.ai/mcp), or the Hyper Ads plugin.
- The ad accounts connected in the user's Hyper workspace.
- The tool definitions on the server are the source of truth for argument names.

## Out of scope

| Request | Use |
| --- | --- |
| Platform-reported spend, clicks and conversions | [`hyper-ads-reporting`](../hyper-ads-reporting) |
| Change a budget because of these results | [`hyper-ads-changes`](../hyper-ads-changes) |

## Tool surface

| Tool | What it does | Writes |
| --- | --- | --- |
| `ads_campaign_results_list` | Campaigns with uploaded results in `from_date`..`to_date`, summed, with profit and formula metrics. Filter by `campaign_ids`; page with `cursor` | No |
| `ads_campaign_results_totals_get` | One total for the workspace, or for the named `ad_account_ids` | No |
| `ads_campaign_result_metrics_list` | Every metric: built-in, custom, and formulas | No |
| `ads_campaign_result_events_get` | The conversion event names that count as results | No |
| `ads_campaign_result_profit_get` | The margin and cost per order that profit uses | No |
| `ads_campaign_results_upload` | Store rows of results, up to 1,000 a call | Yes |
| `ads_campaign_results_upload_get` | Rows matched and rows refused for one upload, with the reason | No |
| `ads_campaign_result_events_set` | Set the counted event names; `null` restores the default | Yes |
| `ads_campaign_result_metric_set` | Add or rename a custom metric, with an optional formula | Yes |
| `ads_campaign_result_profit_set` | Set margin and cost per order; a `null` margin turns profit off | Yes |

Every write needs a yes from the user first. The server does not ask.

## Built-in metrics

| Key | Unit | Formula |
| --- | --- | --- |
| `leads`, `qualified_leads`, `sales` | count | stored |
| `revenue` | money | stored (upload it as `revenue_cents`) |
| `cost_per_lead` | money | `spend / leads` |
| `cost_per_qualified_lead` | money | `spend / qualified_leads` |
| `cost_per_sale` | money | `spend / sales` |
| `roas` | ratio | `revenue / spend` |

When profit is set, reads also return `profit_cents`, `poas` and `profit_after_ads_cents`. When it is not set, those fields are `null`. A formula with nothing to divide by is also `null`, not zero.

The default counted events are `Purchase`, `Lead` and `QualifiedLead`.

## Workflow: read results

1. `ads_campaign_result_profit_get` and `ads_campaign_result_metrics_list`, so you know which numbers can exist.
2. `ads_campaign_results_list` for the date range. Use `ads_campaign_results_totals_get` for one number.
3. Say where each number comes from: uploaded results are the workspace's own counts, and spend comes from the platform.
4. A campaign with no uploaded rows does not appear. An empty list means nothing was uploaded, not zero results.

## Workflow: upload results

1. Get the rows from the user: one row per campaign per day. Each row needs `date`, `platform`, `ad_account_id` and `campaign_id`, plus any of `leads`, `qualified_leads`, `sales`, `revenue_cents`, `margin_percent`, `cost_per_order_cents` and `custom_metrics`.
2. Check the ids with `ads_campaigns_list` (see [`hyper-ads-reporting`](../hyper-ads-reporting)). Money is in cents.
3. Show the user the row count, date range and totals. Ask for a yes.
4. `ads_campaign_results_upload`. A day sent again replaces the stored day, so a corrected file can be sent again safely.
5. `ads_campaign_results_upload_get` with the returned upload id. Report rows matched, and every refused row with its reason.

## Workflow: profit

1. Ask the user for the margin they keep on revenue (percent) and any fixed cost per order (in their currency).
2. Show the values, then `ads_campaign_result_profit_set` with `margin_percent` and `cost_per_order_cents` after a yes.
3. Upload rows can also carry their own `margin_percent` and `cost_per_order_cents`.

## Workflow: custom metrics

- A stored metric: `ads_campaign_result_metric_set` with a `key` (lowercase, starts with a letter), a `label` and a `unit` (`count`, `money`, `percent` or `ratio`). Then send values in `custom_metrics` on upload.
- A computed metric: add a `formula` with `+ - * /` and parentheses over metric keys and `spend`, for example `spend / demo_calls`.
- Run `ads_campaign_result_metrics_list` after a change to check it.
