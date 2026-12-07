# Kol

A small macOS app for voice input. Kol means "voice" in Hebrew.

- **Dictate anywhere.** Hold a shortcut, speak, release. The text is cleaned up and pasted into whatever input has focus. A floating pill shows the microphone level while you hold the key.
- **Transcribe meetings.** Record a session and watch a live transcript of your microphone ("Me") and the computer's audio ("Them"). When you stop, a second pass labels each voice and Claude Haiku writes a title and a short summary. Every session is kept on the History page and saved as a Markdown file in `~/Transcripts`.

The whole app is one Swift file with no dependencies, plus a small Python script (`embed.py`) for voice matching.

## Requirements

- macOS 14 or later, with the Xcode command line tools (`xcode-select --install`)
- An [ElevenLabs](https://elevenlabs.io) API key, for transcription (Scribe v3 Live while you speak, Scribe v3 for the speaker pass)
- An [Anthropic](https://console.anthropic.com) API key, for the dictation cleanup and the session summaries (Claude Haiku 5.5). Without one, dictation pastes the raw transcript and sessions are listed by date.

## Setup

Put the keys in `~/.config/kol/env`:

```
ELEVENLABS_API_KEY=...
ANTHROPIC_API_KEY=...
```

Build and run:

```sh
./build.sh
open build/Kol.app
```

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
- **Speaker names:** in History, click a speaker's label and type a name. Kol remembers that voice and uses the name in later meetings. This needs [uv](https://docs.astral.sh/uv/); the first use downloads a 27 MB model to `~/.cache/kol`.
- **Watchers:** in Settings, describe something to listen for and what [Claude Code](https://claude.com/claude-code) should do when it comes up, either during the meeting or after it. Claude Haiku checks the transcript; on a match, Claude Code runs in the folder you chose and its answer appears in a floating card at the top right of the screen, on Home, and in History. A watcher never gets a shell, connectors or skills, only file tools. By default it can only read. With the box ticked, it edits a throwaway copy of the folder's git repository; Kol commits that to a local `kol/...` branch, and a button on Home pushes it and opens a draft pull request.
- **Meetings:** click "New recording". Use headphones; otherwise the microphone also picks up the speakers and the other side appears twice.

## Limits

- The speaker-pass model occasionally gets stuck repeating a syllable and drops minutes of speech. Kol detects this, tries up to three times, and otherwise keeps the live transcript.
- Live transcription has no speaker detection. Real speaker labels appear only after you stop a recording.
- The speaker pass tells people apart by voice, so one person putting on different voices is still one speaker.
- Voice matching runs on your Mac. Named voices are stored in `~/.config/kol/voices.json` and each session's voice prints next to its transcript; these are biometric data about the people you record. A speaker needs at least 5 seconds of speech, and someone on a phone line in one meeting and a laptop in the next is often not recognised.
- A watcher hands what people said in a meeting to an agent. With changes allowed, anyone in the meeting can influence what it writes, and opening the pull request runs the repository's CI on those files. Read the branch before you press the button.
- A live watcher is checked every 5 transcript lines and waits 5 minutes after it fires.
- Dictation pastes through the clipboard and restores the previous contents afterwards.
- The audio of a recording is held in memory until the speaker pass finishes, about 4 MB per minute.

## Checks

```sh
BIN=build/Kol.app/Contents/MacOS/Kol
$BIN --selftest clip.wav    # live transcription of a 16 kHz mono 16-bit WAV
$BIN --diarize clip.wav     # speaker pass; fails unless it finds more than one voice
$BIN --watch file.md "when" "task"  # trigger check, then a read-only Claude Code run in this folder (add --allow-changes to test edits on a branch)
$BIN --meeting clip.wav out.md "when" "task"  # the whole after-recording flow on a clip
$BIN --voices a.wav b.wav   # voice similarity of two clips, 0 to 1 (run from the repo directory)
$BIN --polish "some text"   # dictation cleanup
$BIN --summarize file.md     # title and summary for a transcript
$BIN --render build/render  # PNG previews of the window and the bubble
```

`icon.png` is rendered from `icon.svg`; the command is in `build.sh`.
