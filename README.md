# vo-studio

Studio Sound–tier voice enhancement for video VOs, using
[DeepFilterNet](https://github.com/Rikorose/DeepFilterNet) for neural
noise/room suppression plus a podcast-style ffmpeg chain for EQ,
compression, and broadcast loudness.

Free, local, zero subscriptions. Sample-exact duration preservation so it
plugs into an existing video timeline without re-syncing captions.

## Why this exists

Descript's "Studio Sound" and Adobe Podcast's "Enhance Speech" are great,
but:

- they're cloud uploads
- they sometimes change the duration (drift breaks SRT timing)
- they're a manual click-through, not part of a pipeline

This repo gives you a single shell script that runs the equivalent locally,
keeps the audio exactly the same length as the input, and is easy to drop
into any video-editing pipeline.

## What the pipeline does

1. **DeepFilterNet 3** (Rust binary) — neural noise + room suppression with
   post-filter. Same family of model Krisp uses.
2. **Highpass 80Hz** — removes rumble that survives DFN.
3. **EQ** — small 200Hz cut to clean up mud, small 3kHz boost for clarity.
4. **Compressor** — 2.5:1 with soft attack/release for natural leveling.
5. **EBU R128 loudness normalization** to **-16 LUFS / -1.5 dBTP** (broadcast
   / podcast standard, good for YouTube + social).

The whole chain runs in ffmpeg after DFN. Total runtime on a recent
MacBook: about 3× faster than realtime for a 1-minute VO.

## Install

Requires:

- macOS (Apple Silicon or Intel), Linux, or Windows
- `ffmpeg` on `PATH`
- `curl`

```bash
git clone https://github.com/AndreaGriffiths11/vo-studio.git
cd vo-studio
./install.sh
```

`install.sh` detects your OS/arch and downloads the right DeepFilterNet
binary into `bin/deep-filter`. Nothing else is installed globally.

## Usage

```bash
./studio-sound.sh input.wav output.wav
```

That's it.

Input can be WAV, MP3, M4A, or anything ffmpeg can decode. Output is always
48kHz stereo PCM WAV (16-bit). Use a re-mux step after if you need it in a
container.

### Drop it into a video pipeline

After you've concatenated your VO and rendered the silent timeline, run
the studio chain over the VO and mux it back over the video:

```bash
./studio-sound.sh vo.wav vo_studio.wav

ffmpeg -i timeline.mp4 -i vo_studio.wav \
  -map 0:v:0 -map 1:a:0 \
  -c:v copy -c:a aac -ar 48000 -b:a 192k -shortest \
  final.mp4
```

Captions (SRT) don't need to be re-timed — duration is sample-exact.

### Tweak the chain

Open `studio-sound.sh` and edit the `FILTER` variable. The defaults are
tuned for a single-speaker talking-head VO recorded in a normal room with
a USB or cardioid mic. If you want a different target:

| Use case | Suggested change |
| --- | --- |
| Quiet podcast | Lower compressor ratio (`ratio=2`), raise threshold to `-22dB` |
| Loud social (TikTok/Reels) | Loudnorm `I=-14:TP=-1` |
| YouTube (default) | `I=-16:TP=-1.5` (current) |
| Phone audio source | Add `aresample=async=1000` before DFN |

### Sample length

The default DeepFilterNet command uses **no delay compensation**. That
preserves the input length exactly. The tradeoff is a roughly 30ms
phase offset that's inaudible. If you'd rather have phase-perfect output
and don't care about losing 30ms at the start, edit `studio-sound.sh`
and add `-D` to the `deep-filter` call.

## Credits

- [DeepFilterNet](https://github.com/Rikorose/DeepFilterNet) by Hendrik
  Schröter for the neural model and the standalone Rust binary.
- ffmpeg loudness chain inspired by the
  [EBU R128 recommendation](https://tech.ebu.ch/docs/r/r128.pdf).

## License

MIT.
