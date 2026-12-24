---
name: hyper-ads-launch
description: Launch ads and read results with Hyper Ads through the Hyper MCP. One launch covers Meta, TikTok, Snapchat, Reddit, X, Google, Apple and LinkedIn, with the workspace's templates, naming and review rules. Use when the user wants to launch, preview, activate or retry ads from a template, add ads to a live campaign or ad set, launch one creative on several platforms, or check how launched ads perform, and `hyper_ads_launches_create` is available.
short_description: Launch ads on several platforms with your templates and launch rules.
icon: hyper
draft: true
requires_toolkits:
  - hyper_ads
---

# Hyper Ads launch

Launch ads with Hyper Ads: one request, one tab per platform, everything paused until the user says to turn it on. Hyper Ads applies the workspace's templates, names, URL tags, excluded audiences and review rules. The single-platform tools do not.

## Requirements

- **Hyper MCP installed and connected.** [https://app.hyperfx.ai/mcp](https://app.hyperfx.ai/mcp)
- **Hyper Ads turned on in the workspace, with at least one ad account chosen in its settings.** Connect ad platforms at [https://app.hyperfx.ai/apps](https://app.hyperfx.ai/apps).

If `search("launch ads")` does not find `hyper_ads_launches_create`, the workspace does not have Hyper Ads. Say so, and use the platform's own skill from the table below.

## Read the workspace's own skills first

This skill is the short version. The workspace holds the full one, `hyper-ads`, with a request example for each kind of launch, the checks and the platform rules. It often holds the company's own skill too, for its names, legal copy, approvals and reports. Read both before you build a launch:

1. **Look on this machine first.** When `hyper-ads` is in your Skill tool list, load it with the `Skill` tool (or `Read` `.agents/skills/hyper-ads/SKILL.md` or `~/.agents/skills/hyper-ads/SKILL.md` directly). Do not run `Glob` on `.claude/skills/`: `hyperai init` and `hyperai skills install hyper` put symlinks there, and `Glob` skips symlinks. Use a local company skill only when it belongs to the connected workspace; otherwise read it through MCP. Do not call `skills_read` for a skill you already loaded locally.
2. **Use MCP only for a skill with no local copy**, as in Claude Desktop, claude.ai or Cowork. `skills_search("")` lists the workspace's skills. If it finds none, use `skills_search("ads launch")` and `skills_search("ads reporting")`. `skills_read(skill_ref="/skills/hyper-ads/")` returns the guide and its `available_files` list.
3. **Read only the reference files the task needs.** For a skill read through MCP, pass an exact path from `available_files`, such as `skills_read(skill_ref="/skills/hyper-ads/", file_path="reference/launch-bodies.md")`. If `skills_read` has no `file_path` input, its first answer already holds every file.

When they disagree, the company's skill wins, then the workspace's Hyper Ads guide, then this file. No skill replaces the user's approval.

## Out of scope: defer to other skills

| Request | Use |
| --- | --- |
| The workspace has no Hyper Ads, or the user asks for one platform's own tools | `meta-ads`, `google-ads`, `tiktok-ads`, `reddit-ads`, `snapchat-ads`, `pinterest-ads` |
| Pinterest, when the preview says its launches are not available to the workspace yet | `pinterest-ads` |
| A format or campaign type that Hyper Ads cannot launch, such as a carousel made from files or a Google Shopping or Video campaign | That platform's skill. Tell the user first that the Hyper Ads launch rules do not apply there |
| Amazon or ChatGPT ads | `amazon-ads`, `openai-ads` |
| Google Display campaigns | `google-ads` |
| Images, video and copy | `ad-creative-generation`, `image-generation`, `video-generation` |
| Competitor ads | `meta-ads-library`, `competitor-intel` |

## Tool surface

Find a tool with `search`, read its input with `describe`, then run it with `call_read`, `call_write` or `call_destructive`: the one that `describe` names in `call_with`. For `hyper_ads_launches_preview` (`call_read`) and `hyper_ads_launches_create` (`call_write`), build the body straight from `launch-bodies.md` instead of calling `describe`: its full schema is ~94 KB and most clients truncate it. Call `describe` only for an uncommon platform option not in `launch-bodies.md`.

| Step | Tools |
| --- | --- |
| Settings, platforms, accounts | `hyper_ads_settings_get`, `hyper_ads_platforms_list`, `hyper_ads_accounts_list` |
| Templates | `hyper_ads_templates_list`, `hyper_ads_templates_get` |
| Creatives and names | `hyper_ads_creatives_list`, `hyper_ads_names_preview` |
| Launch | `hyper_ads_launches_preview`, `hyper_ads_launches_render`, `hyper_ads_launches_create`, `hyper_ads_launches_get`, `hyper_ads_launches_activate` |
| Results | `hyper_ads_performance_trends`, `hyper_ads_performance_breakdown`, `hyper_ads_ad_performance`, `hyper_ads_creative_performance`, `hyper_ads_metric_definitions` |
| Pause, or resume an ad that already ran | `hyper_ads_entity_status_stage`, `hyper_ads_entity_change_confirm` |

## Launch

1. **Read.** Settings, the chosen accounts, the template and the creatives. Take every id from a tool answer. Never guess one.
2. **Agree the plan.** Platforms, where the ads go, audience, budget and its level, dates, ad text and link. Ask only for what the settings and the user did not give.
3. **Build one request.** The ids in a platform tab choose the kind of launch:

   | The tab has | It makes |
   | --- | --- |
   | `template_id` | A new campaign |
   | `campaign_id` and `template_id` | A new ad set in that campaign |
   | `campaign_id` and `template_ad_set_id` | A copy of that ad set, with new ads |
   | `campaign_id` and `ad_set_id` | New ads in that ad set |

   Send names, budget, link, call to action and identity yourself: a template's defaults are not filled in. `campaign_name`, `ad_set_name` and `budget` live ONLY under `all` (never inside `platforms.<platform>`). When two platforms need different campaign names, ad-set names or `budget.on` levels, send one launch request per platform (each with its own `launch_id`). TikTok, Snapchat and manual Reddit campaigns show only the first headline, so put required legal text there. Reddit Max shows each headline alone, so put it in every one. On X, put it in the first primary text, which is the post: an app card drops the headline, and a website card cuts it after 70 characters.
4. **Preview.** When asked to prep or preview a launch, always build complete, valid JSON (never comments or ellipses) and run `hyper_ads_launches_preview`: it is read-only and creates nothing. List any open questions, trademark checks or approvals alongside the preview result instead of stopping before preview. Fix every rejection and tell the user every notice. Read the ad text, link, tags, audience and budget in its answer: it does not find every mistake.
5. **Get approval.** Show the user each platform's plan with the budget in currency. Wait for a clear yes.
6. **Create, paused.** `hyper_ads_launches_create` with the same request, `activate: false` and a `launch_id` that you choose.
7. **Report.** For each platform: the state, the ids and what failed.
8. **Turn on.** Only when the user asks: `hyper_ads_launches_activate` with the `launch_id`. Ads then spend money. If your client does not have that tool, ask the user to turn the launch on in Hyper Ads. Do not turn it on another way.

## Rules

- **Keep the `launch_id`.** After a timeout, read `hyper_ads_launches_get` before anything else. To retry what failed, send the same request with the same `launch_id`. A new id can make the campaign twice.
- **Special ad categories.** Credit, financial products, housing, employment and politics need a template that declares the category. If it does not, stop and tell the user.
- **Review rules.** A blocked creative needs a new image or new copy. Do not look for a way past the rule.
- **Do not mix.** Do not finish a Hyper Ads launch with a single-platform create tool: the launch rules do not apply there. The cases in the table above are the only exceptions.

## Results

Name the accounts, dates, currency and conversion event with every figure. Read `hyper_ads_metric_definitions` before you compare platforms: they count conversions differently. If a figure is missing, call it unknown, not zero. To pause an ad, stage the change, show it, and confirm it only after the user agrees.
