# Platform rules for building

What each platform requires when you create a campaign, an ad set and an ad through the Hyper Ads tools. These rules come from live tests. The platform's error text is the final word: when a create is refused, read the error, fix the field it names, and try again once.

## Meta (Facebook, Instagram)

- **Campaign**: give `objective`. A campaign with no budget is fine (the budget then sits on each ad set).
- **Ad set**: when the campaign's bid strategy needs a bid, give `bid_cents`, or Meta refuses with "Bid amount required".
- **Ad**: needs the Facebook Page id in `creative.page_id`. Ask the user for it. Use `creative_id`, `upload_id`, `image_url`, `video_url` or an existing `post_id`.
- **Rate limit**: about one budget or bid write per object every 30 seconds (error 613).

## TikTok

- **Ad group** needs, in `platform_fields_json`: `placement_type`, `billing_event`, `optimization_goal`, `promotion_type`. Some objectives also take `bid_type`.
- **Placements** go in `targeting.platform_spec_json`. Allowed values: `TikTok`, `Pangle`, `TopBuzz & BuzzVideo`.
- `start_time` is required on the ad group. Give an offset; Hyper converts it to UTC.
- A target cost (cost cap) needs `bid_cents`.
- A budget mode needs a budget.
- `countries` takes ISO codes; Hyper maps them to TikTok location ids.
- **Ad**: needs a TikTok identity id in `creative.page_id`. Ask the user for it. Video ads can take a minute and come back as a background job.

## Snapchat

- **Ad squad**: give `bid_cents`, or Snapchat refuses (E2771).
- The daily budget of an ad squad has a floor (USD 20 on the accounts tested). A lower value is refused before anything is sent.
- Campaign copy is not supported.

## Reddit

- Account ids look like `a2_...`. Use the full id.
- **Ad group**: for a CLICKS campaign, Hyper uses CPC bidding and starts it now when you give no `start_time`.
- The ad group budget has a floor (USD 5 on the accounts tested).
- **Ad**: from an existing post, give `creative.post_id` and `creative.link_url`.
- A campaign delete archives the campaign.

## X (Twitter)

- **Campaign**: give no daily budget. X puts the budget on the line item and refuses campaign budget optimization. The funding instrument is filled in for you.
- **Line item**: give `objective` in `platform_fields_json` (for example `WEBSITE_CLICKS`) and a `daily_budget_cents`. Hyper starts it now when you give no `start_time`.
- Targeting on a line item create is refused. Add targeting after the line item exists.
- **Ad** (promoted post): give `creative.post_id`. An X ad cannot be paused: it runs when its line item runs. Keep the line item paused until the user says go.

## Google

- Build in a **client** account. A manager (MCC) account refuses creates.
- Labels and targeting search are not supported through these tools.

## Platforms not listed

Pinterest, LinkedIn, Apple Search Ads and Nextdoor answer through the same tools when connected. Build one object at a time with `dry_run: true` first, and read each error closely.
