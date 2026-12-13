# Creative brief: context first, then route

Every image, video, and ad creative request runs the same loop before any generation tool is called. The `image-generation` and `video-generation` skills carry a short form of this loop; this file is the full version.

```
gather context -> fill the brief -> decide:
  clear            -> execute (no confirmation question)
  one open choice  -> ask ONE focused question with checked options
  missing input    -> ask for exactly that input
  acknowledgement  -> reply, do not generate
  duplicate        -> point to the existing result, do not generate
  revision         -> change only what was asked, reuse the approved output
```

## 1. Gather context before routing

Read everything already available before choosing a tool or asking anything:

1. The current request and the earlier turns of this conversation, including answers the user already gave.
2. Attached or referenced files. Check each one's type and size: a raster image (`png`, `jpg`, `webp`) can be a reference; an SVG, PDF, or JSON cannot until converted.
3. The requested brand's files only (`/files/<brand-slug>/brand-context.md`, `brand-kit.json`) in a Hyper workspace, or the brand doc the user provides elsewhere.
4. Outputs earlier in this conversation and which of them the user approved (their `file_id`, `design_id`, ratios, and exact copy).
5. The live tool descriptor (`describe`) for each tool you might route to: allowed ratios, durations, models, and reference support.

## 2. Fill the brief

Keep the brief as a short structured list in your working notes. Every field records where its value came from.

| Field | Examples | Source tags |
| --- | --- | --- |
| `objective`, `audience`, `action` | Recover abandoned carts, returning visitors, finish checkout | `user`, `prior` |
| `constraints` | Verified offer, original packaging, excluded claims, credit ceiling | `user`, `prior`, `brand` |
| `deliverable` | static ad set, single image, image edit, video clip, UGC video | `user`, `prior`, `inferred` |
| `channel` | Meta feed, Reels, Google Display, TikTok, print | `user`, `brand`, `inferred` |
| `formats` | ratios (`4:5`, `9:16`), duration (`8s`) | `user`, `channel` default |
| `subject` | the product or scene; physical product or not | `user`, `brand` |
| `references` | stored raster file IDs, approved outputs | `user`, `prior` |
| `copy` | exact headline and on-image text | `user`, `prior` (approved) |
| `brand` | colors, fonts, logo, voice, words to avoid | `brand` |
| `style` | UGC, studio, editorial, illustration | `user`, `inferred` |

Respect the most recent explicit instruction. Reuse earlier decisions unless the user changes them. Resolve the correct brand and distinguish source material from style and motion references. Never transfer offers or claims between brands.

## 3. Execute when clear

If the goal and constraints are clear, carry out the requested scope. Do not require a marketing strategy for a specific edit. A request for hooks or copy only gets copy, with no render and no brand intake. When exploring concepts, work at one useful size before expanding a selected direction unless the user asked for full sets. If the approved image already meets final quality, use its file and the product source as references for missing sizes only. Retain its design ID. Avoid redrawing the approved size.

## 4. Ask about the decision that changes the work

Identify competing outcomes before choosing formats. Check the evidence, available assets, supported settings and explicit limits. Remove impossible or unsupported suggestions. If two credible options remain that change what the user gets, explain who each reaches, the message, source, effort and downside. Recommend one. The same tool can serve both options. If the customer explicitly delegates the choice, use the strongest feasible direction.

> Your thread mentions abandoned checkouts and the approved offer includes free shipping. I’d use the bottle photo with “Free shipping” for returning shoppers. They already know the product. A second option uses the same photo to introduce the bottle to new trail runners. Both take one feed image, but the introduction leaves the shipping concern unanswered. Should this ad bring people back to checkout or reach new runners?

Use the answer to finish the brief. Keep prior assets and constraints. If the thread already identifies the audience and action, skip the question.

## 5. Targeted missing input

When a required input is absent, ask for exactly that input, say why it matters, and only suggest a fallback compatible with the goal.

> I need a real photo of the bottle (PNG or JPG) to preserve the label. Please attach the current pack shot. I can prepare the copy while you find it.

Require a source photo when the exact product must be preserved and a start frame when the user wants to animate a specific image. Draft original copy when asked. Ask for exact wording only if the customer requires approved copy that you cannot find.

## 6. Preserve answers and approved work

- Write the user's answer into the brief as `user` and do not ask about that field again in this conversation.
- On a revision, change only what the user named. Keep the other fields, the approved copy verbatim, the ratios, the model, and the `design_id`.
- Pass the approved output's `file_id` in `reference_images` (images) when editing a still. For video, use the original clip in a supported editor. An image start frame cannot preserve the original motion or audio.
- Regenerate only the ratio or the clip that needs the change.

## 7. Check the output

Compare each delivered file with the brief: ratio, real pixel dimensions, duration, text, and product fidelity. Generated video can come back near the requested ratio or a frame long. Crop or trim only when the subject, captions, and audio survive, and say what changed.

## 8. Retry safety

Generation can cost credits. Use a completed result immediately. Some requests return a background job or a pending operation.

- Keep each request's returned job or operation ID. Send only supported fields. If a submission timed out with no ID, explain the risk of a second charge. Resubmit only with the user’s agreement.
- Before calling a generation tool again for the same request, check for a pending or finished job (`tool_job_read` with `background_job.job_id`, or `videos_status_check` with `operation_id`). A timeout or a slow reply is not a failure.
- After an argument-validation error, read the descriptor again and fix the arguments. Never resend the same arguments.
- A message that only acknowledges ("thanks", "great", "ok", 👍) is not a new request: reply briefly and do not generate.
- A message that repeats a request already carried out points to the existing output. Generate again only when the user asks for new variants.
