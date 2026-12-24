"""The owner's soundtrack (2026-11-16): turns Suno MP3s into seamless OGG loops in
assets/audio/music/. Each track is cut 3.5 s before its end (Suno fades out there)
and its last 2 s are crossfaded into its first 2 s, so the loop's end runs straight
into its start. Loudness is left as delivered (about -16 LUFS, like the earlier loops).

CLUB-OPENING and TRACK-OPENINGS (owner, 2026-12-24): that crossfade moves a track's first
2 s to the end of its loop, so its first play starts 2 s in. A track in WHOLE_OPENING keeps
its opening instead: it is the MP3 from the first second given (past the silence before its
first note) to the second one, chosen by hand so that the opening's first note falls on a
beat of the ending. (A loop offset would do it with the crossfade kept, but Godot 4.5.2's
Web build ignores one: it always loops to where play() began.)
Run: python3 tools/author_soundtrack.py <name>.mp3 [...]   (ffmpeg required)"""
import subprocess, sys, pathlib

CUT_BEFORE_END = 3.5
CROSSFADE = 2.0
## The Clubhouse (160 BPM, a beat is 0.375 s): its last chord lands at 133.483 s and its
## opening's first note at 0.055 s. This end puts that note a beat before the chord would
## land, in the chord's place (the owner's pick by ear, 2026-12-24).
## The others start 0.03 s before their first note, and end 0.03 s before the beat it comes
## back on (from the loop clips the owner heard, 2026-12-24).
WHOLE_OPENING = {"clubhouse": (0.0, 133.053), "salvage": (0.0837, 161.834), "puzzle": (0.1396, 147.06), "endless": (0.1705, 141.604)}
RING_OUT = 0.06 # the ending's fade, just before the opening
CLICK_GUARD = 0.005 # at the very start, long before the first note

def crossfaded(source: pathlib.Path) -> str:
    duration = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(source)]))
    cut = duration - CUT_BEFORE_END
    n = CROSSFADE
    return (f"[0]atrim=start={n}:end={cut - n},asetpts=PTS-STARTPTS[a];"
            f"[0]atrim=start={cut - n}:end={cut},asetpts=PTS-STARTPTS,afade=t=out:st=0:d={n}[b];"
            f"[0]atrim=start=0:end={n},asetpts=PTS-STARTPTS,afade=t=in:st=0:d={n}[c];"
            "[b][c]amix=inputs=2:normalize=0[x];[a][x]concat=n=2:v=0:a=1,aresample=44100[o]")

def whole_opening(start: float, end: float) -> str:
    return (f"[0:a]asetpts=PTS-STARTPTS,atrim=start={start}:end={end},asetpts=PTS-STARTPTS,afade=t=in:st=0:d={CLICK_GUARD},"
            f"afade=t=out:st={end - start - RING_OUT}:d={RING_OUT}:curve=hsin,aresample=44100[o]")

def loop(source: pathlib.Path) -> pathlib.Path:
    graph = whole_opening(*WHOLE_OPENING[source.stem]) if source.stem in WHOLE_OPENING else crossfaded(source)
    out = pathlib.Path("assets/audio/music") / (source.stem + ".ogg")
    out.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(source), "-filter_complex", graph,
                    "-map", "[o]", "-c:a", "libvorbis", "-q:a", "5", str(out)], check=True)
    return out

if __name__ == "__main__":
    for name in sys.argv[1:]:
        print(loop(pathlib.Path(name)))
