#!/usr/bin/env python3
"""Import and convert Vendetta 3.0.0.17 assets into Godot-ready formats."""

import argparse
import array
import concurrent.futures
import json
import math
import os
import re
import shutil
import struct
import subprocess
import tempfile
import wave
from pathlib import Path

SRC_ROOT = Path("/home/lazyos/Vendetta-3.0.0.17-src/Vendetta-3.0.0.17")
DST_ROOT = Path("/home/lazyos/Programmation/vendetta")

IMAGES_SRC = SRC_ROOT / "Images"
IMAGES_DST = DST_ROOT / "assets" / "images"
SOUNDS_SRC = SRC_ROOT / "Sons"
SOUNDS_DST = DST_ROOT / "assets" / "sounds"
MUSIC_SRC = SRC_ROOT / "Musiques"
MUSIC_DST = DST_ROOT / "assets" / "music"
DATA_SRC = SRC_ROOT / "Donnees"
DATA_DST = DST_ROOT / "data" / "donnees"
CARTES_SRC = SRC_ROOT / "Cartes"
CARTES_DST = DST_ROOT / "data" / "cartes"
IAS_SRC = SRC_ROOT / "IAs"
IAS_DST = DST_ROOT / "data" / "ias"
SAVES_SRC = SRC_ROOT / "Sauvegardes"
SAVES_DST = DST_ROOT / "data" / "sauvegardes"


def run_magick(args: list[str]) -> None:
    res = subprocess.run(["magick", *args], capture_output=True, text=True)
    if res.returncode != 0:
        raise RuntimeError(f"magick failed ({args}): {res.stderr}")


def convert_image_task(task: tuple[str, str, str]) -> str:
    mode, src_s, dst_s = task
    src = Path(src_s)
    dst = Path(dst_s)
    dst.parent.mkdir(parents=True, exist_ok=True)
    if mode == "transparent_bmp":
        run_magick([str(src), "-alpha", "set", "-transparent", "#000000", f"PNG32:{dst}"])
    elif mode == "opaque_bmp":
        run_magick([str(src), "-alpha", "off", f"PNG24:{dst}"])
    elif mode == "gif":
        run_magick([f"{src}[0]", f"PNG32:{dst}"])
    elif mode == "map_bmp":
        run_magick([str(src), "-alpha", "off", f"PNG24:{dst}"])
    else:
        raise ValueError(f"Unknown mode {mode}")
    return str(dst)


def convert_all_images() -> None:
    tasks: list[tuple[str, str, str]] = []
    for root, _, files in os.walk(IMAGES_SRC):
        root_p = Path(root)
        rel_dir = root_p.relative_to(IMAGES_SRC)
        for fname in files:
            src = root_p / fname
            ext = src.suffix.lower()
            rel_str = (rel_dir / fname).as_posix()
            if ext == ".cur":
                continue
            if ext == ".gif":
                dst = (IMAGES_DST / rel_dir / (src.stem + ".png"))
                tasks.append(("gif", str(src), str(dst)))
            elif ext == ".bmp":
                dst = (IMAGES_DST / rel_dir / (src.stem + ".png"))
                rel_low = rel_str.lower()
                if rel_low == "terrains/plaine.bmp":
                    dst_opaque = IMAGES_DST / rel_dir / "Plaine_opaque.png"
                    tasks.append(("opaque_bmp", str(src), str(dst_opaque)))
                    tasks.append(("transparent_bmp", str(src), str(dst)))
                elif rel_low.startswith("chargement") or (rel_dir == Path(".") and fname.lower().startswith("fond")):
                    tasks.append(("opaque_bmp", str(src), str(dst)))
                else:
                    tasks.append(("transparent_bmp", str(src), str(dst)))

    # Map BMPs
    for entry in sorted(CARTES_SRC.iterdir()):
        if entry.is_dir():
            for bmp in entry.glob("*.bmp"):
                dst = CARTES_DST / entry.name / (bmp.stem + ".png")
                tasks.append(("map_bmp", str(bmp), str(dst)))

    print(f"Converting {len(tasks)} images...")
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as ex:
        futs = [ex.submit(convert_image_task, t) for t in tasks]
        for fut in concurrent.futures.as_completed(futs):
            fut.result()
    print("Image conversion complete.")


def copy_text_win1252(src: Path, dst: Path) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    raw = src.read_bytes()
    text = raw.decode("windows-1252", errors="replace")
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    dst.write_text(text, encoding="utf-8")


