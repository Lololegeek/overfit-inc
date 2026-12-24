"""Pièces isolées de l'atelier de montage (PC et serveurs)."""

from __future__ import annotations

import pc_parts as pc
from registry import model


def _part(name: str, build) -> None:
    def make(m) -> None:
        m.grounded = False
        build(m)
    make.__name__ = name
    model("parts", name)(make)


_part("case_mid", pc.case_frame)
_part("case_glass", pc.case_glass)
_part("chassis_4u", pc.chassis_4u)
_part("server_lid", pc.server_lid)
_part("motherboard", pc.motherboard)
_part("server_board", lambda m: pc.motherboard(m, server=True))
_part("cpu", pc.cpu)
_part("cpu_server", lambda m: pc.cpu(m, big=True))
_part("paste", pc.paste)
_part("cooler", pc.cooler)
_part("server_heatsink", pc.server_heatsink)
_part("ram", pc.ram)
_part("ram_rgb", lambda m: pc.ram(m, rgb=True))
_part("nvme", pc.nvme)
_part("psu", pc.psu)
_part("psu_cheap", lambda m: pc.psu(m, tone="#b9b4a4", label="1500 W*"))
_part("server_psu", pc.server_psu)
_part("fan", lambda m: pc.fan(m, 0.12))
_part("fan_rgb", lambda m: pc.fan(m, 0.12, glow=True))
_part("fan_module", pc.fan_module)
_part("gpu_red", lambda m: pc.gpu(m, 2, "#24272c", "#ff4a3a", "RADEOM"))
_part("gpu_green", lambda m: pc.gpu(m, 3, "#2a2d30", "#7dff5a", "GEFARCE"))
_part("gpu_blue", lambda m: pc.gpu(m, 2, "#e4e6e8", "#4aa8ff", "INTOL"))
_part("gpu_gold", lambda m: pc.gpu(m, 3, "#c39a3a", "#ff4ad0", "DRAGON"))
_part("gpu_server", pc.gpu_server)
_part("plug_atx", lambda m: pc.plug(m, 12))
_part("plug_pcie", lambda m: pc.plug(m, 4, accent="#59b8ff"))
