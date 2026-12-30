# Pinterest Ads: Campaign Creation

Read [discovery.md](discovery.md) first — the account audit and strategy confirmation must be complete.

## Phase 3: Campaign Structure

### Pinterest campaign hierarchy

```
Ad Account
└── Campaign (objective, budget for CBO)
    └── Ad Group (targeting, bidding, schedule)
        └── Ad (creative Pin + tracking)
```

### Campaign objectives

| Objective | Use case |
| --- | --- |
| `AWARENESS` | Brand visibility, impressions |
| `CONSIDERATION` | Traffic, engagement, product catalog |
| `VIDEO_COMPLETION` | Completed video views |
| `SALES` | Purchases and add-to-carts, product catalog |
| `LEADS` | Signups and leads |

**Legacy objectives.** Pinterest replaces `WEB_CONVERSION` and `CATALOG_SALES` with `SALES` and `LEADS` ([migration guide][migration]):

- Pinterest accepts new `WEB_CONVERSION` and `CATALOG_SALES` campaigns only until February 1, 2027.
- You can still update and run campaigns that were created before that date. Pinterest plans to archive them on April 30, 2027.
- Use them only when the user asks for them. The ad group rules for them are below.

### What the campaign promotes

`intended_promotion_type` is an optional field of `pinterest_ads_campaigns_create`:

| Value | Promotes | Objectives |
| --- | --- | --- |
| `STANDARD_AD` (default) | Pins | All except `WEB_CONVERSION` and `CATALOG_SALES` |
| `CATALOG` | Product groups of a catalog | `SALES`, `CONSIDERATION` |
| `LEGACY` | Kept for old campaigns; default for those two objectives | `WEB_CONVERSION`, `CATALOG_SALES` |

You cannot change this field after the campaign is created. Ask the user whether the ads come from Pins or from a catalog before you create a `SALES` or `CONSIDERATION` campaign.

### CBO vs Non-CBO

| Setting | CBO campaign | Non-CBO campaign |
| --- | --- | --- |
| Budget location | Campaign level (`daily_spend_cap` or `lifetime_spend_cap`) | Ad group level (`budget_in_micro_currency`) |
| `is_campaign_budget_optimization` | `true` | `false` |
| Ad group budget | Managed by Pinterest | Set per ad group |

## Phase 4: Campaign Creation

### 1. Create campaign

```python
pinterest_ads_campaigns_create(
    ad_account_id="<AD_ACCOUNT_ID>",
    name="Spring Collection 2026",
    objective_type="SALES",
    intended_promotion_type="STANDARD_AD",
    status="PAUSED",
    daily_spend_cap=50000000,
    is_campaign_budget_optimization=true,
    is_flexible_daily_budgets=true,
)
```

**Parameter requirements:**

- `is_flexible_daily_budgets=true` → requires `is_campaign_budget_optimization=true`.
- `lifetime_spend_cap` → requires `end_time`.
- Set `daily_spend_cap` or `lifetime_spend_cap`, not both.
- All spend caps in microcurrency.

### 2. Create ad group

> **CRITICAL**: This tool sends your values to the Pinterest API v5 without conversion. Pass parameter values exactly as documented — strings as strings, integers as integers.

> **CRITICAL**: Ad-group parameters depend heavily on the parent campaign's `objective_type`. Follow the objective-specific templates below exactly.

**`billable_event` values:** `CLICKTHROUGH`, `IMPRESSION`, `VIDEO_V_50_MRC`.

#### Objective / `billable_event` compatibility