def copy_all_data() -> None:
    # Donnees
    for root, _, files in os.walk(DATA_SRC):
        rp = Path(root)
        rel = rp.relative_to(DATA_SRC)
        for f in files:
            src = rp / f
            if src.suffix.lower() in {".ini", ".txt"}:
                copy_text_win1252(src, DATA_DST / rel / f)

    # Cartes text/ini
    for entry in sorted(CARTES_SRC.iterdir()):
        if entry.is_dir():
            for f in entry.iterdir():
                if f.is_file() and f.suffix.lower() in {".txt", ".ini"}:
                    copy_text_win1252(f, CARTES_DST / entry.name / f.name)

    # IAs
    for root, _, files in os.walk(IAS_SRC):
        rp = Path(root)
        rel = rp.relative_to(IAS_SRC)
        for f in files:
            src = rp / f
            if src.suffix.lower() in {".ia", ".txt"}:
                copy_text_win1252(src, IAS_DST / rel / f)

    # Scenarios and Campaigns
    for sub in ["Scenarios", "Campagnes"]:
        sub_src = SAVES_SRC / sub
        if sub_src.exists():
            for root, _, files in os.walk(sub_src):
                rp = Path(root)
                rel = rp.relative_to(SAVES_SRC)
                for f in files:
                    src = rp / f
                    if src.suffix.lower() in {".snr", ".scr", ".txt"}:
                        copy_text_win1252(src, SAVES_DST / rel / f)

    # Sounds
    SOUNDS_DST.mkdir(parents=True, exist_ok=True)
    for wav in SOUNDS_SRC.glob("*.wav"):
        shutil.copy2(wav, SOUNDS_DST / wav.name)
    print("Text data and WAV sounds copied.")


# ---------- Pure-Python Polyphonic MIDI -> OGG Synth ----------
SAMPLE_RATE = 22050
TWO_PI = 2.0 * math.pi
SINE_TAB_SIZE = 2048
SINE_TAB = [math.sin(TWO_PI * i / SINE_TAB_SIZE) for i in range(SINE_TAB_SIZE)]


def read_vlq(data: bytes, pos: int) -> tuple[int, int]:
    val = 0
    while True:
        b = data[pos]
        pos += 1
        val = (val << 7) | (b & 0x7F)
        if not (b & 0x80):
            return val, pos


def parse_midi(path: Path) -> tuple[int, list[tuple[int, int, int, int, int]]]:
    """Return (ticks_per_beat, events) where event is (tick, type, ch, d1, d2) or tempo (-1, tempo_us, 0, 0)."""
    data = path.read_bytes()
    if data[:4] != b"MThd":
        raise ValueError(f"Invalid MIDI header: {path}")
    hdr_len = struct.unpack(">I", data[4:8])[0]
    _fmt, num_tracks, division = struct.unpack(">HHH", data[8:14])
    if division & 0x8000:
        ticks_per_beat = 480
    else:
        ticks_per_beat = max(1, division)

    pos = 8 + hdr_len
    events: list[tuple[int, int, int, int, int]] = []
    for _ in range(num_tracks):
        if pos + 8 > len(data) or data[pos:pos + 4] != b"MTrk":
            break
        trk_len = struct.unpack(">I", data[pos + 4:pos + 8])[0]
        trk_end = min(len(data), pos + 8 + trk_len)
        pos += 8
        tick = 0
        running_status = 0
        while pos < trk_end:
            delta, pos = read_vlq(data, pos)
            tick += delta
            if pos >= trk_end:
                break
            status = data[pos]
            if status < 0x80:
                status = running_status
            else:
                pos += 1
                if status < 0xF0:
                    running_status = status

            if status == 0xFF:
                if pos >= trk_end:
                    break
                meta_type = data[pos]
                pos += 1
                mlen, pos = read_vlq(data, pos)
                mdata = data[pos:pos + mlen]
                pos += mlen
                if meta_type == 0x51 and len(mdata) == 3:
                    tempo = (mdata[0] << 16) | (mdata[1] << 8) | mdata[2]
                    events.append((tick, -1, 0, tempo, 0))
                elif meta_type == 0x2F:
                    break
            elif status in (0xF0, 0xF7):
                slen, pos = read_vlq(data, pos)
                pos += slen
            else:
                msg_type = status & 0xF0
                ch = status & 0x0F
                if msg_type in (0xC0, 0xD0):
                    d1 = data[pos] if pos < trk_end else 0
                    pos += 1
                    d2 = 0
                else:
                    d1 = data[pos] if pos < trk_end else 0
                    d2 = data[pos + 1] if pos + 1 < trk_end else 0
                    pos += 2
                events.append((tick, msg_type, ch, d1, d2))
        pos = trk_end

    events.sort(key=lambda e: e[0])
    return ticks_per_beat, events


