---
name: hyper-cli
description: Use the Hyper CLI to run Hyper marketing skills from a terminal. Use when the user wants to use `hyperai`, turn a tool name from a skill into a CLI command, inspect live tool schemas, switch connected accounts, or run marketing tools outside an MCP-native agent host.
icon: hyper
short_description: Call any Hyper platform tool from the terminal with the hyper CLI.
---

# Hyper CLI

Use `hyperai` to run any marketing skill from a terminal. This page only says how a skill's tool names map to the CLI. The CLI prints its own full and current instructions:

```bash
hyperai docs skills cli
```

Read that output before your first call. When it disagrees with this page, follow the CLI.

## Requirements

- **Hyper MCP configured for the workspace.** [https://app.hyperfx.ai/mcp](https://app.hyperfx.ai/mcp)
- **Required integrations connected** at [https://app.hyperfx.ai/apps](https://app.hyperfx.ai/apps). The sibling marketing skill lists which integrations it needs.
- **Hyper CLI installed and signed in.** Verify with `hyperai info`.

If `hyperai info` fails, stop and ask the user to run `hyperai auth login`. If a command on this page is missing, run `hyperai update`.

## Tool names: write separate words

A skill names each tool once, by its canonical name, such as `gmail_messages_send`. The CLI refuses that form after `hyperai call` and `hyperai describe`. Write a space for each underscore: `hyperai call gmail messages send`. Only the tool name changes. Keep the underscores in the JSON arguments.

A few tools have another name on the CLI, so the CLI does not find the words, or lists a group of tools instead. Then look the tool up by its canonical name:

```bash
hyperai search "meta_ads_adaccount_list" --json
```

Take the result whose `tool_name` is exactly the name in the skill, and run its `call_command`. It is not always the first result. If no result has that `tool_name`, the workspace does not have the tool: tell the user which integration to connect.

## The four commands

| Need | Command |
| --- | --- |
| Confirm sign-in and workspace | `hyperai info` |
| Find a tool | `hyperai search "<what you want to do>"` |
| Read a tool's input schema | `hyperai describe <tool name in separate words> --parameters` |
| Run a tool | `hyperai call <tool name in separate words> --json '{...}'` |

## Connected accounts

| Need | Command |
| --- | --- |
| List the connected accounts of a toolkit | `hyperai connections list gmail` |
| Set the account for later calls | `hyperai connections use gmail <connection>` |
| Use another account for one call | add `--auth-id <connection>` to `hyperai call` |

These are CLI commands. The `connections_list` and `connections_use` tools are for Hyper chat and MCP clients.

## Arguments and output

- Pass arguments as one JSON object with `--json`. The CLI validates them against the tool's schema before it calls.
- When a call fails with an argument error, read the tool's input schema. Do not retry the same arguments.
- Add `--output json` when you or a program will parse the result.
- Never run a tool that writes, sends or spends without the user's confirmation.

## Workspace skills

A workspace can hold its own skills, with the company's names, rules and approvals. Read them live before an advertising or campaign task:

```bash
hyperai call skills list --source workspace
hyperai call files read /skills/<slug>/SKILL.md
```

`hyperai init` installs them for the coding agents on this machine. An installed copy goes stale until `hyperai skills update` runs.

## Example

```bash
hyperai info
hyperai search "send an email"
hyperai describe gmail messages send --parameters
hyperai call gmail messages send --json '{"to": "jane@example.com", "subject": "Hello", "body": "Hi Jane"}'
```

## Out of scope

| Need | Skill |
| --- | --- |
| What to send, to whom, in which sequence | the marketing skill that owns the job, for example `cold-email-outreach` |
| MCP client setup | the Hyper MCP page at [https://app.hyperfx.ai/mcp](https://app.hyperfx.ai/mcp) |
