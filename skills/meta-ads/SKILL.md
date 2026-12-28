---
name: meta-ads
description: Plan and manage Meta (Facebook and Instagram) advertising through Hyper MCP. Use when the user wants to launch campaigns, boost the brand's own Instagram post, run Partnership Ads or branded-content ads, promote creator posts, use Instagram Partnership Ad codes, set up conversion tracking, analyze performance, audit an ad account, or build dashboards. Default to Advantage+ for new campaigns.
requires_toolkits:
  - meta_ads
icon: meta_ads
short_description: Create Meta campaigns and Partnership Ads; audit performance and build dashboards.
---

# Meta Ads

Strategic guide for creating and managing Meta advertising campaigns, Partnership Ads, performance analysis, and dashboards. **Default to Advantage+** unless the user explicitly requests manual control.

**Hyper Ads first for launches.** If `hyper_ads_launches_create` is available in the workspace, use Hyper Ads for launches so templates, naming, and launch rules apply. Hyper Ads cannot launch a carousel made from files; build it here.

## Out of scope — defer to other skills

| Request | Send them to |
| --- | --- |
| Competitor or public ad research (Meta Ads Library) | `meta-ads-library` |
| Ad creative generation (images, copy variants) | `ad-creative-generation` |
| Google Ads campaigns | `google-ads` |
| Pinterest / TikTok / Amazon paid campaigns | `pinterest-ads`, `tiktok-ads`, `amazon-ads` |

## Not available through Hyper