| Campaign `objective_type` | Required `billable_event` | `bid_in_micro_currency` | `optimization_goal_metadata` |
| --- | --- | --- | --- |
| `AWARENESS` | `IMPRESSION` | REQUIRED (integer) | Not needed |
| `CONSIDERATION` | `CLICKTHROUGH` | REQUIRED (integer) | Not needed |
| `VIDEO_COMPLETION` | Not documented — see below | Omit: only `AUTOMATIC_BID` works ([API][api]) | Not needed |
| `SALES` | Not documented — see below | Not listed as required ([API][api]) | **Set the conversion goal** ([migration guide][migration]) |
| `LEADS` | Not documented — see below | Not listed as required ([API][api]) | **Set the conversion goal** ([migration guide][migration]) |
| `WEB_CONVERSION` (legacy) | `IMPRESSION` | Optional | **REQUIRED** |
| `CATALOG_SALES` (legacy) | `CLICKTHROUGH` | REQUIRED (integer) | Not needed |

#### Find the `billable_event` for VIDEO_COMPLETION, SALES, and LEADS

Pinterest's public docs do not say which `billable_event` these objectives take. Do not guess:

1. List the campaigns and find one with the same `objective_type`.
2. Call `pinterest_ads_ad_groups_list(ad_account_id="<AD_ACCOUNT_ID>", campaign_ids=["<THAT_CAMPAIGN_ID>"])` and use the `billable_event` of its ad groups.
3. If the account has no such ad group, tell the user that the value is not documented, and ask which one to use. If Pinterest refuses the ad group, show its reason.

You cannot change `billable_event` after the ad group is created, unless the ad group is a draft.

#### Template: CONSIDERATION campaign (simplest, non-CBO)

```python
pinterest_ads_ad_groups_create(
    ad_account_id="<AD_ACCOUNT_ID>",
    name="US Women 25-54",
    campaign_id="<CAMPAIGN_ID>",
    billable_event="CLICKTHROUGH",
    bid_in_micro_currency=1000000,
    budget_in_micro_currency=10000000,
    targeting_spec={"LOCATION": ["US"], "GENDER": ["female"], "MINIMUM_AGE": "25", "MAXIMUM_AGE": "54"},
    bid_strategy_type="AUTOMATIC_BID",
    status="PAUSED",
)
```

#### Template: CONSIDERATION campaign (CBO — no ad group budget)

```python
pinterest_ads_ad_groups_create(
    ad_account_id="<AD_ACCOUNT_ID>",
    name="US Women 25-54",
    campaign_id="<CAMPAIGN_ID>",
    billable_event="CLICKTHROUGH",
    bid_in_micro_currency=1000000,
    targeting_spec={"LOCATION": ["US"], "GENDER": ["female"], "MINIMUM_AGE": "25", "MAXIMUM_AGE": "54"},
    bid_strategy_type="AUTOMATIC_BID",
    status="PAUSED",
)
```

#### Template: SALES campaign

```python
pinterest_ads_ad_groups_create(
    ad_account_id="<AD_ACCOUNT_ID>",
    name="Sales - Checkout",
    campaign_id="<CAMPAIGN_ID>",
    billable_event="<BILLABLE_EVENT>",
    targeting_spec={"LOCATION": ["US"]},
    bid_strategy_type="AUTOMATIC_BID",
    status="PAUSED",
    optimization_goal_metadata={
        "conversion_tag_v3_goal_metadata": {
            "conversion_tag_id": "<CONVERSION_TAG_ID>",
            "conversion_event": "CHECKOUT",
            "reporting_event": "CHECKOUT",
            "attribution_windows": {
                "click_window_days": 30,
                "engagement_window_days": 30,
                "view_window_days": 1,
            },
            "cpa_goal_value_in_micro_currency": "<CPA_GOAL>",
        },
    },
)
```

#### Template: LEADS campaign

Use the SALES template with these goal fields:

```python
            "conversion_event": "SIGNUP",
            "reporting_event": "SIGNUP",
```

**Conversion goal for SALES and LEADS** ([migration guide][migration]). `conversion_event` is what Pinterest optimizes for. `reporting_event` is the tag event that Pinterest maps to that goal:

