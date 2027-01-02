# The trailers

1920x1080 at 60 frames a second, filmed in the real game on a hidden desktop. The first two open and
close on `docs/verification/youtube.png`; the third opens in the fighting and only closes on it. They show no web address anywhere; keep it that way.

| Film | Length | What it shows |
| --- | --- | --- |
| `film_first.py` | 53 s | The battles and the three disciples |
| `film_second.py` | 90 s | AsmonGameJam day 1: the first trailer beside the game now, a tour of the finished sect, the dance, what is planned |
| `film_third.py` | 90 s | AsmonGameJam day 2: 26 s of combat and effects, all fifteen lands, the juniors and how one is lost, what was promised on day 1 |

1. `.\tools\trailer\Record.ps1 rise,walk,smith` films takes, four at most at a time, into
   `builds/trailer/raw/second`. Battles and portraits are listed in `shots.json` (staged by
   `shots.gd`), the sect and the dance in `shots_second.json` (`sect_shots.gd`).
   With `-Into third` the third trailer's in `shots_third.json` (`third_shots.gd`) come first.
2. `python tools\trailer\look.py second/rise` lays out stills of them, numbered in frames.
3. `python -B tools\trailer\cut.py --film=second --stills` cuts the film, writes the words over it,
   makes the music and mixes it with the game's own sound. Only shots that changed are made again,
   so a cut that was stopped goes on where it was. `--sound` redoes the sound alone.

The order, lengths, words and music of a film are in its `film_<name>.py`. The results are in
`builds/trailer`, which git ignores.

**Keep `builds/trailer/raw`.** The takes in `raw` itself are the game as it was at the first trailer
(`5feb0db`), and the second trailer is cut from them. To film that version again, unpack it with
`git archive 5feb0db`, link the toolkit in, import it until `.godot/imported` is full, copy
`sect_shots.gd` into it and pass its folder: `Record.ps1 then_sect -Into then -Game <folder>`.
