# Partnership Ads

Use this workflow for Meta Partnership Ads, branded-content ads, creator-post
promotion, and Instagram Partnership Ad codes. These tools use the Meta Ads
integration in Hyper; they do not use the separate Instagram organic
publishing toolkit or publish an organic post to the advertiser's profile.
For a post published by the advertiser's own Instagram account, use
[instagram-post-boost.md](instagram-post-boost.md) instead.

## Requirements and permissions

Confirm the user has selected the intended Meta ad account, Facebook Page, and
Instagram professional account.

Before any Partnership Ads workflow, call `meta_ads_partnership_readiness_check`
(no arguments, read-only). It reads the connected token's grants and returns
`ready`, `missing`, `declined`, and `granted`. It checks `ads_management`,
`business_management`, `instagram_basic`,
`instagram_branded_content_ads_brand`, `facebook_branded_content_ads_brand`,
`pages_show_list`, `pages_read_engagement`, and `pages_manage_ads`.

- `ready: true` with an empty `missing` list: continue.
- `ready: false`: stop. Report the `missing` and `declined` permissions and
  tell the user to reconnect Meta Business in Hyper and accept them. Do not
  call discovery, validation, or create tools until a new check returns
  `ready: true`.
- `success: false`: report its `error` and stop.

Reading user comments on managed Page posts additionally requires
`pages_read_user_content`, which the readiness check does not cover.

If a later call still returns a permission error, run the readiness check again
and report the result. Do not switch to the Instagram toolkit.

## Pick the correct workflow

| Source | Validate | Create |
| --- | --- | --- |
| Existing Facebook creator post | `meta_ads_partnership_existing_post_validate` | `meta_ads_partnership_existing_post_create` |
| Existing Instagram creator media | `meta_ads_partnership_existing_post_validate` | `meta_ads_partnership_existing_post_create` |
| Instagram Partnership Ad code | `meta_ads_partnership_existing_post_validate` | `meta_ads_partnership_existing_post_create` |
| Newly uploaded image or video | `meta_ads_partnership_ad_validate` | `meta_ads_partnership_ad_create` |

Never send an existing post or ad code to `meta_ads_partnership_ad_validate` or
`meta_ads_partnership_ad_create`. Those tools build a new creative and require
exactly one ad-account media reference: `image_hash` or `video_id`. Never send
an `image_hash` or `video_id` to the existing-post tools; they take
`source_post_id` or `partnership_ad_code`.

## Identity invariant

The creator is the publishing identity. The advertiser is the sponsor:

```text
creator Facebook Page       -> object_story_spec.page_id
creator Instagram account   -> object_story_spec.instagram_user_id
advertiser Facebook Page    -> facebook_branded_content.sponsor_page_id
advertiser Instagram account-> instagram_branded_content.sponsor_id
```

Do not infer IDs from similar names. Resolve them from the connected brand
assets and Partnership Ads content discovery, then show both identities to the
user before creation. Stop if the discovered creator or sponsor differs from
the user's intended accounts.

## Discover partners and content

1. Resolve the brand's ad account, Page, and Instagram account with the normal
   discovery tools.
2. Optionally call `meta_ads_partnership_ad_partners_list` with the brand's
   Instagram Graph ID or username. It returns creator relationships authorized
   for that brand; it is not a directory of every creator.
3. Call `meta_ads_partnership_advertisable_content_list` with at least the
   brand Facebook Page or Instagram account. Use one exact lookup when the user
   supplies it:
   - `content_ids`
   - `permalinks`
   - `ad_codes`
4. Do not combine an exact lookup with partner filters or `after`. Do not send
   more than one exact-lookup type in the same request.
5. Display the selected content's creator, platform, content ID, permalink,
   media type, and the matching entry in `partnership_info`. Check its
   `ad_eligibility`, `permission_status`, and `tagged_partner` against the intended sponsor.

An empty broad listing does not prove a known post or ad code is unusable. Retry
once with the exact content ID, permalink, or code. Do not fall back to the
deprecated `branded_content_advertisable_medias` or old
`partnership-ads-advertisable-content` Page edge; use this discovery tool.

Compare status values case-insensitively. The normal existing-post path has
`ad_eligibility` of `ad_ready` or `eligible` and `permission_status` of `authorized`. A
valid Instagram Partnership Ad code is post-level authorization, so lack of an
account-wide partner relationship does not by itself invalidate that code.
Meta validation remains authoritative.

## Existing post or Instagram ad-code flow

1. Discover the exact content first. Preserve the creator and sponsor IDs from
   the returned item.
2. Resolve the selected ad set and show its ad account, campaign, objective,
   destination type, and status.
