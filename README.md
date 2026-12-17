<p align="center">
  <img src="icon.png" width="112" alt="Kol icon">
</p>

<h1 align="center">Kol</h1>

<p align="center">
  <b>Talk instead of type. Leave every meeting with the summary and the to-dos already written.</b><br>
  Push-to-talk dictation and live meeting transcription for macOS. Kol means "voice" in Hebrew.
</p>

<p align="center">
  <img src="docs/session.png" width="820" alt="A recorded meeting in Kol: title, summary, to-dos and notes on the left, the transcript on the right">
</p>

## Why Kol

| The problem | What Kol does |
|---|---|
| Typing is slower than talking, and most dictation tools want a subscription. | Hold a key, speak, release. The cleaned-up text is pasted where your cursor is. You pay only for your own API usage. |
| After a meeting, nobody writes down what was decided. | Each recording ends with a title, a summary and the to-dos, with every voice labelled. |
| Decisions made in a meeting never reach the docs or the tickets. | A watcher listens for a topic and has [Claude Code](https://claude.com/claude-code) do the follow-up, up to a draft pull request. |
| Meeting notes get locked inside one more app. | Every session is a plain Markdown file in a folder you choose, so other tools and agents can read it. |

The whole app is one Swift file with no dependencies.

## Install

You need macOS 14 or later on an Apple Silicon Mac.

```sh
curl -fsSL https://github.com/yonatan-ilani/kol/releases/latest/download/install.sh | bash
```

This puts the latest release in `/Applications`.

### API keys

Kol opens on Settings → API keys at first launch. Paste the keys there.

| Key | Used for | Without it |
|---|---|---|
| [ElevenLabs](https://elevenlabs.io) | Transcription (Scribe v3 Live while you speak, Scribe v3 for the speaker pass) | Kol cannot transcribe |
| [Anthropic](https://console.anthropic.com) | Dictation cleanup, session summaries and watcher checks (Claude Haiku 5.5) | Dictation pastes the raw transcript and sessions are listed by date |

The keys are saved in `~/.config/kol/env`, which you can also write yourself:

```
ELEVENLABS_API_KEY=...
ANTHROPIC_API_KEY=...
```

### Permissions

macOS asks for three permissions. Restart Kol after granting Accessibility or Screen Recording.

| Permission | Needed for |
|---|---|
| Accessibility | Seeing the dictation shortcut and pasting the text |
| Microphone | Dictation and the "Me" side of meetings |
| Screen & System Audio Recording | The "Them" side of meetings |

### Updates

Kol checks the [releases](https://github.com/yonatan-ilani/kol/releases) when it starts and every hour. When a newer version exists, an "Update" button appears above Settings in the sidebar. Nothing installs until you click it.

## Dictation

- **Shortcut:** Right Option by default. In Settings, click the shortcut button and press any key combination, a single modifier key, or a function key to change it.
- **Pill:** a floating pill shows the microphone level while you hold the key.
- **Languages:** English and Hebrew by default. Add or remove languages in Settings; the live model only listens for the ones listed.
- **Dictionary:** list product names, people and abbreviations in Settings. Both the live model and the speaker pass are told to listen for them, which matters most for English terms inside another language.
- **Lists:** when you say something like "the action items are…", the items are pasted as a list.
- **History:** your latest 200 dictations are kept on this Mac so you can copy one again from Home. Settings has a switch to turn that off and a button to clear them.

Dictation pastes through the clipboard and restores the previous contents afterwards.

## Meetings

<p align="center">
  <img src="docs/home.png" width="820" alt="Kol's Home page: this week's recordings, meeting time, open to-dos and a history of recordings and dictations">
</p>

Click "New recording". Use headphones; otherwise the microphone also picks up the speakers and the other side appears twice.

- **Home** shows the week at a glance and a history of what you recorded and dictated.
- **Recordings** lists every session, with a search field and filters. A session opens on its title, date, summary, to-dos and your own notes, with the transcript beside them. Hover or right-click a session to rename it.
- **Categories** are labels with a colour that you define in Settings and give to a recording on its page. Recordings can be filtered by category.

### Session files

Sessions are saved as Markdown files in `~/Transcripts`, or in the folder you choose in Settings. Settings can also switch on a JSON copy of each one.

Every file has the same shape:

```markdown
---
title: "..."
date: ...
subtitle: "..."
category: "..."
---

## Summary
## To-dos
## Notes
## Transcript
```

## Watchers

<p align="center">
  <img src="docs/watchers.png" width="820" alt="The Watchers page: what to listen for, the task for Claude Code, when to run it and in which folder">
</p>

On the Watchers page, describe something to listen for and what [Claude Code](https://claude.com/claude-code) should do when it comes up, either during the meeting or after it. Claude Haiku checks the transcript. On a match, Claude Code runs in the place you chose, and its answer appears in a floating card at the top right of the screen, under the open recording in Kol's window, and in the recording.

<p align="center">
  <img src="docs/watcher-card.png" width="380" alt="A watcher's floating card: the rollout doc was out of date, so it was updated, with a button to review the changes">
</p>

A watcher can also be checked against text you dictate with the shortcut. Each dictation then costs one Claude Haiku call per such watcher.

### Where a watcher works

The menu lists the repositories you use most in Claude Code, takes any folder, or clones a GitHub repository (`owner/name`, through `gh`) into `~/.config/kol/repos`. A clone is updated before each run, so the agent never sees unfinished work in your own checkout.

### What a watcher may do

A watcher never gets a shell, connectors or skills, only file tools. By default it can only read. With the box that allows changes ticked:

- **In a git repository,** it edits a throwaway copy. Kol fetches the remote first and starts that copy from the remote's default branch, so the pull request does not conflict with it. The result is committed to a local `kol/...` branch, Kol shows you the diff, and a button under the recording pushes it and opens a draft pull request.
- **In any other folder** (an Obsidian vault, for example), it edits a copy. Kol shows the diff, and "Apply changes" copies the files into the real folder, saves what they replace under `~/.config/kol/backups`, and leaves alone any file you changed in the meantime.

Guards on changes:

- Edits that touch dot-files or build files are discarded.
- The button is withheld when the change has binary files or invisible characters.
- Edits to `AGENTS.md` or `CLAUDE.md` are kept but never published by Kol itself: you press the button.

A watcher can also open the draft pull request by itself. This is a box per watcher, on by default, and applies only when every changed file is `.md`, because pushing runs the repository's CI. The link then shows in the card and in the recording.

### Before you allow changes

A watcher hands what people said in a meeting to an agent. With changes allowed, anyone in the meeting can influence what it writes, and opening the pull request runs the repository's CI on those files. Read the branch before you press the button. A watcher set to open the pull request by itself sends text written from your meeting to GitHub before you have read it.

## Limits

- Live transcription has no speaker detection. Real speaker labels appear only after you stop a recording.
- The speaker-pass model occasionally gets stuck repeating a syllable and drops minutes of speech. Kol detects this, tries up to three times, and otherwise keeps the live transcript.
- A recording stops and is saved by itself after 2 hours (change it in Settings) and when the Mac goes to sleep. A closed lid that does not put the Mac to sleep, as with an external display, is covered only by the time limit.
- A live watcher is checked every 5 transcript lines and waits 5 minutes after it fires.
- The audio of a recording is held in memory until the speaker pass finishes, about 4 MB per minute.

## Development

### Build from source

Needs the Xcode command line tools (`xcode-select --install`).

```sh
./build.sh
open build/Kol.app
```

A copy built from source does not update itself, because Kol installs a download only when it is signed with the same certificate as the running copy. Use `git pull` and `./build.sh`.

### Keeping permissions across rebuilds

macOS ties a granted permission to the app's code signature. `build.sh` signs ad hoc by default, so every rebuild loses the grants. To keep them, create a self-signed code-signing certificate named `Murmur Dev` in your login keychain (Keychain Access → Certificate Assistant → Create a Certificate, type "Code Signing"). `build.sh` uses it when it exists.

### Publishing a version

```sh
./build.sh release 0.1.0
```

It builds, tags `v0.1.0`, and creates the GitHub release with the app and `install.sh`. Releases must be built on the Mac that holds the signing certificate; a release signed otherwise is refused by installed copies, and macOS asks for the permissions again.

### Checks

```sh
BIN=build/Kol.app/Contents/MacOS/Kol
$BIN --selftest clip.wav    # live transcription of a 16 kHz mono 16-bit WAV
$BIN --diarize clip.wav     # speaker pass; fails unless it finds more than one voice
$BIN --watch file.md "when" "task"  # trigger check, then a read-only Claude Code run in this folder (add --allow-changes to test edits: a branch in a repository, a copy elsewhere; --apply applies the copy)
$BIN --meeting clip.wav out.md "when" "task"  # the whole after-recording flow on a clip
$BIN --polish "some text"   # dictation cleanup
$BIN --summarize file.md     # title and summary for a transcript
$BIN --render build/render  # PNG previews of the window and the bubble
```

`icon.png` is rendered from `icon.svg`; the command is in `build.sh`. The pictures in `docs/` come from `--render`, which draws the window with sample data.
