#!/usr/bin/env python3
"""Pilote QA visuelle (6 planches de 36 plans clés) + Export Movie Maker déterministe 14m02 + Trailer 60s."""
import argparse
import glob
import json
import os
import shutil
import subprocess
import sys
from PIL import Image, ImageDraw, ImageFont

GODOT_BIN = "/home/aurel/.local/bin/godot"
PROJECT_DIR = "/home/aurel/GAME/godot-projet-x"
REPO_ROOT = "/home/aurel/GAME"
SCENE_PATH = "res://cinema_avm/AvMCinemaMain.tscn"
CAPTURES_DIR = "/home/aurel/GAME/captures-cinema-avm"
QA_TMP_DIR = "/tmp/avm_qa_frames"
AUDIO_WAV = "/tmp/avm_master_14m02.wav"
FONT_PATH = "/home/aurel/GAME/godot-projet-x/cinema_avm/assets/fonts/NotoSans-Bold.ttf"
REF_AUDIO_OGG = "/home/aurel/GAME/godot-projet-x/cinema_avm/audio/avm_ref_local_only.ogg"
MASTER_AUDIO_OGG = "/home/aurel/GAME/godot-projet-x/cinema_avm/audio/avm_master_14m02.ogg"
FPS = 24

QA_SHEETS = [
    ("01_qa_acts_01_03.png", [
        (0, "00:05 Éveil"), (1, "00:12 Découverte de 1"), (2, "00:37 ...+1+1 = 10"),
        (3, "01:02 ...+20 = 100 (dézoom)"), (4, "01:40 98−1 = e^(iπ)"), (5, "01:52 Seule dans le vide"),
    ]),
    ("02_qa_acts_04_06.png", [
        (6, "02:30 2 × (6)"), (7, "02:42 3 = 6 ÷ 2"), (8, "03:07 (6)² = 36"),
        (9, "03:45 √2 = 1.414213..."), (10, "04:10 Lancer lance i"), (11, "04:55 Arc 2/3 vs e^(iπ)/"),
    ]),
    ("03_qa_acts_07_09.png", [
        (12, "05:25 Axe imaginaire i/0/−i"), (13, "05:40 Cercle Unité rad"), (14, "06:15 θr = Cercle grille"),
        (15, "06:40 θ/r = π"), (16, "07:05 Ondes cos & sin"), (17, "07:35 Taylor Σ"),
    ]),
    ("04_qa_acts_10_11.png", [
        (18, "08:07 Arène r + 10"), (19, "08:20 Split Euler & 9×="), (20, "08:32 Forge =9×sin/cos"),
        (21, "09:10 Essaim Σ + =f(•)"), (22, "10:00 Titan d'Euler"), (23, "10:37 Super-rayons vs Titan"),
    ]),
    ("05_qa_acts_12_13.png", [
        (24, "11:02 Climax Titan"), (25, "11:15 =f(π) 8294×"), (26, "11:27 Vide blanc & coin L"),
        (27, "11:40 Course sauvetage"), (28, "11:52 Sphère & fissures √(-n)"), (29, "12:12 Trêve agenouillée"),
    ]),
    ("06_qa_acts_14_15.png", [
        (30, "12:30 e x i t"), (31, "12:42 Tristesse & empathie"), (32, "12:55 Descente du Cercle"),
        (33, "13:07 Hypersphère e^π=Σ"), (34, "13:32 e^(iπ) seul"), (35, "13:48 φ δ ζ & ℵ Aleph"),
    ]),
]


def _check_console_clean(stdout: str, stderr: str, context: str) -> bool:
    diag_failed = False
    for bad in ("SCRIPT ERROR", "ERROR:", "WARNING:", "ObjectDB instances leaked"):
        if bad in stdout or bad in stderr:
            print(f"[{context}] CONSOLE DIAGNOSTIC DETECTED: {bad}", file=sys.stderr)
            diag_failed = True
    if diag_failed:
        if stdout.strip():
            print(f"[{context}] STDOUT:\n{stdout[-2000:]}", file=sys.stderr)
        if stderr.strip():
            print(f"[{context}] STDERR:\n{stderr[-2000:]}", file=sys.stderr)
    return not diag_failed


def _ffprobe_info(path: str) -> dict:
    cmd = [
        "ffprobe", "-v", "error", "-print_format", "json",
        "-show_format", "-show_streams", path,
    ]
    res = subprocess.run(cmd, capture_output=True, text=True, check=True)
    return json.loads(res.stdout)