def synth_midi_to_ogg(task: tuple[str, str]) -> str:
    src_s, dst_s = task
    src = Path(src_s)
    dst = Path(dst_s)
    dst.parent.mkdir(parents=True, exist_ok=True)

    tpb, events = parse_midi(src)
    tempo_us = 500000
    cur_tick = 0
    cur_sec = 0.0

    # Convert ticks to seconds and collect notes
    active_notes: dict[tuple[int, int], tuple[float, int, int]] = {}
    notes: list[tuple[float, float, int, int, int, int]] = []  # (start_s, end_s, ch, note, vel, prog)
    ch_prog = [0] * 16

    for tick, etype, ch, d1, d2 in events:
        if tick > cur_tick:
            dt = tick - cur_tick
            cur_sec += (dt / tpb) * (tempo_us / 1_000_000.0)
            cur_tick = tick
        if etype == -1:
            tempo_us = max(10000, d1)
        elif etype == 0xC0:
            ch_prog[ch] = d1
        elif etype == 0x90 and d2 > 0:
            key = (ch, d1)
            if key in active_notes:
                st, v, p = active_notes.pop(key)
                notes.append((st, cur_sec, ch, d1, v, p))
            active_notes[key] = (cur_sec, d2, ch_prog[ch])
        elif etype == 0x80 or (etype == 0x90 and d2 == 0):
            key = (ch, d1)
            if key in active_notes:
                st, v, p = active_notes.pop(key)
                notes.append((st, max(st + 0.05, cur_sec), ch, d1, v, p))

    max_end = cur_sec
    for (ch, note_num), (st, v, p) in active_notes.items():
        end_s = min(st + 2.0, cur_sec + 0.5)
        notes.append((st, end_s, ch, note_num, v, p))
        if end_s > max_end:
            max_end = end_s

    total_sec = min(300.0, max(1.0, max_end + 0.6))
    n_samples = int(total_sec * SAMPLE_RATE)
    buf = array.array("f", [0.0]) * n_samples

    sine_tab = SINE_TAB
    tab_sz = SINE_TAB_SIZE
    sr = float(SAMPLE_RATE)

    for st, en, ch, note_num, vel, prog in notes:
        if st >= total_sec:
            continue
        if ch == 9:
            # Percussion: short damped burst
            dur = 0.14 if note_num in (35, 36, 41, 43, 45) else 0.09
            s0 = int(st * sr)
            s1 = min(n_samples, s0 + int(dur * sr))
            amp = (vel / 127.0) * 0.16
            if note_num in (35, 36, 41, 43):  # Kick / low tom
                phase = 0.0
                for idx in range(s0, s1):
                    t = (idx - s0) / sr
                    freq = 120.0 * math.exp(-t * 24.0) + 42.0
                    phase = (phase + freq * tab_sz / sr) % tab_sz
                    env = math.exp(-t * 20.0)
                    buf[idx] += sine_tab[int(phase)] * env * amp
            else:  # Snare / hat tick
                rng = (note_num * 1103515245 + 12345) & 0xFFFFFFFF
                for idx in range(s0, s1):
                    t = (idx - s0) / sr
                    rng = (rng * 1664525 + 1013904223) & 0xFFFFFFFF
                    noise = ((rng >> 16) / 32768.0) - 1.0
                    env = math.exp(-t * 38.0)
                    buf[idx] += noise * env * amp * 0.6
            continue

        rel_sec = 0.18
        dur = max(0.05, min(en - st, 8.0))
        s0 = int(st * sr)
        s1 = min(n_samples, int((st + dur + rel_sec) * sr))
        s_rel = min(s1, int((st + dur) * sr))
        if s1 <= s0:
            continue

        freq = 440.0 * (2.0 ** ((note_num - 69) / 12.0))
        if freq < 25.0 or freq > 6000.0:
            continue
        inc = freq * tab_sz / sr
        inc2 = inc * 2.0
        amp = (vel / 127.0) * 0.10
        # Timbre mix based on GM program family
        fam = prog // 8
        h2 = 0.35 if fam in (3, 4, 5, 6, 7, 8) else 0.18
        if fam == 0:  # Piano: percussive decay
            decay_rate = 1.6
        elif fam in (5, 6):  # Strings / Ensemble: soft attack
            decay_rate = 0.3
        else:
            decay_rate = 0.8

        att_samples = max(1, int((0.06 if fam in (5, 6, 11) else 0.012) * sr))
        rel_len = max(1, s1 - s_rel)
        phase = 0.0
        phase2 = 0.0
        for idx in range(s0, s1):
            local = idx - s0
            if local < att_samples:
                env = local / att_samples
            elif idx < s_rel:
                t = (local - att_samples) / sr
                env = math.exp(-t * decay_rate)
            else:
                t = (s_rel - s0 - att_samples) / sr
                base_e = math.exp(-max(0.0, t) * decay_rate)
                env = base_e * (1.0 - (idx - s_rel) / rel_len)

            val = sine_tab[int(phase)] + h2 * sine_tab[int(phase2)]
            buf[idx] += val * env * amp
            phase = (phase + inc) % tab_sz
            phase2 = (phase2 + inc2) % tab_sz

    # Normalize & soft-clip
    peak = 0.0
    for s in buf:
        a = abs(s)
        if a > peak:
            peak = a
    gain = 0.82 / peak if peak > 0.001 else 1.0
    pcm = array.array("h", [0]) * n_samples
    for i, s in enumerate(buf):
        v = math.tanh(s * gain)
        pcm[i] = max(-32767, min(32767, int(v * 32767.0)))

    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        wav_path = tf.name
    try:
        with wave.open(wav_path, "wb") as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)
            wf.setframerate(SAMPLE_RATE)
            wf.writeframes(pcm.tobytes())
        res = subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "3", str(dst)],
            capture_output=True,
            text=True,
        )
        if res.returncode != 0:
            raise RuntimeError(f"ffmpeg failed on {src}: {res.stderr}")
    finally:
        if os.path.exists(wav_path):
            os.remove(wav_path)
    return str(dst)


