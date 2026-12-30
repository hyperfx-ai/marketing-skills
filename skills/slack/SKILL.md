---
name: slack
description: Slack messaging, file sharing, Block Kit formatting, canvases, and channel management. Use when the user wants to send Slack messages, post rich Block Kit layouts, share files, read or edit Slack canvases, react, or manage channels and members.
use_cases:
  - Send messages in Slack channels
  - Upload and share files in Slack
  - Share generated images in Slack
  - Format messages with Block Kit
  - Manage Slack channels and threads
  - Search Slack messages
  - Read and edit Slack canvases
triggers:
  - slack
  - channel
  - message
  - schedule a Slack message
  - Slack DM
  - upload file
  - block kit
  - slack canvas
requires_toolkits:
  - slack_toolkit
suggested_toolkits: []
icon: slack
short_description: Send Slack messages, share files and images, and work with channels and threads.
---

# Slack Messaging

This skill provides comprehensive guidance for Slack messaging, file sharing, and formatting.

## Requirements

- **Hyper MCP installed and connected.** [https://app.hyperfx.ai/mcp](https://app.hyperfx.ai/mcp)
- **Slack integration** enabled at [https://app.hyperfx.ai/apps](https://app.hyperfx.ai/apps).

### How to run the tools in this skill

Every tool in this skill is named by its canonical tool name. Run it with the call your surface gives you:

| Surface | Find a tool | Run it |
| --- | --- | --- |
| Hyper chat | Call the tool by its name; `search_tools(queries=["<provider> <action>"])` shows its parameters | `<name>(...)` |
| MCP client (Claude, Cursor, Codex, ChatGPT) | `search("<what you want to do>")`, then `describe("<name>")` | `call_read("<name>", {...})`, `call_write` or `call_destructive`: the one that `describe` names in `call_with` |
| Hyper CLI | `hyperai search "<what you want to do>"`, then `hyperai describe <name in separate words>` | `hyperai call <name in separate words> --json '{...}'` |

If a tool is not found: in Hyper chat, find its toolkit id with `discover_toolkits` and pass it to `enable_toolkit`. On the CLI, first run `hyperai search "<name>" --json` and use the `call_command` of the result whose `tool_name` matches: some tools have another name there. If there is no match, or on an MCP client, tell the user which integration to connect in Hyper.

## When NOT to Respond

Return ONLY the text `[NO_RESPONSE]` (nothing else) in these situations:

1. **Message mentions another user, not you**: If the user mentions another person (e.g., `@John` or `@SomeOtherBot`) and the message is directed at that person, not you.
2. **User explicitly asks to be ignored**: If the user says something like "ignore this", "don't respond", or similar.
3. **Message is clearly not for you**: If the conversation is between other users and doesn't require your input.
4. **Simple acknowledgments between users**: Messages like "thanks", "ok", "got it" directed at another person.

**IMPORTANT**:
- When you decide not to respond, return ONLY the exact text `[NO_RESPONSE]` with nothing before or after it.
- When in doubt, respond. It's better to be helpful than to stay silent when someone needs you.
- If someone mentions you by name or asks you a direct question, always respond.
- In DMs (direct messages), always respond unless explicitly asked not to.

## File Sharing - Critical Rules

**CRITICAL**: Files can ONLY be shared in Slack via upload. URLs and file paths do NOT render as viewable content in Slack.

- Use `slack_files_upload` to share any file in Slack
- Always upload to both the channel AND thread you are responding in, unless requested otherwise
- The `slack_files_upload` tool accepts a `file_id` parameter for files already stored in the system

### Sharing Generated Images

When you generate an image (e.g., via `images_generate`), the result includes a `file_id`. This image is NOT automatically displayed in Slack. You MUST explicitly upload it:

1. Generate the image using the image generation tool
2. Note the `file_id` from the result
3. Call `slack_files_upload` with that `file_id`, the current channel id as `channels`, and `thread_ts`

**Example workflow:**
- User asks: "Generate an image of a sunset"
- You call the image generation tool, which returns `file_id: "abc123"`
- You then call `slack_files_upload(channels="C...", file_id="abc123", thread_ts="...")`
- Now the image appears in Slack

Do NOT just say "Here's your image" without uploading it. The user will see nothing.

### Sharing Other Files

For any file you want to share (documents, CSVs, etc.), use `slack_files_upload` with either:
- `file_id`: For files already in the system. The tool takes no file path.
- `content`: For text content to upload as a file

## Message Formatting

### Replies inside a Slack conversation

When a Slack direct message or thread runs you, your reply reaches that thread by itself. Hyper streams it while you write, or posts it as one message when you finish.

- Write the reply in standard Markdown. Slack cannot stream Block Kit, and the reply cannot hold it.
- Never send the reply again with a Slack tool.
- Show a list of entities (ads, campaigns, channels, tasks) as a Markdown table in the reply: the name, the id, and the numbers asked for, at most 20 rows. Say how many rows you left out.
- When the user explicitly asks for interactive elements such as buttons, post them with `slack_messages_send_block_kit` in the same thread, with a one-line `text`. Then say in one line that you posted them. Do not repeat their content in the reply.

The rest of this section applies to messages that you send with Slack tools.

### When to Use Plain Text vs Block Kit
- **Simple messages**: Use plain markdown text via `slack_messages_send` or `slack_threads_replies_send`
- **Tables, lists, structured data**: Use Block Kit `rich_text` blocks via `slack_messages_send_block_kit`
- **Messages over 3000 characters**: Use `slack_messages_send_large`

### Slack Markdown
Slack uses a simplified markdown:
- `*bold*` (single asterisks, not double)
- `_italic_`
- `~strikethrough~`
- `` `code` `` for inline code
- ` ```code block``` ` for code blocks
- `<url|display text>` for links (NOT `[text](url)`)

### Block Kit Rich Text

Block Kit's `rich_text` block provides flexible formatting:

**Available Elements:**
- `rich_text_section`: Single line of text with inline formatting
- `rich_text_list`: Bulleted or ordered lists (`style: "bullet"` or `style: "ordered"`)
- `rich_text_quote`: Quote blocks with vertical bar styling

**Element Types Within Sections:**
- `text`: Plain or styled text (supports `bold`, `italic`, `strike`, `code`)
- `link`: Hyperlinks with optional display text
- `emoji`: Emoji by name
- `user`: User mentions
- `channel`: Channel mentions

**Bulleted List Example:**
```json
{
    "type": "rich_text",
    "elements": [
        {
            "type": "rich_text_list",
            "style": "bullet",
            "elements": [
                {
                    "type": "rich_text_section",
                    "elements": [{"type": "text", "text": "First item"}]
                },
                {
                    "type": "rich_text_section",
                    "elements": [{"type": "text", "text": "Second item"}]
                }
            ]
        }
    ]
}
```

**Ordered List:** Use `"style": "ordered"` instead of `"bullet"`.

**Nested Lists:** Use the `indent` property:
```json
{
    "type": "rich_text_list",
    "style": "ordered",
    "indent": 1,
    "elements": [...]
}
```

**Inline Styling:**
```json
{
    "type": "text",
    "text": "Bold text",
    "style": {"bold": true}
}
```
Available styles: `bold`, `italic`, `strike`, `code`

**Links in Text:**
```json
{
    "type": "rich_text_section",
    "elements": [
        {"type": "text", "text": "Click "},
        {"type": "link", "text": "here", "url": "https://example.com"},
        {"type": "text", "text": " to continue"}
    ]
}
```

## Messaging Tools Quick Reference

| Action | Tool |
|--------|------|
| Send a message | `slack_messages_send` |
| Reply in a thread | `slack_threads_replies_send` |
| Upload/share a file | `slack_files_upload` |
| Send Block Kit message | `slack_messages_send_block_kit` |
| Send long message (>3000 chars) | `slack_messages_send_large` |
| Update a message | `slack_messages_update` |
| Delete a message | `slack_messages_delete` |
| Add a reaction | `slack_reactions_add` |
| Pin a message | `slack_messages_pin` |
| Search messages | `slack_messages_search` |
| Schedule a message | `slack_messages_schedule` |
| List scheduled messages | `slack_scheduled_messages_list` |
| Delete a scheduled message | `slack_scheduled_messages_delete` |
| Open a DM or group DM | `slack_conversations_open` |

### Scheduled Messages and DMs

- The Hyper app posts scheduled messages. Use `slack_messages_schedule`. Pass `post_at` as a future ISO 8601 time with the user's timezone offset or as Unix seconds. If you do not know the user's timezone, ask before you schedule. Slack schedules at most 120 days ahead.
- `slack_scheduled_messages_list` returns only pending messages scheduled by the Hyper app. Before deleting one, confirm the message with the user. A deleted scheduled message cannot come back.
- To message one person or a small group privately, open the conversation with `slack_conversations_open` (1 to 8 user IDs), then post with `slack_messages_send` to the returned channel ID.

## Slack Canvases

A Slack canvas is a document inside Slack. Its ID starts with `F`.

1. Read a canvas as Markdown with `slack_canvases_content_get`.
2. To change one part, find its section ID with `slack_canvases_sections_list`. Filter by heading type (`any_header`, `h1`, `h2`, `h3`), by other section types such as `list` or `table`, or by text.
3. Change the canvas with `slack_canvases_update`, one operation per call: `insert_at_start`, `insert_at_end`, `insert_before`, `insert_after`, `replace` (one section), `delete` (one section), or `rename`.
4. Create a canvas from Markdown with `slack_canvases_create`. By default it opens as a tab in the current Slack conversation. Outside Slack, pass the intended conversation ID as `channel_id`. Confirm the audience before creating the tab. Set `channel_canvas=true` only for the channel's own canvas.

If a canvas tool says the canvas scopes are missing, ask the user to reconnect Slack at [https://app.hyperfx.ai/apps](https://app.hyperfx.ai/apps). If it says the app cannot see the canvas, ask the user to share the canvas with the channel or with the Hyper app.

| Action | Tool |
|--------|------|
| Read a canvas | `slack_canvases_content_get` |
| Find section IDs | `slack_canvases_sections_list` |
| Create a canvas | `slack_canvases_create` |
| Edit a canvas | `slack_canvases_update` |

## Channel Management Quick Reference

| Action | Tool |
|--------|------|
| List channels | `slack_channels_list` |
| Get channel info | `slack_channels_get` |
| Create a channel | `slack_channels_create` |
| Set channel topic | `slack_channels_topic_update` |
| Set channel purpose | `slack_channels_purpose_update` |
| Invite users | `slack_channels_users_invite` |
| Get channel members | `slack_channels_members_list` |

## User Operations Quick Reference

| Action | Tool |
|--------|------|
| List workspace users | `slack_users_list` |
| Get user profile | `slack_users_profile_get` |
| Find user by email | `slack_users_search_by_email` |
| Get user presence | `slack_users_presence_get` |
| Set your status | `slack_users_status_update` |
| Create a reminder | `slack_reminders_create` |
