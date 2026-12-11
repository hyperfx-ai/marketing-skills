---
name: hyper-ads-changes
description: Change live ads safely with the Hyper Ads tools — budgets, bids, on/off status, renames, copies, deletes and budget moves on Meta, Google, TikTok, Snapchat, Reddit, X and other connected platforms, with a check, a staged diff, a confirm and an undo. Use when the user wants to raise or cut a budget, change a bid, pause or turn on a campaign, ad set or ad, duplicate or delete something, move budget between campaigns, or undo a change.
requires_toolkits:
  - ads_ops
icon: ads_ops
short_description: Change budgets, bids and statuses with a staged diff, confirm and undo.
---

# Hyper Ads: safe changes

Every write in this skill goes through Hyper's guarded change ledger. A write can be checked without storing anything, staged for the user to confirm, sent, and (for most edits) undone. Use that to keep the user in control of money.

## Requirements

- **Hyper MCP connected** — [https://app.hyperfx.ai/mcp](https://app.hyperfx.ai/mcp), or the Hyper Ads plugin.
- The ad account connected in the user's Hyper workspace, with permission to edit it.
- The tool definitions on the server are the source of truth for argument names.

## Rules

1. **Never turn anything on, or raise spend, without the user's clear yes in this conversation.** Setting `ACTIVE`, raising a budget or a bid, and boosting a post all spend money.
2. **Stage first when money moves.** Call with `stage: true`, show the user the diff, then call `ads_change_confirm`.
3. **Use `dry_run: true` to check a write** when you are not sure the platform takes it. A dry run stores nothing and writes nothing.
4. **Read before you write.** Get the live value with a read tool so the user sees "from → to".
5. **One write per object at a time.** Some platforms rate-limit repeated writes on the same object (Meta allows about one budget or bid change per object every 30 seconds).
6. **Do not retry a write blind.** Read the change with `ads_change_get` first. Pass an `idempotency_key` on writes you may need to retry, so a retry returns the first result.

## Out of scope

| Request | Use |
| --- | --- |
| Read performance or structure | [`hyper-ads-reporting`](../hyper-ads-reporting) |
| Create a campaign, ad set or ad | [`hyper-ads-build`](../hyper-ads-build) |
| Audiences and lead forms | [`hyper-ads-audiences`](../hyper-ads-audiences) |

## Tool surface

| Tool | Change |
| --- | --- |
| `ads_budget_change` | Budget of a campaign or ad set: `amount` is one of `to_cents`, `percent`, `delta_cents` |
| `ads_bid_change` | Bid of a campaign, ad set or ad, same `amount` shape |
| `ads_budget_reallocate` | Move `amount_cents` from one object to another; the cut is undone if the raise is refused |
| `ads_campaign_status_update`, `ads_ad_set_status_update`, `ads_ad_status_update` | `ACTIVE` or `PAUSED` |
| `ads_campaign_status_bulk_update` | Up to 50 campaigns of one account, each its own write |
| `ads_campaign_update`, `ads_ad_set_update`, `ads_ad_update` | Name, schedule, platform fields (not budget, bid or status) |
| `ads_campaign_duplicate`, `ads_ad_set_duplicate` | A copy, paused by default, with or without children |
| `ads_campaign_delete`, `ads_ad_set_delete`, `ads_ad_delete` | Delete |
| `ads_change_confirm`, `ads_change_discard`, `ads_change_update`, `ads_change_restage` | Send, drop, re-amount or re-read a staged change |
| `ads_change_undo` | Put back what an applied change replaced |
| `ads_changes_list`, `ads_change_get` | The ledger |

Some servers also list batch tools (`ads_change_batch_*`), keyword tools and `ads_ad_text_replace`. Use them only if they are listed.

## Workflow: a budget or bid change

1. Read the object and its current budget or bid. Budgets and bids are in **cents** (minor units of the account currency). Show the user money in the currency, not in cents.
2. Call `ads_budget_change` (or `ads_bid_change`) with `stage: true`. Add `guardrails` when the user gave limits:
   - `floor_cents`, `cap_cents`: the lowest and highest amount allowed.
   - `max_change_percent`: the biggest single move.
   - `cooldown_minutes`, `max_changes_per_day`: how often the target may change.
3. Show the staged diff: object, from, to, and any guardrail note. The response holds the change with `status: "staged"`, its `id`, and `before` and `after` values.
4. On the user's yes, call `ads_change_confirm` with the `change_id`. If the target changed since staging, confirm refuses (409). Call `ads_change_restage`, show the new diff, and ask again.
5. If the user wants a different amount, call `ads_change_update` on the staged change instead of staging a new one. The guardrails stay with the change: an amount outside them is refused (for example "Moving 1000 to 1300 is more than 25%").
6. Report the applied value from the response (`status: "applied"`, `applied` values).

The platform keeps its own minimums. A change below the minimum is refused before anything is sent. The error names the floor (for example, a Snapchat ad squad floor, or a Reddit ad group floor).

## Workflow: pause, turn on, rename, copy, delete

- **Pause** is safe to send directly when the user asked for it. A pause of something already paused still sends a write; read first and skip it.
- **Turn on** (`ACTIVE`) only on the user's yes. Check that the parents are on too, or nothing delivers.
- **Copy**: the copy starts `PAUSED`. Pass `name` so the user can tell it apart. Read it back after a few seconds; some platforms need a moment before the copy is readable.
- **Delete**: say what goes with it (a campaign takes its ad sets and ads). A delete cannot be undone. On Reddit a campaign delete archives it.

## Undo

`ads_change_undo` restores the values an applied change replaced. It refuses when the object changed live since, and it cannot undo a create, a copy or a delete. Tell the user this before a delete.

## Platform notes

| Platform | Note |
| --- | --- |
| Meta | About one budget or bid write per object every 30 seconds; a faster write fails with error 613. Wait and retry once. |
| X | An X ad cannot be paused. It follows its line item: pause the line item, or delete the ad. |
| X | A campaign takes no daily budget; the budget sits on the line item. |
| Snapchat | Campaign copy is not supported. |
| Google | Make changes in a client account, not a manager account. |

## Report

Say what changed, on which object, from what to what, and the change id. If something was refused, give the platform's reason in plain words and what the user can do.