def _find_soundfont() -> Path | None:
    """Locate a General MIDI SoundFont (.sf2/.sf3) for FluidSynth rendering."""
    candidates: list[Path] = []
    env_sf = os.environ.get("VENDETTA_SOUNDFONT", "").strip()
    if env_sf:
        candidates.append(Path(env_sf))
    candidates.extend([
        Path("/tmp/vendetta_gm.sf2"),
        Path("/tmp/vendetta_gm.sf3"),
        Path("/usr/share/soundfonts/FluidR3_GM.sf2"),
        Path("/usr/share/soundfonts/default.sf2"),
        Path("/usr/share/sounds/sf2/FluidR3_GM.sf2"),
    ])
    for cand in candidates:
        if cand.is_file() and cand.stat().st_size > 100_000:
            return cand
    return None


def render_midi_fluidsynth_to_ogg(task: tuple[str, str, str]) -> str:
    """Render a MIDI file via FluidSynth SoundFont synth, peak-normalize, and encode stereo OGG Vorbis."""
    src_s, dst_s, sf_s = task
    src = Path(src_s)
    dst = Path(dst_s)
    dst.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        wav_path = tf.name
    try:
        fs_res = subprocess.run(
            [
                "fluidsynth",
                "-ni",
                "-T", "wav",
                "-O", "float",
                "-r", "44100",
                "-g", "0.5",
                "-R", "1",
                "-C", "1",
                "-F", wav_path,
                sf_s,
                str(src),
            ],
            capture_output=True,
            text=True,
        )
        if fs_res.returncode != 0 or not os.path.exists(wav_path) or os.path.getsize(wav_path) < 128:
            raise RuntimeError(f"fluidsynth failed on {src}: {fs_res.stderr}")

        vd_res = subprocess.run(
            ["ffmpeg", "-v", "info", "-i", wav_path, "-af", "volumedetect", "-f", "null", "-"],
            capture_output=True,
            text=True,
        )
        max_vol_db = -1.5
        m = re.search(r"max_volume:\s*([-\d.]+)\s*dB", vd_res.stderr)
        if m:
            max_vol_db = float(m.group(1))
        gain_db = min(6.0, -1.5 - max_vol_db)

        enc_res = subprocess.run(
            [
                "ffmpeg",
                "-y",
                "-v", "error",
                "-i", wav_path,
                "-af", f"volume={gain_db:.2f}dB",
                "-ar", "44100",
                "-ac", "2",
                "-c:a", "libvorbis",
                "-q:a", "4",
                str(dst),
            ],
            capture_output=True,
            text=True,
        )
        if enc_res.returncode != 0:
            raise RuntimeError(f"ffmpeg failed on {src}: {enc_res.stderr}")
    finally:
        if os.path.exists(wav_path):
            os.remove(wav_path)
    return str(dst)