| Objective | `conversion_event` | `reporting_event` |
| --- | --- | --- |
| `SALES` | `CHECKOUT` | `CHECKOUT` |
| `SALES` | `ADD_TO_CART` | `ADD_TO_CART`, `INITIATE_CHECKOUT`, `ADD_PAYMENT_INFO`, `ADD_TO_WISHLIST`, `CUSTOMIZE_PRODUCT` |
| `LEADS` | `SIGNUP` | `SIGNUP`, `SUBSCRIBE`, `SUBMIT_APPLICATION`, `START_TRIAL` |
| `LEADS` | `LEAD` | `LEAD`, `SCHEDULE`, `CONTACT`, `FIND_LOCATION` |

- `conversion_tag_id` is required for these events. Pinterest refuses the ad group without it.
- Agree the CPA goal with the user, as a string in microcurrency. If you leave it out, the tool sends `"10000000"` ($10).

#### Template: VIDEO_COMPLETION campaign

`AUTOMATIC_BID` is the only bid strategy that Pinterest accepts for this objective. Set the budget on the campaign.

```python
pinterest_ads_ad_groups_create(
    ad_account_id="<AD_ACCOUNT_ID>",
    name="Video Completion - US",
    campaign_id="<CAMPAIGN_ID>",
    billable_event="<BILLABLE_EVENT>",
    targeting_spec={"LOCATION": ["US"]},
    bid_strategy_type="AUTOMATIC_BID",
    status="PAUSED",
)
```

#### Template: WEB_CONVERSION campaign (legacy — requires `optimization_goal_metadata`)

> **CRITICAL**: WEB_CONVERSION ad groups MUST use `billable_event="IMPRESSION"` (NOT `CLICKTHROUGH`). They MUST provide `optimization_goal_metadata` with the full nested structure shown below.

> **TYPE SAFETY**: `cpa_goal_value_in_micro_currency` MUST be a **string** (e.g., `"5000000"`), NOT an integer. `conversion_tag_id` MUST be a **string**. `attribution_windows` values MUST be **integers**.

```python
pinterest_ads_ad_groups_create(
    ad_account_id="<AD_ACCOUNT_ID>",
    name="Conversion - Checkout",
    campaign_id="<CAMPAIGN_ID>",
    billable_event="IMPRESSION",
    targeting_spec={"LOCATION": ["US"]},
    bid_strategy_type="AUTOMATIC_BID",
    status="PAUSED",
    optimization_goal_metadata={
        "conversion_tag_v3_goal_metadata": {
            "attribution_windows": {
                "click_window_days": 30,
                "engagement_window_days": 30,
                "view_window_days": 1,
            },
            "conversion_event": "CHECKOUT",
            "conversion_tag_id": "<CONVERSION_TAG_ID>",
            "cpa_goal_value_in_micro_currency": "5000000",
            "is_roas_optimized": false,
        },
    },
)
```

**`conversion_event` values:** `CHECKOUT`, `ADD_TO_CART`, `SIGNUP`, `LEAD`, `APP_INSTALL`, `APP_INSTALL_CHECKOUT`, `APP_INSTALL_ADD_TO_CART` ([API][api]).

**`attribution_windows` — only these exact combos are accepted** (click / engage / view):

| `click_window_days` | `engagement_window_days` | `view_window_days` | Shorthand |
| --- | --- | --- | --- |
| 30 | 30 | 30 | 30/30/30 |
| 30 | 30 | 7 | 30/30/7 |
| 30 | 30 | 1 | 30/30/1 (default) |
| 7 | 7 | 7 | 7/7/7 |
| 7 | 7 | 1 | 7/7/1 |
| 7 | 0 | 0 | 7/0/0 |
| 1 | 1 | 1 | 1/1/1 |
| 1 | 0 | 0 | 1/0/0 |

> The tool auto-normalizes: if `attribution_windows` is missing or uses an invalid combo, it defaults to 30/30/1. It also auto-wraps in `conversion_tag_v3_goal_metadata` if the wrapper is missing, coerces `cpa_goal_value_in_micro_currency` to string, and defaults CPA to $10 if omitted.

**`cpa_goal_value_in_micro_currency`**: **STRING** (pattern `^[0-9]+$`). Set high enough to avoid "CPA goal value below bid floor" errors. Example: `"10000000"` = $10 CPA.

