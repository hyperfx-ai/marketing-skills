---
name: hyper-ads-build
description: Build new campaigns, ad sets (ad groups, ad squads, line items) and ads on Meta, TikTok, Snapchat, Reddit, X, Google and other connected platforms with the Hyper Ads tools, always paused until the user turns them on. Use when the user wants to create or launch a campaign, add an ad set or ad group, add an ad from an image, video or existing post, upload creative, or boost an organic post.
requires_toolkits:
  - ads_ops
icon: ads_ops
short_description: Build campaigns, ad sets and ads, paused, with per-platform rules.
---

# Hyper Ads: build campaigns, ad sets and ads

Create new ad objects through Hyper's guarded change ledger. Everything starts **PAUSED**. Nothing spends until the user turns it on.

The three levels have one name in Hyper and other names on the platforms:

| Hyper | Meta | Google | TikTok | Snapchat | Reddit | X |
| --- | --- | --- | --- | --- | --- | --- |
| campaign | campaign | campaign | campaign | campaign | campaign | campaign |
| ad set | ad set | ad group | ad group | ad squad | ad group | line item |
| ad | ad | ad | ad | ad | ad | promoted post |

## Requirements

- **Hyper MCP connected** — [https://app.hyperfx.ai/mcp](https://app.hyperfx.ai/mcp), or the Hyper Ads plugin.
- The ad account connected in the user's Hyper workspace, with permission to edit it.
- The tool definitions on the server are the source of truth for argument names.

## Rules

1. **Create paused.** Leave `status` at its default (`PAUSED`). Turn things on only on the user's clear yes, with [`hyper-ads-changes`](../hyper-ads-changes).
2. **Check first.** Call each create with `dry_run: true`, then send it. A dry run returns the change with `status: "previewed"` and stores nothing. Some platform rules only show on the real call, so read the real response too. Pass an `idempotency_key` on the real call so a retry cannot make a second object.
3. **Money is in cents** (minor units of the account currency): `daily_budget_cents`, `lifetime_budget_cents`, `bid_cents`.
4. **Ask for what you cannot look up.** No tool lists Facebook Pages, TikTok identities or Snapchat profiles. Ask the user for the Page or identity id when an ad needs one.
5. **Platform-only settings** go in `platform_fields_json` (a JSON object). Budgets, bids, statuses and spend caps never go there: the tool refuses them and wants the typed fields.
6. **A create cannot be undone.** To remove a test object, delete it.

## Out of scope

| Request | Use |
| --- | --- |
| Change budget, bid or status of an existing object | [`hyper-ads-changes`](../hyper-ads-changes) |
| Create an audience or lead form | [`hyper-ads-audiences`](../hyper-ads-audiences) |
| Read performance | [`hyper-ads-reporting`](../hyper-ads-reporting) |

## Tool surface

| Tool | Creates |
| --- | --- |
| `ads_accounts_list` | (read) The account, its currency and time zone |
| `ads_campaign_create` | A campaign, with `objective` and an optional budget |
| `ads_ad_set_create` | An ad set under `campaign_id`, with `targeting`, `optimization_goal`, `billing_event`, budget, bid, schedule |
| `ads_standalone_ad_create` | An ad under `ad_set_id`, from a `creative` |
| `ads_creative_upload_create` | An upload slot (`upload_url`, `upload_id`) for an image or video file |
| `ads_creatives_list` | (read) Creatives already in the workspace, with their `creative_id` |
| `ads_targeting_search` | (read) Interest, location and other targeting ids |
| `ads_reach_estimate` | (read) Audience size for a targeting before you build |
| `ads_post_boost` | A campaign, ad set and ad that promote an organic post — **turns on at once** |
| `tool_job_read` | The result of a create that ran as a background job |

## Workflow

### 1. Plan with the user

Confirm the account, the objective, the budget (daily or lifetime, at which level), the schedule, the audience, and the creative. Read [`references/platform-rules.md`](references/platform-rules.md) for the platform before you build: each platform requires different fields.

### 2. Campaign

`ads_campaign_create` with `platform`, `account_id`, `name`, `objective`, and a budget if the budget sits on the campaign. The response holds a change with `status: "applied"` and the new object id in `created_id`. Keep it.

### 3. Ad set

`ads_ad_set_create` with `campaign_id`, `name`, budget and bid as the platform needs, `start_time` (give a time zone offset; Hyper converts it), and `targeting`:

- `countries`: ISO codes, for example `["US"]`. Hyper maps them to platform location ids.
- `age_min`, `age_max`, `genders`, `languages`.
- `interests`: ids from `ads_targeting_search`.
- `include_audience_ids`, `exclude_audience_ids`.
- `platform_spec_json`: the platform's own targeting object, for settings with no typed field (for example TikTok placements).

### 4. Creative and ad

Pick one source for the ad's `creative`:

| Source | Fields |
| --- | --- |
| An existing post | `post_id` (Reddit, X, and Meta or TikTok posts) |
| A creative in the workspace | `creative_id` from `ads_creatives_list` |
| A new file | `ads_creative_upload_create` with `filename`, `content_type`, `size_bytes`; send the file to `upload_url` with the given `method` and `headers`; then pass `upload_id`. Meta and TikTok take `upload_id`; other platforms refuse it. |
| A public URL | `image_url` or `video_url` |

Add `headline`, `primary_text`, `description`, `call_to_action`, `link_url`, and `page_id` (Page or identity) as the platform needs.

Then `ads_standalone_ad_create` with `ad_set_id` and `creative`. A slow create (video processing) goes on as a background job: read it with `tool_job_read`.

### 5. Hand over

List what was made, with ids and names, all paused. Ask whether to turn it on. Use [`hyper-ads-changes`](../hyper-ads-changes) for that step.

## Boosting a post

`ads_post_boost` makes a campaign, an ad set and an ad around an organic post and **turns them on at once**, so it starts to spend. Always call it with `dry_run: true` first, show the user the preview and the budget, and send it only on their clear yes.
