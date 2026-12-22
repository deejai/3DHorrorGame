#!/usr/bin/env python3
"""Generates pictures with FLUX.2 klein 4B through stable-diffusion.cpp, inside a fixed video memory budget.
Reference portraits are shrunk first: every pixel of a reference costs video memory.

    make.py JOBS.json [--force] NAME ...

Pictures are written to the folder you run it in. Set SD_DIR and FLUX_DIR if the tools live elsewhere (see README.md)."""
import json, os, subprocess, sys, time
from pathlib import Path
SD = Path(os.environ.get("SD_DIR", Path.home() / ".cache/fmvgame/sd")); M = Path(os.environ.get("FLUX_DIR", Path.home() / ".cache/fmvgame/models/flux2")); HERE = Path.cwd()
args = sys.argv[1:]; force = "--force" in args; args = [a for a in args if a != "--force"]
jobs = {j["name"]: j for j in json.loads(Path(args[0]).read_text())}
small = HERE / "small"; small.mkdir(exist_ok=True)
for name in args[1:]:
    j = jobs[name]; png = HERE / f"{name}.png"
    if png.exists() and not force: continue
    cmd = ["nice", "-n", "10", str(SD / "sd-cli"), "--diffusion-model", str(M / "flux-2-klein-4b-Q4_0.gguf"), "--llm", str(M / "Qwen3-4B-Q4_K_M.gguf"),
           "--vae", str(M / "flux2-klein-vae.safetensors"), "--max-vram", os.environ.get("MAXVRAM", "4.3"), "--mmap", "--vae-tiling", "--cfg-scale", "1.0",
           "--steps", str(j.get("steps", 4)), "-W", str(j["width"]), "-H", str(j["height"]), "-s", str(j["seed"]), "-p", j["prompt"], "-o", str(png)]
    for i, r in enumerate(j.get("refs", [])):
        src = (HERE / r).resolve()
        if i > 0:  # the first picture is the scene itself; the others only show a face or a style
            out = small / (src.stem + ".png"); subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(src), "-vf", "scale='min(576,iw)':-2", "-frames:v", "1", str(out)], check=True, stdin=subprocess.DEVNULL); src = out
        cmd += ["-r", str(src)]
    t = time.time(); r = subprocess.run(cmd, env={**os.environ, "LD_LIBRARY_PATH": str(SD)}, capture_output=True, text=True)
    (HERE / "last.log").write_text(r.stdout + r.stderr)
    if r.returncode or not png.exists(): sys.exit(f"{name}: failed\n{(r.stdout + r.stderr)[-1200:]}")
    (HERE / f"{name}.json").write_text(json.dumps({**j, "seconds": round(time.time() - t), "model": "FLUX.2 klein 4B Q4_0, stable-diffusion.cpp Vulkan, RX 580"}, indent=1))
    print(f"{name}: {round(time.time() - t)} s", flush=True)