3. Build the validation call:
   - Facebook: pass `platform="facebook"`, the composite post ID as
     `source_post_id`, and the creator/brand Page IDs.
   - Instagram media: pass `platform="instagram"`, its media ID as
     `source_post_id`, and the discovered Instagram identities.
   - Instagram ad code: pass `platform="instagram"`,
     `partnership_ad_code`, `creator_instagram_user_id`, `brand_page_id`, and
     `brand_instagram_user_id`.
   - Leave `ad_format` at its default `1` (creator and brand handles) unless
     the user asks for another identity header: `2` is creator only, `3` is
     Instagram-only dynamic identity.
4. For a website/Traffic ad set, pass the user-approved `destination_url` and
   `call_to_action_type` to both validation and creation. Do not invent a URL
   or silently switch ad sets to avoid this requirement.
5. Call `meta_ads_partnership_existing_post_validate`. This is read-only.
6. Show its review summary and Meta validation result. Continue only if the
   identities, content, destination, ad account, campaign, and ad set match the
   user's request.
7. Only when the user requested creation and approved the review, call
   `meta_ads_partnership_existing_post_create` with the same reviewed values.
8. Report the returned ad ID, creative ID, and `PAUSED` status. Fetch a preview
   with `meta_ads_ad_previews_get(creative_ids=[creative_id])` before any later
   activation.

If creation fails with `Instagram Video Must Be Uploaded To Facebook`, ask the
user to approve `meta_ads_partnership_video_upload` with the ad account and the
same `partnership_ad_code` or Instagram media ID (`source_instagram_media_id`).
It registers the creator's video in the ad account without the source file.
Then validate again before you retry creation. Do not use it for new media.

The ad code authorizes paid promotion of the creator's content. Passing it does
not activate anything and does not publish the post to the advertiser's
Facebook or Instagram feed.

## New uploaded-media flow

1. Upload the approved asset to the selected ad account with
   `meta_ads_ad_images_upload` or `meta_ads_ad_videos_upload` and capture its
   `image_hash` or `video_id`.
2. Select an authorized creator relationship with
   `meta_ads_partnership_ad_partners_list`.
3. Show and verify the creator Page/Instagram identity, advertiser sponsor
   Page/Instagram identity, destination, ad account, campaign, and ad set.
4. Call `meta_ads_partnership_ad_validate` with exactly one of `image_hash` or
   `video_id`, plus `destination_url`, `message`, `headline`, the CTA, and the
   verified identities (`creator_page_id` is required). If the asset also has a
   9:16 rendition, pass it as `vertical_image_hash` or `vertical_video_id`.
5. Show the validation review. Only when the user requested creation and
   approved the review, call `meta_ads_partnership_ad_create` with the same
   reviewed values and an `ad_name`.
6. Report the ad ID, creative ID, and `PAUSED` status. Fetch a preview with
   `meta_ads_ad_previews_get(creative_ids=[creative_id])` before any later
   activation.

## Prelaunch review

Before any create call, present a compact review containing:

- source post/ad code or uploaded asset
- creator Page and Instagram IDs
- sponsor Page and Instagram IDs
- ad account, campaign, and ad set names/IDs
- objective and destination type
- destination URL, CTA, and tracking tags
- partnership permission and eligibility status

Meta's validate-only operation checks payload validity, authorization, and
account compatibility. It does not understand whether the person, league,
product, or subject shown in the creative belongs to the intended advertiser.
Inspect the creative/source content and compare it with the user's brief and
selected sponsor. If the content cannot be inspected, say so and require the
user to verify it. Stop on any content/account mismatch.

Both create tools and `meta_ads_partnership_video_upload` require approval in
Hyper chat and Tasks, but a CLI call runs at once. On every surface, get the
user's explicit approval of this review before the call.

Successful create calls always return a `PAUSED` ad. Do not activate it unless
the user explicitly approves after reviewing the preview.

## Partial failures

Creation happens in two stages: creative, then ad. If the response has
`creative_created: true` and `ad_created: false`, do not call the operation a
success. Report the preserved `creative_id`. Ask for explicit approval before
deleting that orphan with `meta_ads_creative_delete` or before retrying with
changed inputs.

Common routing errors:

- `Provide exactly one of image_hash or video_id`: an existing post/ad code was
  sent to a new-media tool, or uploaded media is missing.
- `Call to Action Required`: supply the approved destination URL and CTA
  required by the selected website/Traffic ad set.
- `Unknown path components` or an endpoint-deprecation error: use
  `meta_ads_partnership_advertisable_content_list`; do not construct Graph API
  paths manually.

## Managed Page content

`meta_ads_page_posts_list` lists feed posts from a Facebook Page managed by the
connected user. After the user selects a post, `meta_ads_page_post_comments_list`
displays user-generated comments. Both are read-only. These tools support Page
management and should not be used as substitutes for Partnership Ads content
discovery.
