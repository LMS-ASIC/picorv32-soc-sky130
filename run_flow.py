"""Run from RTL through GDS export, before layout-specific ECO."""
import argparse
from pathlib import Path
import subprocess

parser = argparse.ArgumentParser()
parser.add_argument("--pdks", type=Path, required=True, help="parent of sky130A")
parser.add_argument("--image", default="efabless/openlane2:2.0.3")
parser.add_argument("--split", action="store_true", help="enable pinned net split with topology guard")
parser.add_argument("--check", action="store_true", help="load configuration only")
args = parser.parse_args()
root = Path(__file__).resolve().parent
pdks = args.pdks.resolve(strict=True)
macro = pdks / "sky130A/libs.ref/sky130_sram_macros"
for kind in ("lib", "gds", "lef", "spice"):
    name = "sky130_sram_1kbyte_1rw1r_32x256_8"
    if kind == "lib":
        name += "_TT_1p8V_25C"
    if not (macro / kind / (name + "." + kind)).is_file():
        parser.error("Missing macro view: " + kind)
configs = ["/work/config.json", "/work/sram_read_buffers.json"]
entry = ["python3", "/work/run_split_slow_net.py"] if args.split else ["openlane"]
command = entry + ["--manual-pdk", "--pdk-root", "/pdks", "--pdk", "sky130A",
                   "--to", "KLayout.StreamOut"] + configs
if args.check:
    code = ("import run_split_slow_net as m; "
            + ("m.Classic.Steps=[m.SplitSlowNetPlacement if s is m.DetailedPlacement else s for s in m.Classic.Steps]; " if args.split else "")
            + "c=m.Classic(" + repr(configs) + ",pdk_root='/pdks',pdk='sky130A').config; "
            + "print(c['DESIGN_NAME'], c['CLOCK_PERIOD'], c['GRT_ANTENNA_MARGIN'])")
    command = ["python3", "-B", "-c", code]
subprocess.run(["docker", "run", "--rm", "--pull", "never", "--network", "none",
                "-v", str(pdks)+":/pdks:ro", "-v", str(root)+":/work"+(":ro" if args.check else ""),
                "-w", "/work", args.image, *command], check=True)
