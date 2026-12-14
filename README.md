# Kol

A small macOS app for voice input. Kol means "voice" in Hebrew.

- **Dictate anywhere.** Hold a shortcut, speak, release. The text is cleaned up and pasted into whatever input has focus. A floating pill shows the microphone level while you hold the key. Your latest 200 dictations are kept on this Mac so you can copy one again from Home; Settings has a switch to turn that off and a button to clear them.
- **Transcribe meetings.** Record a session and watch a live transcript of your microphone ("Me") and the computer's audio ("Them"). When you stop, a second pass labels each voice and Claude Haiku writes a title, a summary and the to-dos. Home shows the week at a glance and a history of what you recorded and dictated. The Recordings page lists every session, with a search field and filters; a session opens on its title, date, summary, to-dos and your own notes, with the transcript beside them. Hover or right-click a session to rename it. Sessions are saved as Markdown files in `~/Transcripts`, or in the folder you choose in Settings, where you can also switch on a JSON copy of each one. Every file has the same shape (a front matter block with `title`, `date` and `subtitle`, then `## Summary`, `## To-dos`, `## Notes` and `## Transcript`), so a folder of them can be searched or parsed by other tools.

The whole app is one Swift file with no dependencies.

## Requirements

- macOS 14 or later on an Apple Silicon Mac. Building from source also needs the Xcode command line tools (`xcode-select --install`).
- An [ElevenLabs](https://elevenlabs.io) API key, for transcription (Scribe v3 Live while you speak, Scribe v3 for the speaker pass)
- An [Anthropic](https://console.anthropic.com) API key, for the dictation cleanup and the session summaries (Claude Haiku 5.5). Without one, dictation pastes the raw transcript and sessions are listed by date.

## Setup

Paste the keys in Settings → API keys; Kol opens there on first launch. They are saved in `~/.config/kol/env`, which you can also write yourself:

```
ELEVENLABS_API_KEY=...
ANTHROPIC_API_KEY=...
```

Install the latest release into `/Applications`:

```sh
curl -fsSL https://github.com/yonatan-ilani/kol/releases/latest/download/install.sh | bash
```

Or build from source and run:

```sh
./build.sh
open build/Kol.app
```

## Updates

Kol checks the [releases](https://github.com/yonatan-ilani/kol/releases) when it starts and every hour. When a newer version exists, an "Update" button appears above Settings in the sidebar; nothing installs until you click it. Kol installs a download only when it is signed with the same certificate as the running copy, so a copy built from source without that certificate does not update itself: use `git pull` and `./build.sh`.

To publish a version: `./build.sh release 0.1.0`. It builds, tags `v0.1.0`, and creates the GitHub release with the app and `install.sh`. Releases must be built on the Mac that holds the signing certificate; a release signed otherwise is refused by installed copies, and macOS asks for the permissions again.

macOS asks for three permissions:

| Permission | Needed for |
|---|---|
| Accessibility | Seeing the dictation shortcut and pasting the text |
| Microphone | Dictation and the "Me" side of meetings |
| Screen & System Audio Recording | The "Them" side of meetings |

Restart Kol after granting Accessibility or Screen Recording.

### Keeping permissions across rebuilds

macOS ties a granted permission to the app's code signature. `build.sh` signs ad hoc by default, so every rebuild loses the grants. To keep them, create a self-signed code-signing certificate named `Murmur Dev` in your login keychain (Keychain Access → Certificate Assistant → Create a Certificate, type "Code Signing"). `build.sh` uses it when it exists.

## Using it

- **Dictation shortcut:** Right Option by default. In Settings, click the shortcut button and press any key combination, a single modifier key, or a function key to change it.
- **Languages:** English and Hebrew by default. Add or remove languages in Settings; the live model only listens for the ones listed.
- **Dictionary:** list product names, people and abbreviations in Settings. Both the live model and the speaker pass are told to listen for them, which matters most for English terms inside another language.
- **Lists:** when you say something like "the action items are…", the items are pasted as a list.
- **Watchers:** on the Watchers page, describe something to listen for and what [Claude Code](https://claude.com/claude-code) should do when it comes up, either during the meeting or after it. Claude Haiku checks the transcript; on a match, Claude Code runs in the place you chose and its answer appears in a floating card at the top right of the screen, under the open recording in Kol's window, and in the recording. A watcher never gets a shell, connectors or skills, only file tools. By default it can only read. With the box ticked, it edits a throwaway copy of the folder's git repository; Kol fetches the remote first and starts that copy from the remote's default branch, so the pull request does not conflict with it; then it commits the result to a local `kol/...` branch, shows you the diff, and a button under the recording pushes it and opens a draft pull request. In a folder that is not a repository (an Obsidian vault, for example) it edits a copy instead: Kol shows the diff, and "Apply changes" copies the files into the real folder, saves what they replace under `~/.config/kol/backups`, and leaves alone any file you changed in the meantime. Edits that touch dot-files or build files are discarded, and the button is withheld when the change has binary files or invisible characters. A watcher can also open the draft pull request by itself (a box per watcher, on by default, and only when every changed file is `.md`, because pushing runs the repository's CI); its link then shows in the card and in the recording. Edits to `AGENTS.md` or `CLAUDE.md` are kept but never published by Kol itself: you press the button.
- **Watchers on dictation:** a watcher can also be checked against text you dictate with the shortcut. Each dictation then costs one Claude Haiku call per such watcher.
- **Where a watcher works:** the menu lists the repositories you use most in Claude Code, takes any folder, or clones a GitHub repository (`owner/name`, through `gh`) into `~/.config/kol/repos` and updates it before each run, so the agent never sees unfinished work in your own checkout.
- **Meetings:** click "New recording". Use headphones; otherwise the microphone also picks up the speakers and the other side appears twice.

## Limits

- The speaker-pass model occasionally gets stuck repeating a syllable and drops minutes of speech. Kol detects this, tries up to three times, and otherwise keeps the live transcript.
- Live transcription has no speaker detection. Real speaker labels appear only after you stop a recording.
- The speaker pass tells people apart by voice, so one person putting on different voices is still one speaker.
- A watcher hands what people said in a meeting to an agent. With changes allowed, anyone in the meeting can influence what it writes, and opening the pull request runs the repository's CI on those files. Read the branch before you press the button. A watcher set to open the pull request by itself sends text written from your meeting to GitHub before you have read it.
- A recording stops and is saved by itself after 2 hours (change it in Settings) and when the Mac goes to sleep. A closed lid that does not put the Mac to sleep, as with an external display, is covered only by the time limit.
- A live watcher is checked every 5 transcript lines and waits 5 minutes after it fires.
- Dictation pastes through the clipboard and restores the previous contents afterwards.
- The audio of a recording is held in memory until the speaker pass finishes, about 4 MB per minute.

## Checks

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

`icon.png` is rendered from `icon.svg`; the command is in `build.sh`.