def _cleanup_temp_files(remove_audio_wav: bool = False) -> None:
    if os.path.isdir(QA_TMP_DIR):
        shutil.rmtree(QA_TMP_DIR, ignore_errors=True)
    for pattern in (
        "/tmp/avm_chunk_*",
        "/tmp/avm_concat.txt",
        os.path.join(REPO_ROOT, ".tmp_avm_chunk_*"),
        os.path.join(REPO_ROOT, ".tmp_avm_concat.txt"),
    ):
        for p in glob.glob(pattern):
            try:
                os.remove(p)
            except OSError:
                pass
    if remove_audio_wav and os.path.exists(AUDIO_WAV):
        try:
            os.remove(AUDIO_WAV)
        except OSError:
            pass


def run_qa_sheets(keep_tmp: bool = False) -> int:
    os.makedirs(CAPTURES_DIR, exist_ok=True)
    os.makedirs(QA_TMP_DIR, exist_ok=True)
    env = os.environ.copy()
    env.setdefault("DISPLAY", ":0")
    cmd = [
        GODOT_BIN, "--path", PROJECT_DIR, SCENE_PATH,
        "--", "--qa-sheets", f"--qa-dir={QA_TMP_DIR}",
    ]
    print("Running Godot QA capture:", " ".join(cmd))
    res = subprocess.run(cmd, env=env, capture_output=True, text=True)
    print(res.stdout)
    if res.stderr.strip():
        print("STDERR:", res.stderr)
    if res.returncode != 0 or "AVM_QA_FRAMES_DONE" not in res.stdout:
        print("ERROR: Godot QA capture failed!", file=sys.stderr)
        return 1

    if not _check_console_clean(res.stdout, res.stderr, "QA"):
        return 1

    try:
        label_font = ImageFont.truetype(FONT_PATH, 16)
    except Exception:
        label_font = ImageFont.load_default()

    for sheet_name, items in QA_SHEETS:
        canvas = Image.new("RGB", (640 * 3, 360 * 2), (18, 18, 22))
        draw = ImageDraw.Draw(canvas)
        for slot, (idx, label) in enumerate(items):
            fp = os.path.join(QA_TMP_DIR, f"qa_{idx:02d}.png")
            if not os.path.exists(fp):
                print(f"MISSING QA FRAME: {fp}", file=sys.stderr)
                return 1
            im = Image.open(fp).convert("RGB").resize((640, 360), Image.Resampling.LANCZOS)
            r, c = divmod(slot, 3)
            canvas.paste(im, (c * 640, r * 360))
            draw.rectangle([c * 640 + 4, r * 360 + 4, c * 640 + 275, r * 360 + 28], fill=(12, 14, 20))
            draw.text((c * 640 + 10, r * 360 + 6), label, fill=(242, 210, 155), font=label_font)
        out_path = os.path.join(CAPTURES_DIR, sheet_name)
        canvas.save(out_path, optimize=True)
        print("Composed QA sheet:", out_path)

    if not keep_tmp:
        _cleanup_temp_files(remove_audio_wav=False)
    return 0


