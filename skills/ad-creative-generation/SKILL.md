---
name: ad-creative-generation
description: Generate on-brand ad creative for Meta, Google, and other paid platforms - copy variants, creative concepts, and multi-ratio static or video ads. Works through the Hyper MCP, and still delivers copy, concepts, and visual briefs without Hyper. Use when the user asks for ad creative, ad copy variants, RSA headlines, Meta ad creative, display ads, carousel ads, or A/B test variants.
metadata:
  version: 2.2.0
requires_toolkits:
  - image_gen
  - ad_creatives
  - video_generation_toolkit
  - firecrawl_toolkit
icon: image_gen
short_description: Ad copy variants, creative concepts, and multi-ratio static or video ads (9:16, 4:5, 1:1, 1.91:1).
---

# Ad Creative Generation

Write ad copy variants, pitch creative concepts, and produce ratio-sized static or video ads that match a brand. The workflow is the same everywhere: gather context into a creative brief, route (execute when clear, ask one focused question when not), write copy, generate creatives directly with the model, and review before delivery.

> **Brand files.** In a Hyper workspace, brand files live under `/files/<brand-slug>/`:
> - `brand-context.md` — positioning, audience, voice, and verified proof. Owned by the `brand-context` skill; this skill only reads it.
> - `brand-kit.json` (optional) — visual tokens: logo, colors, fonts, product photos. See `references/brand-extraction.md`.
>
> `creative_concepts_generate` reads `brand-kit.json`, and only when a kit exists does it also read `brand-context.md` (through the kit's `context` field or the sibling path). When calling `images_generate`, read both files and pass the brand tokens, references, and visual direction directly in the prompt and `reference_images`. Outside Hyper, use whatever brand doc or details the user provides.

## Requirements

- **[Hyper MCP](https://app.hyperfx.ai/mcp)** for brand extraction (`firecrawl_branding_extract`), static ads (`images_generate`), concepts and video/1.91:1 packs (`creative_concepts_generate`, `ad_creatives_generate`), and video generation (`videos_generate`, `ugc_videos_create`). All are built into Hyper; there is no separate integration to connect.
- **Optional:** the Hyper Ads app (https://app.hyperfx.ai/apps) to save finished creatives into Hyper Ads Creatives (via the Save to Creatives button in chat or `save_to="creatives"` on `ad_creatives_generate`).
- **Without Hyper:** Steps 0–2 work fully as text, and Step 3 produces ratio-ready creative briefs for the user's own design or image tool.

### How to run the tools in this skill

Every tool in this skill is named by its canonical tool name. Run it with the call your surface gives you:

| Surface | Find a tool | Run it |
| --- | --- | --- |
| Hyper chat | Call the tool by its name; `search_tools(queries=["<provider> <action>"])` shows its parameters | `<name>(...)` |
| MCP client (Claude, Cursor, Codex, ChatGPT) | `search("<what you want to do>")`, then `describe("<name>")` | `call_read("<name>", {...})`, `call_write` or `call_destructive`: the one that `describe` names in `call_with` |
| Hyper CLI | `hyperai search "<what you want to do>"`, then verify the exact tool with `hyperai tools describe <toolkit> <name> --parameters` (for example `hyperai tools describe ad_creatives ad_creatives_generate --parameters`) | `hyperai call <name in separate words> --json '{...}'` |

If a tool is not found: in Hyper chat, find its toolkit id with `discover_toolkits` and pass it to `enable_toolkit`. On the CLI, first run `hyperai search "<name>" --json` and use the `call_command` of the result whose `tool_name` matches: some tools have another name there. If there is no match, or on an MCP client, tell the user which integration to connect in Hyper.

## Tool surface

| Group | Tools |
| --- | --- |
| Brand files (Hyper workspace) | `files_list`, `files_read`, `files_create` |
| Brand extraction | `firecrawl_branding_extract` |
| Competitor ads (optional) | `marketing_queries_start`, `marketing_queries_continue` (stream `ads.meta_library`) |
| Static ad creatives (primary) | `images_generate` (background; supports `ratios`, `match_base`, `design_id`) |
| Concept brainstorming | `creative_concepts_generate` |
| Video ad packs and Google Display `1.91:1` | `ad_creatives_generate`, `videos_generate`, `ugc_videos_create` |

For detailed image model selection see `image-generation`; for video models and post-production see `video-generation`. To launch finished creatives see `google-ads` and `meta-ads`.

## Out of scope

- General image work that isn't an ad creative — use `image-generation`.
- Creating, launching, or budgeting campaigns — use `google-ads`, `meta-ads`, `tiktok-ads`, `pinterest-ads`, or `amazon-ads`.
- Broad competitor ad research — use `meta-ads-library` or `competitor-intel`.
- Writing or rebuilding `brand-context.md` — use `brand-context`.

## Workflow

### Step 0 — Build the creative brief, then route (never skip)

Before any generation call, gather context and fill a creative brief: the request and earlier turns, attached files (raster or not), brand files, outputs the user already approved, and the live descriptor of each candidate tool. Record where each value came from.

Start with the outcome, audience and action the customer wants. Match the brand and product to the request. Keep approved claims, protected elements, budget and deliverables separate from guesses. Distinguish product sources from style examples. Recent explicit instructions update earlier preferences. Resolve conflicts that change the work before spending credits.

| The brief shows | Do this |
| --- | --- |
| Clear objective and enough inputs | Execute within scope. Use sensible defaults for minor choices. For ideas or copy alone, answer without rendering. |
| Plausible objectives or choices that materially change the work | Ask one focused question. Compare feasible options by audience, message, supporting facts, effort and drawback, even if they use the same tool. Recommend the strongest fit and explain why. Keep model settings internal unless the user needs them. |
| A required input is absent | First look for it in the matching brand, thread and attachments. Ask for only the missing item and explain why it matters. Continue independent work. Never invent a claim or substitute another product. |
| Only an acknowledgement ("thanks", "looks good") | Reply briefly. Do not generate. |
| A repeat of a request already done | Point to the existing output. Do not generate again. |
| A revision | Edit only the requested output. Keep approved details and design identity. Use the relevant image file as a reference. For a clip edit, preserve the existing footage and sound unless asked to change them. |

Use the answer to update the same brief. Resume without repeating intake. Before repeating a request, check its known job with `tool_job_read` or a known video operation with `videos_status_check`. If a submission times out without an ID, explain the risk of a second charge. Resubmit only with the user’s agreement. Send only fields in the live schema. [Creative brief](references/creative-brief.md).

Read the matching brand's files when they exist. Ask for brand details only when the deliverable needs them and the thread, files, and attachments lack them. A clear copy-only request or a specific edit proceeds with what is available.

**Brand context with Hyper workspace file tools (`files_list` / `files_read`):**

1. List `/files/` and check for `/files/<brand-slug>/brand-kit.json` and `brand-context.md` for the requested brand.
2. **Both exist for this brand:** read them, then ask only for campaign details the brief still lacks and the work depends on (offer, goal, target ratios), in one question.
3. **Several folders contain `brand-kit.json`:** read the right brand's kit and pass `brand_kit_path="/files/<brand-slug>/brand-kit.json"` whenever calling `creative_concepts_generate` or `ad_creatives_generate`.
4. **The only `brand-kit.json` belongs to a different brand:** do not let any tool auto-apply it. Gather the new brand's details instead.
5. **Only `brand-context.md` exists:** use the positioning, audience, voice rules, banned words, and verified proof directly in your prompts and `brief`.
6. **Only `brand-kit.json` exists:** if the work needs them, ask for audience, offer, proof points, and words to avoid, or suggest running `brand-context`.
7. **Neither exists and the deliverable needs brand visuals or product fidelity:** ask for the website URL or brand assets. For physical products, also ask for real product photos so generation does not invent packaging.
   - With a URL, call `firecrawl_branding_extract(url=...)` and read `brand.screenshot.description` to learn what the product really is. Never guess from the company name.
   - If extraction fails or there is no URL, request only the missing asset or fact needed for this deliverable.
   - If the user wants to skip brand setup, proceed unbranded and say so.
   - Save `/files/<brand-slug>/brand-kit.json` only after the user confirms the extracted or supplied visual tokens (schema v1 in `references/brand-extraction.md`). Never create or overwrite `brand-context.md` here; suggest running `brand-context` if the user wants a persistent narrative brand doc.

**Brand context outside Hyper (no workspace file tools):** when the deliverable needs brand details the thread lacks, ask for the most useful missing source, such as their brand doc, website URL or current product photo. Do not mention `/files/` paths.

### Step 1 — Write ad copy variants

1. **Hook variants** — number-led, question, pain-point, benefit-first, social proof.
2. **Body variants** — problem-agitate-solve, feature-benefit, before-after.
3. **CTA variants** — matched to funnel stage (Learn More, Get Started, Shop Now, Book a Demo).

Change one variable per variant so results are attributable. Ground every claim in verified proof from the brand context; if the proof isn't there, the copy doesn't make the claim. Platform limits and copy rules: `references/google-ads-creatives.md` and `references/meta-ads-creatives.md`. Frameworks, variant grouping, and A/B pairing: `references/ad-copy-frameworks.md`.

### Step 2 — Generate concepts (optional for brainstorming)

```json
{
  "brief": "Summer hydration launch for amateur runners; offer: 20% off first order",
  "count": 4,
  "formats": ["image"],
  "brand_kit_path": "/files/acme/brand-kit.json"
}
```

Call `creative_concepts_generate` when the user wants structured concept options first (`count` `1`–`10`, default `5`; `formats` defaults to `["image"]`). Show the returned concepts and let the user pick before generating full sets. Without Hyper, present each concept as text: `title`, `angle`, `hook`, `visual_direction`, `headline`, `primary_text`, `call_to_action`.

### Step 3 — Generate creatives

**Static ads (primary path — `images_generate`):** let the image model draw the complete static creative directly. No hidden HTML bars, banners, or CTA pills are stamped onto outputs.

```json
{
  "requests": [
    {
      "id": "morning-stride",
      "prompt": "Paid social static ad for Acme Hydration. Warm sunlit patio photography of a runner pouring cold citrus electrolytes into a frosted glass bottle, preserving the exact bottle silhouette and logo from the reference. Clean editorial headline near the upper-middle third in bold grotesque type (#111111): 'Hydrate faster after every run'. Keep the top 15% and bottom 20% clear of text and key subjects so 9:16 Stories/Reels UI never overlaps them. Brand palette #0F3D3E and #F4C430. No fake CTA buttons or platform chrome.",
      "reference_images": ["<product photo file ID>", "<logo file ID>"]
    }
  ],
  "ratios": ["9:16", "4:5", "1:1"],
  "match_base": true,
  "design_id": "Morning Stride",
  "model": "gpt-image-2.6-sunburst",
  "quality": "standard",
  "n": 1
}
```

Key rules when calling `images_generate` for static ads:

- **Default social ratios:** `ratios=["9:16", "4:5", "1:1"]` produces exact `1080x1920`, `1080x1350`, and `1080x1080` assets. Omit ratios the user did not ask for.
- **Matched multi-ratio set:** pass `match_base=true` when generating 2+ ratios of one concept so `images_generate` creates the base visual (`4:5` → `1:1` → `9:16`) first and adapts the other ratios in parallel from it in one tool call.
- **Grouping with `design_id`:** pass a clean human label (such as the concept title `"Morning Stride"`) in `design_id` when sizes belong to the same design. They render as one matched-height row in chat and carry `design_id` straight into Hyper Ads Creatives when saved (while Hyper Ads assigns its own immutable Concept ID). Omit `design_id` for standalone or unrelated images.
- **Model choice:**
  - `gpt-image-2.6-sunburst` — default for branded static ads, product fidelity, and complex layouts.
  - `nano-banana-pro` — best when large, crisp typography or multi-block text is the focal point.
  - `nano-banana` / `nano-banana-2.1` — fast reference-preserving adaptations.
  - `flux-3-image` — candid single-ratio photography/UGC with no references (`match_base=false`).
- **Safe zones in the prompt:** for `9:16`, explicitly keep the top ~15% (`250px`) and bottom ~20% (`340px`) free of headlines, logos, and faces. Never ask for fake CTA buttons or app UI chrome unless the user explicitly asks for an in-image CTA — Meta and Google render native CTA buttons.
- **References:** pass raster PNG/JPG/WebP file IDs or `/files/...` paths only (product photo, logo, screenshot). Never pass SVG or JSON files.

**Video ad packs or Google Display `1.91:1` (`1200x628`):**

- `ad_creatives_generate(kind="video")` renders one five-second master and crops it per placement. Use it only for a new five-second pack where every crop keeps the subject, offer, and captions visible. For any other length, use `videos_generate` with the requested `duration_seconds`, or `ugc_videos_create` for a creator brief. The `ad_placements` field guides framing for one clip. It does not produce separate exports. Preserve the requested duration and audio. Edit existing footage with a video editing tool instead of regenerating it. Tell the user before adding generations beyond the request.
- For Google Display landscape (`1.91:1`, `1200x628`) paired with `1:1`, `ad_creatives_generate(..., kind="image", placements=["1:1", "1.91:1"], design_id="...")` renders directly via the image model and fits exact `1200x628` dimensions.

| Ratio | Size | Use |
| --- | --- | --- |
| `"9:16"` | 1080x1920 | Stories and Reels; keep top 250px and bottom 340px clear |
| `"4:5"` | 1080x1350 | Feed portrait (best mobile feed real estate) |
| `"1:1"` | 1080x1080 | Feed square (also accepted for Google Display alongside 1200x1200) |
| `"1.91:1"` | 1200x628 | Google Display landscape (`ad_creatives_generate`, images only) |

**Without Hyper:** write one creative brief per ratio: dimensions, visual layout, exact copy placement, safe zones, and reference notes, ready for the user's design or image tool.

### Step 4 — Review and deliver

Inspect the generated assets against the brief before recommending launch: check product fidelity, text spelling/legibility, safe zones (`9:16` top/bottom clearance), and brand match. If one ratio looks off, regenerate just that ratio with `images_generate` using the winning ratio's `file_id` in `reference_images` and the same `design_id`. Treat the assets the user approves as `prior` in the brief: later revisions build on them (Step 0).

**Delivery by surface:**

- **Hyper Chat:** assets render automatically in chat; do not repeat raw image or video URLs in prose. Users can save any image or full `design_id` set to Hyper Ads Creatives with the Save to Creatives button (when Hyper Ads is installed).
- **MCP / CLI:** list each asset's ratio, `design_id`, `file_id`, and returned `url` (or `path`) so the user can view or download it.

## Quality gate

- No invented products, packaging, labels, mascots, or claims; never guess the product from the company name.
- No fake UI chrome (buttons, nav bars, form fields) unless explicitly requested; ad platforms add their own native CTA.
- Proof points only from `brand-context.md` or facts the user confirmed.
- Character limits respected for every platform and field.
- One variable per variant, with variants grouped by what they test.
- Follow the user's style direction (UGC, lifestyle, editorial, illustration, testimonial); references still carry brand consistency.

## Platform quick reference

| Platform | Format | Size | Key limits |
| --- | --- | --- | --- |
| Meta Feed | 1:1 or 4:5 | 1080x1080 / 1080x1350 | Primary text ~125 chars visible; headline ~40 chars |
| Meta Stories / Reels | 9:16 | 1080x1920 | Vertical full screen; keep top 250px and bottom 340px clear |
| Meta Carousel | 1:1 or 4:5 | 1080x1080 / 1080x1350 | 2–10 cards |
| Google RSA | Text only | — | Up to 15 headlines (30 chars), 4 descriptions (90 chars) |
| Google Display | 1.91:1 and 1:1 | 1200x628 / 1200x1200 | Short headline 30, long headline 90, description 90 chars |

## Routing table

| User need | Reference |
| --- | --- |
| Brand colors, logo, extraction, `brand-kit.json` | `references/brand-extraction.md` |
| Ad copy, headlines, hooks, variants, A/B pairs | `references/ad-copy-frameworks.md` |
| Google RSAs, Display, Performance Max assets | `references/google-ads-creatives.md` |
| Meta Feed, Stories, Reels, carousel | `references/meta-ads-creatives.md` |
| Brief fields, one-question options, missing inputs, revisions, retries | `references/creative-brief.md` |

When the request spans several areas (for example "make ads for this website"), run the full workflow above.
