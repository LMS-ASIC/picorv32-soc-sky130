"""Run the UART RX -> behavioral RAM -> TX test without a PDK."""
from pathlib import Path
import subprocess
root = Path(__file__).resolve().parent
build = root / "build"
build.mkdir(exist_ok=True)
sources = ["src/vendor/picorv32.v", "src/vendor/simpleuart.v",
           "src/boot_rom.v", "src/soc_ram.v", "src/picorv32_soc.v",
           "sim/tb_picorv32_echo.sv"]
subprocess.run(["iverilog", "-g2012", "-s", "tb_picorv32_echo", "-o", "echo.vvp",
                *[str(root / f) for f in sources]], cwd=build, check=True)
result = subprocess.run(["vvp", "echo.vvp"], cwd=build, text=True, stdout=subprocess.PIPE, check=True)
print(result.stdout)
if "PASS UART_RAM_ECHO bytes=2" not in result.stdout:
    raise SystemExit("Expected UART echo result missing")
