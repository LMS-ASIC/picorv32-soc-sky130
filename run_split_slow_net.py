from pathlib import Path

from openlane.config import Variable
from openlane.flows.classic import Classic
from openlane.steps.openroad import DetailedPlacement


class SplitSlowNetPlacement(DetailedPlacement):
    config_vars = DetailedPlacement.config_vars + [
        Variable(
            "SOC_SPLIT_SLOW_NET",
            bool,
            "Split the two distant loads on the 20 ns SRAM-read baseline net.",
            default=True,
        )
    ]

    def get_script_path(self) -> str:
        return str(Path(__file__).with_name("split_slow_net.tcl"))


if __name__ == "__main__":
    Classic.Steps = [
        SplitSlowNetPlacement if step is DetailedPlacement else step
        for step in Classic.Steps
    ]
    from openlane.__main__ import cli

    cli()
