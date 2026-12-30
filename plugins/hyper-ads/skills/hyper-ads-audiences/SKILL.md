---
name: hyper-ads-audiences
description: Manage ad audiences, targeting and lead forms with the Hyper Ads tools — custom and lookalike audiences, customer lists, targeting search, reach estimates, and Meta lead forms and leads. Use when the user wants to build or update an audience, upload a customer list, make a lookalike, find interest or location targeting, estimate audience size, or create a lead form and read its leads.
requires_toolkits:
  - ads_ops
icon: ads_ops
short_description: Audiences, lookalikes, targeting search, reach estimates and lead forms.
---

# Hyper Ads: audiences, targeting and lead forms

Audiences and targeting cost nothing by themselves, but they hold customer data. Handle customer lists with care, and add or remove people only on the user's request.

## Requirements

- **Hyper MCP connected** — [https://app.hyperfx.ai/mcp](https://app.hyperfx.ai/mcp), or the Hyper Ads plugin.
- The ad account connected in the user's Hyper workspace.
- The tool definitions on the server are the source of truth for argument names.

## Out of scope

| Request | Use |
| --- | --- |
| Use an audience in a new ad set | [`hyper-ads-build`](../hyper-ads-build) |
| Read performance by audience | [`hyper-ads-reporting`](../hyper-ads-reporting) |

## Tool surface

| Tool | What it does |
| --- | --- |
| `ads_audiences_list`, `ads_audience_get` | Read audiences, with type, size and status |
| `ads_audience_create` | A custom or lookalike audience |
| `ads_audience_update` | Name and description |
| `ads_audience_users_add`, `ads_audience_users_remove` | Add or remove people; `key` says what each value is (for example email); Hyper hashes values |
| `ads_audience_delete` | Delete an audience |
| `ads_targeting_search` | Interest, location and other targeting ids, by `query` |
| `ads_reach_estimate` | Size of a `targeting` before you build |
| `ads_lead_forms_list`, `ads_lead_form_get`, `ads_lead_form_create`, `ads_lead_form_archive` | Lead forms (Meta) |
| `ads_leads_list`, `ads_lead_update` | Leads of a form, and their status or notes |

## Workflow: a customer-list audience

1. `ads_audience_create` with `name` and `audience_type: "custom"`. Call it once and read the response: the new id is in it. If the response is unclear, read `ads_audiences_list` before you try again, so you do not make a duplicate.
2. `ads_audience_users_add` with `audience_id`, `key` and `values`. Send only the list the user gave you.
3. Tell the user that platforms take hours to match a list. A new audience often reads size 0 or "unknown" at first.

## Workflow: a lookalike

1. Pick a seed audience. Most platforms need a seed of a minimum size (TikTok needs at least 1,000 people). Check the seed's size with `ads_audience_get` first.
2. `ads_audience_create` with `audience_type: "lookalike"`, `seed_audience_id`, `lookalike_ratio` (up to `0.2`), and `country` (ISO code; Snapchat and TikTok use US when you omit it).
3. TikTok placements for a lookalike go in `rule_json` and use the values `TikTok`, `Pangle`, `TopBuzz & BuzzVideo`. TikTok lookalikes take no `retention_days`.

## Workflow: targeting

1. `ads_targeting_search` with a `query` such as "running shoes" or a city name. Use the returned ids in `targeting.interests`, or the location fields.
2. `ads_reach_estimate` with the same `targeting` to check size before you build.

Not every platform supports targeting search (Google does not, through these tools).

## Workflow: lead forms (Meta)

1. `ads_lead_form_create` with `name`, `questions`, an `https://` `privacy_policy_url`, and the Facebook `page_id`. Ask the user for the Page id.
2. Use the form in a lead ad with [`hyper-ads-build`](../hyper-ads-build).
3. `ads_leads_list` with `form_id` reads new leads. Filter by `since` and `until`. Treat leads as personal data: show only what the user asked for.

## Platform notes

| Platform | Note |
| --- | --- |
| Meta | Custom audiences need the custom audience terms accepted in Business Manager. Saved audiences can need an app permission; if Meta refuses with "does not have the capability", tell the user. Sizes of `-1` mean unknown. |
| TikTok | Customer-file audiences come only from a file upload. Lookalike seed of at least 1,000. |
| Snapchat | Segment ids are numeric. |
| Reddit | Audience ids look like `ca.<number>`. |
| X | Custom audiences support create, add, remove, read and delete. |
| Lead forms | Only Meta supports lead forms through these tools. |