def convert_all_music(music_src: Path = MUSIC_SRC) -> None:
    tasks: list[tuple[str, str]] = []
    for root, _, files in os.walk(music_src):
        rp = Path(root)
        rel = rp.relative_to(music_src)
        for f in sorted(files):
            src = rp / f
            if src.suffix.lower() == ".mid":
                dst = MUSIC_DST / rel / (src.stem + ".ogg")
                tasks.append((str(src), str(dst)))
    sf_path = _find_soundfont()
    has_fluidsynth = shutil.which("fluidsynth") is not None
    if sf_path is not None and has_fluidsynth:
        print(f"Rendering {len(tasks)} MIDI tracks via FluidSynth ({sf_path}) to stereo OGG...")
        fs_tasks = [(src, dst, str(sf_path)) for src, dst in tasks]
        with concurrent.futures.ProcessPoolExecutor(max_workers=6) as ex:
            futs = [ex.submit(render_midi_fluidsynth_to_ogg, t) for t in fs_tasks]
            for fut in concurrent.futures.as_completed(futs):
                fut.result()
    else:
        print(f"Synthesizing & converting {len(tasks)} MIDI tracks to OGG (fallback synth)...")
        with concurrent.futures.ProcessPoolExecutor(max_workers=6) as ex:
            futs = [ex.submit(synth_midi_to_ogg, t) for t in tasks]
            for fut in concurrent.futures.as_completed(futs):
                fut.result()
    print("Music conversion complete.")


def build_asset_index() -> None:
    index = {
        "images": {},
        "sounds": {},
        "music": {},
        "maps": [],
        "ias": {},
        "scenarios": {"Francais": [], "English": []},
        "campaigns": {"Francais": [], "English": []},
    }

    for root, _, files in os.walk(IMAGES_DST):
        rp = Path(root)
        for f in sorted(files):
            p = rp / f
            rel = p.relative_to(IMAGES_DST).as_posix()
            res_path = "res://" + p.relative_to(DST_ROOT).as_posix()
            index["images"][rel.lower()] = res_path

    for f in sorted(SOUNDS_DST.glob("*.wav")):
        res_path = "res://" + f.relative_to(DST_ROOT).as_posix()
        index["sounds"][f.name.lower()] = res_path

    for cat_dir in sorted(MUSIC_DST.iterdir()):
        if cat_dir.is_dir():
            tracks = [
                "res://" + p.relative_to(DST_ROOT).as_posix()
                for p in sorted(cat_dir.glob("*.ogg"))
            ]
            index["music"][cat_dir.name.lower()] = tracks

    for mdir in sorted(CARTES_DST.iterdir()):
        if mdir.is_dir():
            index["maps"].append(mdir.name)

    for root, _, files in os.walk(IAS_DST):
        rp = Path(root)
        for f in sorted(files):
            p = rp / f
            if p.suffix.lower() == ".ia":
                rel = p.relative_to(IAS_DST).as_posix()
                res_path = "res://" + p.relative_to(DST_ROOT).as_posix()
                index["ias"][rel.lower()] = res_path

    for lang in ["Francais", "English"]:
        sdir = SAVES_DST / "Scenarios" / lang
        if sdir.exists():
            for f in sorted(sdir.glob("*.snr")):
                index["scenarios"][lang].append(f.stem)
        cdir = SAVES_DST / "Campagnes" / lang
        if cdir.exists():
            for camp in sorted(cdir.iterdir()):
                if camp.is_dir():
                    missions = [m.stem for m in sorted(camp.glob("*.snr"))]
                    if missions:
                        index["campaigns"][lang].append({"name": camp.name, "missions": missions})

    out_path = DST_ROOT / "data" / "asset_index.json"
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(index, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"Wrote {out_path} (images={len(index['images'])}, sounds={len(index['sounds'])}, ias={len(index['ias'])}, maps={len(index['maps'])})")


def main() -> None:
    parser = argparse.ArgumentParser(description="Import and convert Vendetta 3.0.0.17 assets.")
    parser.add_argument("--music-only", action="store_true", help="Only re-render MIDI music tracks.")
    parser.add_argument("--music-src", type=Path, default=MUSIC_SRC, help="Directory containing MIDI subdirectories.")
    args = parser.parse_args()

    if args.music_only:
        convert_all_music(args.music_src)
        return

    convert_all_images()
    copy_all_data()
    convert_all_music(args.music_src)
    build_asset_index()


if __name__ == "__main__":
    main()