Meta exposes these only in its own surfaces (Ads Manager, Events Manager, or Meta's hosted MCP). Hyper has no tool for them and `meta_ads_request` cannot reach them either: say so, name the surface, and do not guess.

| Request | Where it lives |
| --- | --- |
| Industry or auction benchmarks, anomaly signals, advertiser context, performance trend narratives | Ads Manager account overview |
| Help Center article search | business.facebook.com/business/help |
| Create, edit or delete pixel event rules, or view or edit parameter extractors. Read rules with `meta_ads_pixel_event_rules_list`. | Events Manager |
| Catalog event-source match-rate health and "which source to connect" recommendations (connect, list and disconnect work) | Commerce Manager |
| A/B test eligibility check before creation | Ads Manager Experiments |
| Study results broken down per cell, and creative tests (`SPLIT_TEST_V2`) | Ads Manager Experiments |
| Remove a user from a pixel (assigning works) | Business Settings |

## Requirements

- **Hyper MCP installed and connected.** [https://app.hyperfx.ai/mcp](https://app.hyperfx.ai/mcp)
- **Meta Ads integration connected** (Facebook + Instagram, with at least one ad account and one Page) at [https://app.hyperfx.ai/apps](https://app.hyperfx.ai/apps).
- **Firecrawl toolkit enabled** for site research and screenshot grounding (discovery phase).

If `meta_ads_adaccount_list` is not found, the integration to connect is Meta Ads.

If you suspect a connection issue (missing ad accounts, page publishing failures, or permission errors), call `meta_ads_health_check()` and report the diagnostics before proceeding.

### How to run the tools in this skill

Every tool in this skill is named by its canonical tool name. Run it with the call your surface gives you:

| Surface | Find a tool | Run it |
| --- | --- | --- |
| Hyper chat | Call the tool by its name; `search_tools(queries=["<provider> <action>"])` shows its parameters | `<name>(...)` |
| MCP client (Claude, Cursor, Codex, ChatGPT) | `search("<what you want to do>")`, then `describe("<name>")` | `call_read("<name>", {...})`, `call_write` or `call_destructive`: the one that `describe` names in `call_with` |
| Hyper CLI | `hyperai search "<what you want to do>"`, then `hyperai describe <name in separate words>` | `hyperai call <name in separate words> --json '{...}'` |

If a tool is not found: in Hyper chat, find its toolkit id with `discover_toolkits` and pass it to `enable_toolkit`. On the CLI, first run `hyperai search "<name>" --json` and use the `call_command` of the result whose `tool_name` matches: some tools have another name there. If there is no match, or on an MCP client, tell the user which integration to connect in Hyper.

## Tool names

Use the exact tool name that `search_tools` (Hyper chat) or `search` / `describe` (MCP) returns. Canonical names are `meta_ads_*` (listed below). An older name resolves to its canonical tool through an alias.

| Group | Tools |
| --- | --- |
| Discovery | `connections_info` (Hyper chat), `meta_ads_adaccount_list`, `meta_ads_owned_pages_list`, `meta_ads_pages_search`, `meta_accounts_list`, `meta_ads_instagram_accounts_list` |
| Own Instagram posts (conditional) | `meta_ads_instagram_media_list`, `meta_ads_instagram_post_boost` |
| Health & sync | `meta_ads_health_check`, `meta_ads_health_get` |
| Tracking assets | `meta_ads_ad_pixels_list`, `meta_ads_ad_pixels_get`, `meta_ads_dataset_quality_get`, `meta_ads_dataset_stats_list`, `meta_ads_custom_audiences_list`, `meta_ads_lookalike_audiences_list`, `meta_ads_targeting_search` |
| Step-by-step creation (preferred) | `meta_ads_campaign_create`, `meta_ads_adset_create`, `meta_ads_ad_create`, `meta_ads_ad_images_upload`, `meta_ads_ad_videos_upload`, `meta_ads_creative_create` |
| Read & preview | `meta_ads_campaign_get`, `meta_ads_campaigns_search`, `meta_ads_adset_list`, `meta_ads_ad_sets_list`, `meta_ads_adset_get`, `meta_ads_ad_list`, `meta_ads_list`, `meta_ads_ad_get`, `meta_ads_creative_list`, `meta_ads_creative_get`, `meta_ads_custom_audience_get`, `meta_ads_ad_previews_get` |
| Partnership Ads | `meta_ads_partnership_readiness_check`, `meta_ads_partnership_ad_partners_list`, `meta_ads_partnership_advertisable_content_list`, `meta_ads_partnership_ad_validate`, `meta_ads_partnership_ad_create`, `meta_ads_partnership_existing_post_validate`, `meta_ads_partnership_existing_post_create`, `meta_ads_partnership_video_upload` |
| Managed Page content | `meta_ads_page_posts_list`, `meta_ads_page_post_comments_list` |
| Insights & dashboards | `warehouse_models_describe`, `warehouse_models_query` (governed warehouse, first choice for dashboards), `meta_ads_insights_get`, `meta_ads_ad_list` (live ad fields), `artifacts_templates_list`, `artifacts_templates_get`, `artifacts_create`, `artifacts_update`, `artifacts_display`, `database_tables_list`, `database_tables_describe`, `database_query` |
| Launch & edits | `meta_ads_campaigns_activate`, `meta_ads_campaign_update`, `meta_ads_adset_update`, `meta_ads_ad_update` |
| Automated rules | `meta_ads_adrule_create`, `meta_ads_adrule_list`, `meta_ads_adrule_get`, `meta_ads_adrule_update`, `meta_ads_adrule_delete`, `meta_ads_adrule_history_list` |
| Audiences (write) | `meta_ads_custom_audience_create`, `meta_ads_custom_audience_get`, `meta_ads_custom_audience_update`, `meta_ads_custom_audience_delete`, `meta_ads_custom_audience_users_add`, `meta_ads_custom_audience_users_remove`, `meta_ads_custom_audience_users_replace`, `meta_ads_custom_audience_adsets_list`, `meta_ads_custom_audience_ads_list` |
| Account history & health | `meta_ads_activity_list`, `meta_ads_delivery_issues_list`, `meta_ads_recommendation_list`, `meta_ads_business_recommendation_list`, `meta_ads_recommendation_apply`, `meta_ads_field_context_get` |
| Signals (pixel / dataset) | `meta_ads_dataset_stats_list`, `meta_ads_dataset_quality_get`, `meta_ads_dataset_da_checks_list`, `meta_ads_pixel_event_rules_list`, `meta_ads_dataset_shared_account_list`, `meta_ads_dataset_shared_account_create`, `meta_ads_dataset_shared_account_delete`, `meta_ads_dataset_assigned_user_list`, `meta_ads_dataset_assigned_user_create` |
| Catalog health & feeds | `meta_ads_catalog_health_get`, `meta_ads_catalog_diagnostics_list`, `meta_ads_catalog_data_sources_list`, `meta_ads_catalog_event_stats_list`, `meta_ads_catalog_batch_status_get`, `meta_ads_product_item_list` (with `filter`), `meta_ads_catalog_event_source_list`, `meta_ads_catalog_event_source_create`, `meta_ads_catalog_event_source_delete`, `meta_ads_event_source_catalogs_list`, `meta_ads_product_feed_rule_list`, `meta_ads_product_feed_rule_create`, `meta_ads_product_feed_rule_delete`, `meta_ads_product_feed_upload_list`, `meta_ads_product_feed_upload_create`, `meta_ads_product_feed_upload_errors_list` |
| Experiments | `meta_ads_ad_study_list`, `meta_ads_ad_study_get`, `meta_ads_ad_study_create`, `meta_ads_ad_study_update`, `meta_ads_ad_study_delete`, `meta_ads_ad_account_ad_study_list`, `meta_ads_ad_study_cell_list`, `meta_ads_ad_study_objective_list` |
| Site research | `firecrawl_branding_extract`, `firecrawl_screenshots_create` |

The two own-post tools are conditional. Read their live MCP descriptors before use. If either is absent, explain that the own-post workflow is unavailable in this environment; do not substitute an unrestricted Graph request.

CLI users: translate tool names with the `hyper-cli` skill.

---

## Rules that must never be forgotten

> **BUDGETS IN CENTS**: $20.00 = 2000. $5.50 = 550. $100 = 10000. Never pass dollar amounts directly.

> **NAME THE CURRENCY**: Each amount names its account's currency: `account_currency` on each `meta_ads_insights_get` row, or `currency` from `meta_ads_adaccount_list`. Never add amounts of two currencies.

> **SMALL SAMPLES**: A cost per result from fewer than 10 conversions gets one line that the sample is too small to judge. Do not rank or cut a campaign on that cost alone.

> **DERIVED NUMBERS SHOW THEIR INPUTS**: A total, difference or rate that you compute names the tool values it comes from: "312 carts with no purchase (414 add-to-carts − 102 purchases)".

> **ACTIVATE, DON'T UPDATE**: To take a campaign you just built live, use `meta_ads_campaigns_activate(campaign_id, recursive=True)`: it turns on the campaign and every paused ad set and ad. Never `meta_ads_campaign_update(status="ACTIVE")` for this — that silently leaves ad sets and ads PAUSED so nothing serves.

> **EXISTING CAMPAIGNS: NO `recursive`**: For a campaign that already ran, call `meta_ads_campaigns_activate(campaign_id)` without `recursive`. It turns on the campaign only and reports how many ad sets and ads are still paused. A person can have paused those on purpose, so ask the user before you turn them on. Use `recursive=True` on an existing campaign only when the user asks for everything on.

> **ALWAYS START PAUSED**: Create campaigns with `status="PAUSED"`. Never launch live without user review.

> **PARTNERSHIP ADS USE DEDICATED TOOLS**: Read [references/partnership-ads.md](references/partnership-ads.md). Call `meta_ads_partnership_readiness_check` first and stop if `ready` is false. Existing creator posts and Instagram Partnership Ad codes use `meta_ads_partnership_existing_post_validate` and `meta_ads_partnership_existing_post_create`. Newly uploaded media uses `meta_ads_partnership_ad_validate` and `meta_ads_partnership_ad_create` and requires exactly one `image_hash` or `video_id`. Both create tools make a `PAUSED` ad and need the user's approval first. Never swap the creator publishing identity with the brand sponsor identity.

> **BUILD STEP BY STEP**: Create campaigns with the individual tools — `meta_ads_campaign_create` → `meta_ads_adset_create` → `meta_ads_creative_create` → `meta_ads_ad_create`, capturing each id from the previous response. (The old blueprint tools were removed.) The tools validate requests before sending — campaign objective rules, bid-strategy/bid-amount pairing, billing-event/optimization-goal compatibility, budget coherence — but objective-specific ad-set fields (`optimization_goal`, `promoted_object`) are YOUR responsibility: match them to the campaign objective using the reference file for the campaign type.

> **REGULATED ADVERTISERS NEED `special_ad_categories`**: For gambling, financial, housing, employment, credit, or political advertisers, declare the category on `meta_ads_campaign_create` (e.g. `special_ad_categories=["ONLINE_GAMBLING_AND_GAMING"]`). For HOUSING, EMPLOYMENT, FINANCIAL_PRODUCTS_SERVICES or ISSUES_ELECTIONS_POLITICS, also set `special_ad_category_country` (e.g. `["US"]`).

> **FIXED RUN WINDOWS GO ON THE AD SET**: When the user gives a run duration or dates ("run it for 7 days", "through end of month"), set `start_time` AND `end_time` (ISO 8601) on `meta_ads_adset_create`. A daily-budget ad set with no `end_time` runs continuously until manually paused — the requested window is silently lost.

> **PIXEL EVENT COUNTS COME FROM THE DATASET**: For how many events a pixel received (Purchase volume, a drop week over week), call `meta_ads_dataset_stats_list`. Send the pixel id as `dataset_id`, with `start_time` and `end_time`. Make one call per period. For Event Match Quality, call `meta_ads_dataset_quality_get` with the pixel id as `dataset_id`. `meta_ads_insights_get` counts only the conversions that Meta attributes to ads, not every event the pixel received.

> **GROUND COPY IN THE DESTINATION PAGE (RESEARCH FIRST)**: When the brief centers on a URL ("build a campaign for https://..."), fetch that page FIRST (`web_pages_fetch`) — before discovery and before writing any copy — and ground ad copy in what the page actually says (product name, value props, offer). Never invent copy for a page you have not read; even when the user supplies exact copy or headlines, fetch the page to verify the destination matches the offer.

> **EU-TARGETED AD SETS NEED DSA FIELDS**: If an ad set targets the EU, set `dsa_beneficiary` and `dsa_payor` on `meta_ads_adset_create` (who benefits from / pays for the ad) — required under the EU Digital Services Act, or delivery is restricted.

> **UTMs ON EVERY DESTINATION AD (`url_tags`)**: Set `url_tags` (UTM params, e.g. `utm_source=meta&utm_medium=paid&utm_campaign=...`) on every creative that drives to a destination — downstream measurement (e.g. AppsFlyer + a data warehouse) stitches on these, so an ad without UTMs is effectively unmeasurable. Use the advertiser's canonical template; if you don't have one, ask rather than ship untracked.

See [references/constraints.md](references/constraints.md) for the full constraint set.

---

## Core process

Every task follows this sequence. Do not skip steps.

1. **Identify the goal** — creation, analysis, or both?
2. **Check the routing table** before calling any tools
3. **Make a written plan** — state campaign type, budget in cents, optimization goal, and sequence of steps; for Partnership Ads also state source type, creator, sponsor, ad account, ad set, and destination; show it before acting
4. **Execute step by step** by the campaign file, whose rules list the constraints of its type. Read a section of [references/constraints.md](references/constraints.md) only when a step names it
5. **Show ad previews** before activation
6. **Activate only when the user approves** using `meta_ads_campaigns_activate(campaign_id, recursive=True)` for the campaign you just built

**Automated / scheduled runs:** If there is no user present to interact with (e.g. a scheduled task), skip steps 3 and 6, and read only the campaign file of the routing row: the task's instructions are its plan. Do not write a plan and wait for confirmation — proceed directly. Do not activate unless activation was explicitly included in the task instructions.

---

## Routing table

| The user wants to… | Read these files first |
|---|---|
| Create a sales / conversion campaign | Plan: [references/discovery.md](references/discovery.md). Build, after the user approves the plan: [references/campaigns/sales.md](references/campaigns/sales.md) |
| Create a leads campaign | Plan: [references/discovery.md](references/discovery.md). Build, after the user approves the plan: [references/campaigns/leads.md](references/campaigns/leads.md) |
| Create a traffic campaign | Plan: [references/discovery.md](references/discovery.md). Build, after the user approves the plan: [references/campaigns/traffic.md](references/campaigns/traffic.md) |
| Create an awareness or engagement campaign | Plan: [references/discovery.md](references/discovery.md). Build, after the user approves the plan: [references/campaigns/awareness-engagement.md](references/campaigns/awareness-engagement.md) |
| Create an app promotion campaign | Plan: [references/discovery.md](references/discovery.md). Build, after the user approves the plan: [references/campaigns/app-promotion.md](references/campaigns/app-promotion.md) |
| Create a campaign (any objective) | Plan: [references/discovery.md](references/discovery.md). Build, after the user approves the plan: the matching `references/campaigns/*.md` above |
| List the brand's Instagram posts or boost one into an existing ad set | [references/instagram-post-boost.md](references/instagram-post-boost.md) |
| Discover authorized partners or eligible partner content | [references/partnership-ads.md](references/partnership-ads.md) |
| Validate or create a Partnership Ad from an existing post or ad code | [references/partnership-ads.md](references/partnership-ads.md) |
| Validate or create a new Partnership Ad from uploaded media | [references/partnership-ads.md](references/partnership-ads.md) |
| Read managed Facebook Page posts or comments | [references/partnership-ads.md](references/partnership-ads.md#managed-page-content) |
| Analyze performance / query insights | [references/analytics.md](references/analytics.md) |
| Audit an account / find optimization opportunities | [references/account-audit.md](references/account-audit.md) |
| Set up automated rules (auto-pause, budget guards, alerts) | [references/automated-rules.md](references/automated-rules.md) |
| Create or fill a custom audience, exclude recent buyers, see what uses an audience | [references/audiences.md](references/audiences.md) |
| Who changed what, what blocks delivery, what Meta recommends, which fields a tool accepts | [references/account-health.md](references/account-health.md) |
| Pixel event volume, Event Match Quality, pixel sharing, catalog issues, feed rules and re-fetches | [references/signals-and-catalog-health.md](references/signals-and-catalog-health.md) |
| Set up an A/B test or a conversion lift study, read its results | [references/experiments.md](references/experiments.md) |
| Build a Meta dashboard or creative report Artifact | [references/dashboards.md](references/dashboards.md) (governed warehouse first, live Meta reads for fields it lacks; a creatives ask shows creative media, and a 6-month window uses `last_days: 183` or `time_range`, never a `last_6_months` preset) |
| Analyze performance, then create a campaign | [references/analytics.md](references/analytics.md) → [references/discovery.md](references/discovery.md) → relevant campaign file |
| Build a funnel / multiple campaigns at once (TOF/MOF/BOF) | [references/multi-campaign-funnel.md](references/multi-campaign-funnel.md) → [references/discovery.md](references/discovery.md) → per-tier campaign files |
| Objective not yet known | [references/discovery.md](references/discovery.md) — discovery clarifies the goal |

---

## Worked examples

- Full sales campaign (ecommerce, Advantage+, step-by-step): [references/examples/sales-ecommerce.md](references/examples/sales-ecommerce.md)
- Full leads campaign (B2B SaaS, website pixel, step-by-step): [references/examples/leads-form.md](references/examples/leads-form.md)
