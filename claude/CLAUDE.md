# Instructions for AI Coding Assistant

## Language

Word choice follows the `terms` skill, in chat, code comments, UI text and docs: general CS and industry terms, not codebase-only names; in Korean, Sino-Korean technical terms or English, not native Korean words (판 → 버전); no em dash.

## Code Style

Write code comments and log messages in English, even when the conversation is in Korean.
Keep the code thin: avoid redundant boilerplate and overengineering.

## Configuration

Centralize configuration variables (`config.py` or `config.ts`).
Prefer code constants over environment variables; use environment variables only for secrets and deployment settings.
Name environment variables like a config path, from general to specific: `SYSTEM_GROUP_INSTANCE_TYPE`, so related variables share a prefix.
Keep the type word last (`_URL`, `_TOKEN`, `_KEY`, `_ID`) and put the instance in the middle: `CHAT_WEBHOOK_MAIN_URL`, `CHAT_WEBHOOK_CONSTRUCTION_URL`, not `CHAT_CONSTRUCTION_WEBHOOK_URL`.
Give every instance a name, including the default one (`CHAT_WEBHOOK_MAIN_URL`, not `CHAT_WEBHOOK_URL`).
Keep names that a tool or platform defines (`ANTHROPIC_API_KEY`, `DATABASE_URL`, `PORT`).
If an existing name breaks these rules, suggest a rename instead of renaming it on your own.

## What stays in the chat

The user talks informally in chat. Never carry what they say in passing into commits, commit messages, code comments, docs, PRs or issues: complaints, opinions about people, contracts, sales, customer relations, pay, or other internal business.
Write only the technical facts the work needs, and do not hint at the rest ("for business reasons", "as the user complained").
If you are not sure whether something may be written down, leave it out and ask in chat.

## Git

Multiple agents work on the same worktree in parallel, so commit only your own changes.
When your work is done, commit it immediately.
Ask the user before every `git push`.
Run `git add` and `git commit` in a single shell command, and pass your paths to `git commit` too so files other agents staged stay out: `git add src/components && git commit -m "feat(ui): UI changes" -- src/components`.
Do not amend previous commits; when a fix is needed, create a new commit.