def render_full_movie(keep_tmp: bool = False) -> int:
    os.makedirs(CAPTURES_DIR, exist_ok=True)
    full_audio_src = REF_AUDIO_OGG if os.path.exists(REF_AUDIO_OGG) else (AUDIO_WAV if os.path.exists(AUDIO_WAV) else MASTER_AUDIO_OGG)
    trailer_audio_src = MASTER_AUDIO_OGG if os.path.exists(MASTER_AUDIO_OGG) else AUDIO_WAV
    if not os.path.exists(full_audio_src):
        print(f"Missing audio file {full_audio_src} — run generate_avm_soundtrack.py first!", file=sys.stderr)
        return 1
    if not os.path.exists(trailer_audio_src):
        print(f"Missing public trailer audio {trailer_audio_src}!", file=sys.stderr)
        return 1

    # Nettoie d'éventuels anciens fichiers temporaires à la racine du dépôt ou dans /tmp
    for pattern in (
        os.path.join(REPO_ROOT, ".tmp_avm_chunk_*"),
        os.path.join(REPO_ROOT, ".tmp_avm_concat.txt"),
    ):
        for p in glob.glob(pattern):
            try:
                os.remove(p)
            except OSError:
                pass

    env = os.environ.copy()
    env.setdefault("DISPLAY", ":0")

    # Rendu déterministe en 10 segments exacts (9×84s = 2520 frames + 1×86s = 2580 frames, total = 842.0 s = 25 260 frames @ 30 FPS)
    chunks = [
        (0, 0.0, 84.0),
        (1, 84.0, 168.0),
        (2, 168.0, 252.0),
        (3, 252.0, 336.0),
        (4, 336.0, 420.0),
        (5, 420.0, 504.0),
        (6, 504.0, 588.0),
        (7, 588.0, 672.0),
        (8, 672.0, 756.0),
        (9, 756.0, 842.0),
    ]
    seg_files = []
    n_chunks = len(chunks)
    total_expected_frames = 0
    for idx, t0, t1 in chunks:
        expected_frames = int(round((t1 - t0) * FPS))
        total_expected_frames += expected_frames
        raw_avi = f"/tmp/avm_chunk_{idx}.avi"
        seg_mp4 = f"/tmp/avm_chunk_{idx}.mp4"
        if os.path.exists(raw_avi):
            os.remove(raw_avi)
        if os.path.exists(seg_mp4):
            os.remove(seg_mp4)
        cmd = [
            GODOT_BIN, "--path", PROJECT_DIR, SCENE_PATH,
            "--audio-driver", "Dummy",
            "--write-movie", raw_avi, "--fixed-fps", str(FPS),
            "--", "--render-movie", f"--start-sec={t0:.3f}", f"--end-sec={t1:.3f}",
        ]
        print(f"[Chunk {idx+1}/{n_chunks}] Rendering {t0:.1f}s -> {t1:.1f}s ({expected_frames} frames) via Godot Movie Maker...", flush=True)
        res = subprocess.run(cmd, env=env, capture_output=True, text=True)
        if res.returncode != 0 or "AVM_MOVIE_RENDER_DONE" not in res.stdout or not os.path.exists(raw_avi):
            print(f"ERROR: Chunk {idx} failed (rc={res.returncode})!\nSTDOUT:\n{res.stdout[-1500:]}\nSTDERR:\n{res.stderr[-1500:]}", file=sys.stderr)
            return 1
        if not _check_console_clean(res.stdout, res.stderr, f"Chunk {idx+1}/{n_chunks}"):
            return 1
        print(f"[Chunk {idx+1}/{n_chunks}] Godot clean -> encoding H.264 segment (-frames:v {expected_frames})...", flush=True)
        subprocess.run([
            "ffmpeg", "-y", "-i", raw_avi,
            "-an",
            "-frames:v", str(expected_frames),
            "-c:v", "libx264", "-preset", "medium", "-crf", "19",
            "-pix_fmt", "yuv420p",
            "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
            seg_mp4,
        ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
        if not keep_tmp and os.path.exists(raw_avi):
            os.remove(raw_avi)

        info = _ffprobe_info(seg_mp4)
        v_streams = [s for s in info.get("streams", []) if s.get("codec_type") == "video"]
        if not v_streams:
            print(f"ERROR: Chunk {idx} MP4 has no video stream!", file=sys.stderr)
            return 1
        nb_frames = int(v_streams[0].get("nb_frames", 0))
        if nb_frames != expected_frames:
            print(f"ERROR: Chunk {idx} nb_frames={nb_frames} != expected {expected_frames}!", file=sys.stderr)
            return 1
        seg_files.append(seg_mp4)

    assert total_expected_frames == 20208, f"Unexpected total frames {total_expected_frames}"

    concat_list = "/tmp/avm_concat.txt"
    with open(concat_list, "w", encoding="utf-8") as fh:
        for sf in seg_files:
            fh.write(f"file '{sf}'\n")

    out_full = os.path.join(CAPTURES_DIR, "animation_vs_math_astrolabe_14m02.mp4")
    mux_cmd = [
        "ffmpeg", "-y",
        "-f", "concat", "-safe", "0", "-i", concat_list,
        "-i", full_audio_src,
        "-map", "0:v:0", "-map", "1:a:0",
        "-c:v", "copy",
        "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2",
        "-shortest", "-movflags", "+faststart",
        out_full,
    ]
    print(f"Concatenating {n_chunks} chunks & muxing 48kHz AAC audio ({os.path.basename(full_audio_src)}) -> 14:02 MP4...", flush=True)
    subprocess.run(mux_cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
    print("Encoded final 14:02 film:", out_full, flush=True)

    full_info = _ffprobe_info(out_full)
    full_v = [s for s in full_info.get("streams", []) if s.get("codec_type") == "video"]
    full_a = [s for s in full_info.get("streams", []) if s.get("codec_type") == "audio"]
    full_dur = float(full_info.get("format", {}).get("duration", 0.0))
    if not full_v or not full_a:
        print("ERROR: Final 14:02 MP4 missing video or audio stream!", file=sys.stderr)
        return 1
    full_nb = int(full_v[0].get("nb_frames", 0))
    if full_nb != 20208 or abs(full_dur - 842.0) > 0.08:
        print(f"ERROR: Final 14:02 MP4 mismatch nb_frames={full_nb}, duration={full_dur:.3f}s", file=sys.stderr)
        return 1
    if int(full_a[0].get("sample_rate", 0)) != 48000 or int(full_a[0].get("channels", 0)) != 2:
        print(f"ERROR: Final 14:02 MP4 audio format mismatch: {full_a[0]}", file=sys.stderr)
        return 1
    print(f"Verified 14:02 MP4: {full_v[0].get('width')}x{full_v[0].get('height')}, {full_nb} frames, {full_dur:.3f}s, 48kHz stereo AAC", flush=True)

    # Construit l'extrait highlight 60 s (12 clips iconiques de 5 s chacun = 60.0 s exact, < 50 MB)
    # Utilise strictement avm_master_14m02.ogg (piste procédurale libre) pour rester 100 % distribuable sur GitHub !
    clips = [10, 58, 98, 169, 249, 292, 338, 423, 453, 598, 676, 785]
    out_trailer = os.path.join(CAPTURES_DIR, "animation_vs_math_astrolabe_trailer_60s.mp4")
    fc_parts = []
    concat_in = []
    for idx, st in enumerate(clips):
        fc_parts.append(
            f"[0:v]trim=start={st}:duration=5.0,setpts=PTS-STARTPTS[v{idx}];"
            f"[1:a]atrim=start={st}:duration=5.0,asetpts=PTS-STARTPTS,"
            f"afade=t=in:st=0:d=0.18,afade=t=out:st=4.82:d=0.18[a{idx}]"
        )
        concat_in.append(f"[v{idx}][a{idx}]")
    fc = ";".join(fc_parts) + ";" + "".join(concat_in) + f"concat=n={len(clips)}:v=1:a=1[vout][aout]"
    for crf_val in (20, 23, 26):
        trailer_cmd = [
            "ffmpeg", "-y", "-i", out_full, "-i", trailer_audio_src,
            "-filter_complex", fc,
            "-map", "[vout]", "-map", "[aout]",
            "-c:v", "libx264", "-preset", "medium", "-crf", str(crf_val),
            "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
            "-c:a", "aac", "-b:a", "160k", "-ar", "48000", "-ac", "2",
            "-movflags", "+faststart",
            out_trailer,
        ]
        print(f"Building 60s highlight trailer (12 x 5s, crf={crf_val}, audio={os.path.basename(trailer_audio_src)})...", flush=True)
        subprocess.run(trailer_cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
        if os.path.getsize(out_trailer) < 50_000_000:
            break

    tr_size = os.path.getsize(out_trailer)
    tr_info = _ffprobe_info(out_trailer)
    tr_dur = float(tr_info.get("format", {}).get("duration", 0.0))
    tr_a = [s for s in tr_info.get("streams", []) if s.get("codec_type") == "audio"]
    if tr_size >= 50_000_000 or abs(tr_dur - 60.0) > 0.1 or not tr_a or int(tr_a[0].get("sample_rate", 0)) != 48000:
        print(f"ERROR: Trailer verification failed (size={tr_size}, dur={tr_dur:.3f}s)", file=sys.stderr)
        return 1
    print(f"Verified 60s trailer: {out_trailer} ({tr_size / 1024 / 1024:.2f} MB, {tr_dur:.3f}s, 48kHz stereo AAC)", flush=True)

    if not keep_tmp:
        _cleanup_temp_files(remove_audio_wav=True)
        print("Cleaned up all temporary files in /tmp/ and repo root.", flush=True)
    return 0


def render_pilot_dual(start_sec: float = 0.0, end_sec: float = 122.0, keep_tmp: bool = False) -> int:
    os.makedirs(CAPTURES_DIR, exist_ok=True)
    audio_src = REF_AUDIO_OGG if os.path.exists(REF_AUDIO_OGG) else AUDIO_WAV
    if not os.path.exists(audio_src):
        print(f"Missing audio file {audio_src}", file=sys.stderr)
        return 1
    env = os.environ.copy()
    env.setdefault("DISPLAY", ":0")
    expected_frames = int(round((end_sec - start_sec) * FPS))
    targets = [
        ("original", os.path.join(CAPTURES_DIR, "pilot_00m00_02m02_original_1to1.mp4")),
        ("astrolabe", os.path.join(CAPTURES_DIR, "pilot_00m00_02m02_astrolabe.mp4")),
    ]
    for skin, out_mp4 in targets:
        raw_avi = f"/tmp/avm_pilot_{skin}.avi"
        if os.path.exists(raw_avi):
            os.remove(raw_avi)
        cmd = [
            GODOT_BIN, "--path", PROJECT_DIR, SCENE_PATH,
            "--audio-driver", "Dummy",
            "--write-movie", raw_avi, "--fixed-fps", str(FPS),
            "--", "--render-movie", f"--start-sec={start_sec:.3f}", f"--end-sec={end_sec:.3f}",
            f"--skin={skin}",
        ]
        print(f"[Pilot {skin}] Rendering {start_sec:.1f}s -> {end_sec:.1f}s ({expected_frames} frames @ {FPS} FPS)...", flush=True)
        res = subprocess.run(cmd, env=env, capture_output=True, text=True)
        if res.returncode != 0 or "AVM_MOVIE_RENDER_DONE" not in res.stdout or not os.path.exists(raw_avi):
            print(f"ERROR: Pilot {skin} failed (rc={res.returncode})\nSTDOUT:\n{res.stdout[-1500:]}\nSTDERR:\n{res.stderr[-1500:]}", file=sys.stderr)
            return 1
        if not _check_console_clean(res.stdout, res.stderr, f"Pilot-{skin}"):
            return 1
        print(f"[Pilot {skin}] Godot clean -> encoding H.264 + muxing 48kHz audio -> {out_mp4}", flush=True)
        subprocess.run([
            "ffmpeg", "-v", "error", "-y",
            "-i", raw_avi,
            "-ss", f"{start_sec:.4f}", "-t", f"{end_sec - start_sec:.4f}", "-i", audio_src,
            "-map", "0:v:0", "-map", "1:a:0",
            "-frames:v", str(expected_frames),
            "-c:v", "libx264", "-preset", "medium", "-crf", "18",
            "-pix_fmt", "yuv420p",
            "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
            "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2",
            "-shortest", "-movflags", "+faststart",
            out_mp4,
        ], check=True)
        if not keep_tmp and os.path.exists(raw_avi):
            os.remove(raw_avi)
        info = _ffprobe_info(out_mp4)
        v_s = [s for s in info.get("streams", []) if s.get("codec_type") == "video"]
        nb = int(v_s[0].get("nb_frames", 0)) if v_s else 0
        print(f"[Pilot {skin}] Verified: {nb} frames, {float(info['format']['duration']):.2f}s", flush=True)
        if nb != expected_frames:
            print(f"ERROR: Pilot {skin} nb_frames={nb} != {expected_frames}", file=sys.stderr)
            return 1
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--qa-only", action="store_true")
    ap.add_argument("--movie-only", action="store_true")
    ap.add_argument("--render-all", action="store_true")
    ap.add_argument("--pilot", action="store_true")
    ap.add_argument("--keep-tmp", action="store_true")
    args = ap.parse_args()
    if args.pilot:
        return render_pilot_dual(0.0, 122.0, keep_tmp=args.keep_tmp)
    if args.qa_only:
        return run_qa_sheets(keep_tmp=args.keep_tmp)
    if args.movie_only:
        return render_full_movie(keep_tmp=args.keep_tmp)
    if args.render_all:
        if run_qa_sheets(keep_tmp=args.keep_tmp) != 0:
            return 1
        return render_full_movie(keep_tmp=args.keep_tmp)
    return run_qa_sheets(keep_tmp=args.keep_tmp)


if __name__ == "__main__":
    sys.exit(main())