**Optional fields in `conversion_tag_v3_goal_metadata`:**

- `is_roas_optimized` (boolean) — set `true` only when `conversion_event="CHECKOUT"` AND `bid_strategy_type="AUTOMATIC_BID"`.
- `learning_mode_type` (string) — `"ACTIVE"` or `"NOT_ACTIVE"`. Omit if not needed.

#### Template: AWARENESS campaign

```python
pinterest_ads_ad_groups_create(
    ad_account_id="<AD_ACCOUNT_ID>",
    name="Brand Awareness",
    campaign_id="<CAMPAIGN_ID>",
    billable_event="IMPRESSION",
    bid_in_micro_currency=2000000,
    targeting_spec={"LOCATION": ["US"]},
    bid_strategy_type="AUTOMATIC_BID",
    status="PAUSED",
)
```

#### Budget rules for ad groups

- **CBO campaigns**: Do NOT set `budget_in_micro_currency` on the ad group. Budget is controlled at the campaign level.
- **Non-CBO campaigns**: `budget_in_micro_currency` is REQUIRED at the ad group level.
- **`VIDEO_COMPLETION`**: Pinterest treats it as CBO, so set the budget on the campaign ([API][api]).
- **`SALES` and `LEADS`**: Pinterest's LEADS example sets the budget on the campaign with `is_campaign_budget_optimization=true` ([migration guide][migration]). The docs do not say that CBO is required.

**`bid_strategy_type` values:** `AUTOMATIC_BID`, `MAX_BID`, `TARGET_AVG`.

**`status`**: Always create with `status="PAUSED"` for review. Set to `"ACTIVE"` after user approval.

**`pacing_delivery_type`**: Optional. `"STANDARD"` (default) or `"ACCELERATED"`.

**`targeting_spec` keys** (all values are arrays of strings unless noted):

- `LOCATION` — ISO Alpha-2 country codes or US Nielsen DMA codes (e.g., `["US", "CA"]`, `["807"]`). **Required** (or use `GEO`).
- `GEO` — Region codes (e.g., `["BE-VOV"]`) or postal codes (e.g., `["US-94107"]`). Alternative to `LOCATION`.
- `GENDER` — `["male"]`, `["female"]`, or `["unknown"]`.
- `MINIMUM_AGE` — string `"18"` through `"65"` (use with `MAXIMUM_AGE`, not with `AGE_BUCKET`).
- `MAXIMUM_AGE` — string `"18"` through `"65"` or `"65+"` (use with `MINIMUM_AGE`).
- `AGE_BUCKET` — `["18-24", "25-34", "35-44", "45-54", "55-64", "65+"]` (legacy, cannot combine with `MIN`/`MAX_AGE`).
- `INTEREST` — interest IDs from Pinterest taxonomy.
- `LOCALE` — ISO 639-1 language codes (e.g., `["en"]`).
- `APPTYPE` — `["android_mobile", "android_tablet", "ipad", "iphone", "web", "web_mobile"]`.
- `AUDIENCE_INCLUDE` — audience IDs to include.
- `AUDIENCE_EXCLUDE` — audience IDs to exclude.

### 3. Create ad

```python
pinterest_ads_create(
    ad_account_id="<AD_ACCOUNT_ID>",
    ad_group_id="<AD_GROUP_ID>",
    creative_type="REGULAR",
    pin_id="<PIN_ID>",
    name="Spring Sale Ad",
    status="PAUSED",
    destination_url="https://example.com/spring-sale",
)
```

**`creative_type` values:** `REGULAR`, `VIDEO`, `SHOPPING`, `CAROUSEL`, `MAX_VIDEO`, `SHOP_THE_PIN`, `IDEA`.

[migration]: https://developers.pinterest.com/docs/work-with-ads/try-out-campaign-objective-type-simplification/
[api]: https://github.com/pinterest/api-description/blob/main/v5/openapi.yaml
