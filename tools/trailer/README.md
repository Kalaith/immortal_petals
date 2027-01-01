# The trailer

53 seconds, 1920x1080 at 60 frames a second, filmed in the real game on a hidden desktop. It opens
and closes on `docs/verification/youtube.png`. It shows no web address anywhere; keep it that way.

1. `.\tools\trailer\Record.ps1 army,march,ring,slash` films takes from `shots.json`, four at most
   at a time, into `builds/trailer/raw`.
2. `python tools\trailer\look.py army march` lays out stills of them, numbered in frames.
3. `python -B tools\trailer\cut.py --stills` cuts the film, writes the words over it, makes the
   music (`score.py`) and mixes it with the game's own sound. Only shots that changed are made
   again. `--sound` redoes the sound alone.

The order, lengths and words are the `CUT` and `WORDS` lists at the top of `cut.py`. The result is
`builds/trailer/Immortal Petals trailer.mp4`, which git ignores.
