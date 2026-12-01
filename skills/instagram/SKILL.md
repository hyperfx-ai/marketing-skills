---
name: instagram
description: Manage Instagram professional accounts via the Hyper MCP — publish photos, Reels, Stories, and carousels; moderate comments and mentions; send Direct Messages; pull account and media insights. Uses the Instagram API with Instagram Login (Business Login). Use when the user mentions Instagram posts, Reels, Stories, carousels, IG DMs, Instagram comments, mentions, profile, or analytics. For paid Instagram advertising, use `meta-ads`.
requires_toolkits:
  - instagram_toolkit
icon: instagram
short_description: Publish photos, Reels, Stories, and carousels, moderate comments, send DMs, and pull insights.
---

# Instagram

Complete skill for managing Instagram professional accounts through the Instagram API with Instagram Login (Business Login). Covers content publishing, messaging, comment moderation, insights, and profile management.

## Out of scope — defer to other skills

| Request | Send them to |
| --- | --- |
| Paid Instagram / Facebook ads, boosting a post, Advantage+ | `meta-ads` |
| Competitor ad research from the Meta Ad Library | `meta-ads-library` |
| TikTok publishing | `tiktok` |
| LinkedIn document or carousel posts | `linkedin` |

## Requirements

- **Hyper MCP installed and connected.** [https://app.hyperfx.ai/mcp](https://app.hyperfx.ai/mcp)
- **Instagram integration connected** at [https://app.hyperfx.ai/apps](https://app.hyperfx.ai/apps) — this skill uses the **Instagram API with Instagram Login** (NOT the older Instagram Graph API via Facebook Login).

If `instagram_user_profiles_get` is not found, the integration to connect is Instagram.

### How to run the tools in this skill

Every tool in this skill is named by its canonical tool name. Run it with the call your surface gives you:

| Surface | Find a tool | Run it |
| --- | --- | --- |
| Hyper chat | Call the tool by its name; `search_tools(queries=["<provider> <action>"])` shows its parameters | `<name>(...)` |
| MCP client (Claude, Cursor, Codex, ChatGPT) | `search("<what you want to do>")`, then `describe("<name>")` | `call_read("<name>", {...})`, `call_write` or `call_destructive`: the one that `describe` names in `call_with` |
| Hyper CLI | `hyperai search "<what you want to do>"`, then `hyperai describe <name>` | `hyperai call <name> --json '{...}'` |

If a tool is not found: in Hyper chat, find its toolkit id with `discover_toolkits` and pass it to `enable_toolkit`. On an MCP client or the CLI, tell the user which integration to connect in Hyper.

## Tool surface

| Tool group | Tools |
| --- | --- |
| Account | `instagram_user_profiles_get`, `instagram_users_get` *(the profile of a person who messaged or commented, by their Instagram-scoped ID; `fields` from `name,username,profile_pic,follower_count,is_user_follow_business,is_business_follow_user`, all six when you pass none)* |
| Publishing | `instagram_media_containers_create`, `instagram_container_status_check`, `instagram_media_publish`, `instagram_publishing_limits_check` |
| Media library | `instagram_media_list`, `instagram_media_get`, `instagram_media_children_list`, `instagram_stories_list`, `instagram_tagged_media_list`, `instagram_media_update` |
| Comments | `instagram_comments_list`, `instagram_comments_get`, `instagram_comment_replies_list`, `instagram_comments_send`, `instagram_comments_reply`, `instagram_comments_update`, `instagram_comments_delete` |
| Direct Messages | `instagram_conversations_list`, `instagram_conversation_messages_get`, `instagram_messages_get`, `instagram_messages_send`, `instagram_message_attachments_upload` |
| Messaging setup | `instagram_messenger_profiles_get`, `instagram_messenger_profiles_set`, `instagram_messenger_profiles_delete`, `instagram_welcome_message_flows_list`, `instagram_welcome_message_flows_save`, `instagram_welcome_message_flows_delete` |
| Webhooks | `instagram_webhook_subscriptions_list`, `instagram_webhooks_subscribe`, `instagram_webhook_subscriptions_delete` |
| Insights | `instagram_account_insights_get`, `instagram_media_insights_get` |

## How the arguments work

- Each tool takes the IDs of its path as top-level arguments: `ig_media_id`, `ig_comment_id`, `ig_container_id`, `conversation_id`, `message_id`, `ig_scoped_id`.
- Query values are strings. A list in a query is one comma-separated string: `fields="id,caption,timestamp"`, `metric="reach,likes"`.
- Each list read takes `limit`, `after` and `before`: `instagram_media_list`, `instagram_stories_list`, `instagram_tagged_media_list`, `instagram_media_children_list`, `instagram_comments_list`, `instagram_comment_replies_list`, `instagram_conversations_list`. For the next page, pass `after` from `paging.cursors.after` of the last page; for the page before, pass `before` from `paging.cursors.before`. Read until the response has no `paging.next`.
- `instagram_conversations_list` reads Instagram conversations; it sends `platform="instagram"` when you pass none.
- A write takes its values in `body`, an object: `instagram_comments_send(ig_media_id="...", body={"message": "Great post!"})`.
- The connected account fills `ig_user_id`. Never pass it; a value you pass is replaced.

## Critical Rules

> **CRITICAL**: This toolkit uses the **Instagram API with Instagram Login** (not the older Instagram Graph API via Facebook Login), version v27.0. Metric names and available fields differ from the older API. Always use the metric names documented in this skill.

> **CRITICAL**: The `engagement` metric does NOT exist in this API. Use individual metrics like `likes`, `comments`, `shares`, `total_interactions` instead.

> **CRITICAL**: The `impressions` metric is NOT valid for account-level insights. Use `reach` or `views` instead.

> **CRITICAL**: Content publishing uses a two-step container workflow: (1) create a media container, (2) publish it. `instagram_media_publish` waits up to 90 seconds for the container to finish processing and refuses a container that failed.

> **CRITICAL**: Instagram DM responses must be sent within 24 hours of the user's last message (standard messaging window). The Human Agent tag extends this to 7 days if approved.

> **IMPORTANT**: Publishing rate limit is 100 API-published posts per 24-hour rolling window. Carousels count as 1 post. Always call `instagram_publishing_limits_check` before bulk publishing.

> **CRITICAL**: Do NOT send `location_id` on a container unless the user explicitly provides a verified Facebook Page ID. This integration uses Instagram Business Login, which cannot look up or validate location IDs. A guessed ID causes a 400 error (`Param location_id is not a valid location page ID`).

> **CRITICAL**: When passing media URLs (`image_url`, `video_url`, `cover_url`, an attachment `url`) to any Instagram tool, use the URL **exactly as returned** by the source tool — most commonly the `url` field from `read_file` or `display_file`. Do NOT:
> - Reconstruct or shorten the URL.
> - Drop, change, or invent any query parameters (signatures, timestamps, etc.).
> - Substitute a different host.
> - Copy a URL from memory or transcribe it character-by-character — call `read_file` again instead.
>
> Hyper-hosted CDN URLs on a container are automatically resized and re-signed for Meta when needed, so just hand them through verbatim. A single-character corruption in a presigned signature causes Meta to return a misleading `9004 / 2207052: Only photo or video can be accepted as media type` error.

## Phase 1: Account Lookup (optional)

### Get the connected account's profile

```python
instagram_user_profiles_get(
    fields="user_id,username,name,account_type,profile_picture_url,followers_count,follows_count,media_count,biography,website",
)
```

Call it only when you need profile details to show the user; the other tools resolve the account themselves.

## Phase 2: Content Publishing

### Publishing workflow

1. **Create a media container** (photo, reel, story, or carousel) with `instagram_media_containers_create`.
2. **Publish it** with `instagram_media_publish`. It waits for the container to finish processing.
3. **Verify** by listing recent media.

If the publish wait runs out on a long video, call `instagram_container_status_check(ig_container_id="<container_id>")` once with the exact container ID and end your turn. It waits up to 90 s in the background and its `status_code` arrives as a message. On `FINISHED`, publish the same container ID. On `IN_PROGRESS`, call it again, at most 4 calls in all, then report the post as unpublished with its container ID. On `ERROR` or `EXPIRED`, stop.

### Single photo post

```python
instagram_media_containers_create(body={
    "image_url": "https://example.com/photo.jpg",   # Public JPEG URL, max 8MB
    "caption": "Your caption here #hashtag",
    "alt_text": "Accessibility description",
})
# Returns {"id": "<container_id>"}

instagram_media_publish(body={"creation_id": "<container_id>"})
```

### Reel (short-form video)

```python
instagram_media_containers_create(body={
    "media_type": "REELS",
    "video_url": "https://example.com/video.mp4",   # Public MP4/MOV, max 300MB, 3s-15min
    "caption": "Reel caption #reels",
    "cover_url": "https://example.com/cover.jpg",   # Optional cover image
    "share_to_feed": True,
})

instagram_media_publish(body={"creation_id": "<container_id>"})
```

### Story (24-hour expiry)

```python
instagram_media_containers_create(body={
    "media_type": "STORIES",
    "image_url": "https://example.com/story.jpg",   # or "video_url" for a video story
})

instagram_media_publish(body={"creation_id": "<container_id>"})
```

Read the active stories with `instagram_stories_list(fields="id,media_type,media_url,timestamp")`.

### Carousel (2-10 items)

```python
# Step 1: create a child container for each image or video
instagram_media_containers_create(body={
    "image_url": "https://example.com/photo1.jpg",
    "is_carousel_item": True,
})
# Repeat for each image / video

# Step 2: create the carousel container with the list of child IDs
instagram_media_containers_create(body={
    "media_type": "CAROUSEL",
    "children": ["<child_id_1>", "<child_id_2>", "<child_id_3>"],
    "caption": "Carousel caption",
})

# Step 3: publish
instagram_media_publish(body={"creation_id": "<carousel_container_id>"})
```

### Content limits

| Type | Format | Max size | Duration |
| --- | --- | --- | --- |
| Photo | JPEG | 8MB | — |
| Reel | MP4 / MOV | 300MB | 3s – 15min |
| Story image | JPEG | 8MB | — |
| Story video | MP4 / MOV | 100MB | 3s – 60s |
| Caption | Text | 2200 chars | 30 hashtags, 20 @tags |
| Carousel | Mixed | 2 – 10 items | — |

## Phase 3: Comment Moderation

### Read comments

```python
instagram_comments_list(ig_media_id="<media_id>", fields="id,text,username,timestamp")
instagram_comment_replies_list(ig_comment_id="<comment_id>", fields="id,text,username")
```

### Post a comment

```python
instagram_comments_send(ig_media_id="<media_id>", body={"message": "Great post!"})
```

### Reply to a comment

```python
instagram_comments_reply(ig_comment_id="<comment_id>", body={"message": "Thanks!"})
```

### Moderate comments

```python
# Hide spam / inappropriate comments (hide=False shows it again)
instagram_comments_update(ig_comment_id="<comment_id>", body={"hide": True})

# Delete a comment (only the media owner can delete)
instagram_comments_delete(ig_comment_id="<comment_id>")

# Turn comments off / on for a post
instagram_media_update(ig_media_id="<media_id>", body={"comment_enabled": False})
```

### Respond to mentions

Mentions appear as comments on your media. Reply to them with `instagram_comments_reply`, using the comment ID from `instagram_comments_list`.

## Phase 4: Direct Messages (CRM)

### List conversations

```python
instagram_conversations_list(platform="instagram")
```

### Read messages

```python
# Get the messages of a conversation
instagram_conversation_messages_get(conversation_id="<conversation_id>", fields="messages{id,from,message,created_time}")

# Get one message (only the 20 most recent are queryable)
instagram_messages_get(message_id="<message_id>", fields="id,from,to,message,created_time")
```

### Send messages

```python
# Text message
instagram_messages_send(body={
    "recipient": {"id": "<recipient_igsid>"},   # From the message's 'from' field
    "message": {"text": "Thanks for reaching out!"},
})

# Media attachment (image, video, audio, or file)
instagram_messages_send(body={
    "recipient": {"id": "<recipient_igsid>"},
    "message": {"attachment": {"type": "image", "payload": {"url": "https://example.com/photo.jpg"}}},
})

# Share a published post via DM (must be your own post)
instagram_messages_send(body={
    "recipient": {"id": "<recipient_igsid>"},
    "message": {"attachment": {"type": "MEDIA_SHARE", "payload": {"id": "<media_id>"}}},
})

# React to a message
instagram_messages_send(body={
    "recipient": {"id": "<recipient_igsid>"},
    "sender_action": "react",
    "payload": {"message_id": "<message_id>", "reaction": "love"},
})
```

### Messaging constraints

- The recipient must have initiated the conversation first.
- 24-hour response window from the user's last message (7 days with the Human Agent tag).
- Text messages: UTF-8, max 1000 bytes.
- Media limits: images (PNG / JPEG, 8MB), videos (MP4 / OGG, 25MB), audio (AAC / WAV, 25MB), files (PDF, 25MB).

## Phase 5: Analytics & Insights

### Account-level insights

```python
instagram_account_insights_get(
    metric="reach,profile_views,accounts_engaged,total_interactions",
    period="day",
    metric_type="total_value",
)
```

Most account metrics need `metric_type="total_value"`; `reach` and `follower_count` also take `metric_type="time_series"`. `breakdown` splits a `total_value` answer, for example by `media_product_type`, `follow_type` or `contact_button_type`:

```python
instagram_account_insights_get(
    metric="views",
    period="day",
    metric_type="total_value",
    breakdown="media_product_type",
)
```

Demographic metrics take `period="lifetime"`, `metric_type="total_value"`, a `timeframe` (`this_week`, `this_month`, `last_14_days`, `last_30_days`, `last_90_days`, `prev_month`) and a `breakdown` of `age`, `city`, `country` or `gender`:

```python
instagram_account_insights_get(
    metric="follower_demographics",
    period="lifetime",
    metric_type="total_value",
    timeframe="last_30_days",
    breakdown="country",
)
```

`instagram_account_insights_get` also takes `since` and `until`, as Unix timestamps, for a range of dates. It sends `period="day"` when you pass none:

```python
instagram_account_insights_get(
    metric="reach,views",
    period="day",
    since="1764374400",
    until="1764979200",
)
```

> **Note:** Some metrics (`profile_views`, `total_interactions`, demographic metrics) require `instagram_business_manage_insights` permission and a **Business** account — they will be silently omitted for Creator accounts. If a metric is missing from the response, check the `account_type` that `instagram_user_profiles_get` returns.

**Valid account metrics:**

| Metric | Description |
| --- | --- |
| `reach` | Unique accounts that saw any content. |
| `follower_count` | Daily change in followers (`period="day"`). |
| `website_clicks` | Clicks on the website link in the profile. |
| `profile_views` | Profile page views. |
| `online_followers` | Followers online at a given time. |
| `accounts_engaged` | Unique accounts that interacted. |
| `total_interactions` | Total likes, comments, shares, saves, replies. |
| `likes` | Total likes across all content. |
| `comments` | Total comments across all content. |
| `shares` | Total shares across all content. |
| `saves` | Total saves across all content. |
| `replies` | Total replies (stories / messages). |
| `follows_and_unfollows` | Net follower changes. |
| `profile_links_taps` | Taps on profile links. |
| `views` | Total content views. |
| `engaged_audience_demographics` | Demographics of the engaged audience. |
| `reached_audience_demographics` | Demographics of the reached audience. |
| `follower_demographics` | Demographics of followers. |

**Invalid account metrics:** `impressions`, `email_contacts`, `phone_call_clicks`, `text_message_clicks`, `get_directions_clicks`.

### Media-level insights

```python
instagram_media_insights_get(
    ig_media_id="<media_id>",
    metric="reach,likes,comments,saved,shares,total_interactions",
)
```

- **Common metrics (all non-Story media):** `reach`, `saved`, `likes`, `comments`, `shares`, `total_interactions`, `views`.
- **Reel-only extras** (auto-stripped for non-Reels): `ig_reels_avg_watch_time`, `ig_reels_video_view_total_time`, `clips_replays_count`, `ig_reels_aggregated_all_plays_count`.
- **Story-only metrics:** `reach`, `replies`, `follows`, `navigation`, `profile_visits`, `profile_activity`, `views`.

> **Tip:** When unsure if media is a Reel, just use the common metrics. When Meta refuses Reel-only metrics on other media, the tool reads again without them.

**Invalid media metrics:** `engagement`, `impressions`, `plays`, `saves` — for media use `saved` (not `saves`; `saves` is account-level only).

### Period values

| Period | Description |
| --- | --- |
| `day` | Daily breakdown. |
| `week` | Weekly breakdown. |
| `days_28` | 28-day breakdown. |
| `month` | Monthly breakdown. |
| `lifetime` | All time (for demographic metrics and `online_followers`). |

## Phase 6: Media & Story Management

### Browse media library

```python
# List recent posts
instagram_media_list(fields="id,caption,media_type,permalink,timestamp,comments_count,like_count")

# Get details of a specific post
instagram_media_get(ig_media_id="<media_id>", fields="id,caption,media_type,media_url,permalink,timestamp")

# Get carousel children
instagram_media_children_list(ig_media_id="<carousel_media_id>", fields="id,media_type,media_url")

# List active stories (24h window)
instagram_stories_list(fields="id,media_type,timestamp")

# Get media the account is tagged in
instagram_tagged_media_list(fields="id,caption,permalink,username")
```
