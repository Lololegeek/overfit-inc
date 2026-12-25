"""Prépare la copie du projet pour le Quest : réglages XR dans project.godot et
préréglage d'export « Quest » dans export_presets.cfg.

    python3 tools/quest/configure.py <dossier du projet copié> <version X.Y.Z>
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

MAIN_SCENE = "res://src/vr/vr_game.tscn"

# Réglages du projet, par section. Le suivi des mains est lu directement ou,
# quand on tient les manettes, déduit de la position des doigts dessus.
SETTINGS: dict[str, dict[str, str]] = {
    "xr": {
        "openxr/enabled": "true",
        "openxr/form_factor": "0",
        "openxr/view_configuration": "1",
        "openxr/reference_space": "2",
        "openxr/environment_blend_mode": "0",
        # Vrai par défaut : l'export demanderait le suivi des yeux.
        "openxr/foveation_eye_tracked": "false",
        "openxr/submit_depth_buffer": "false",
        "openxr/startup_alert": "false",
        "openxr/extensions/hand_tracking": "true",
        "openxr/extensions/hand_tracking_unobstructed_data_source": "true",
        "openxr/extensions/hand_tracking_controller_data_source": "true",
        "openxr/extensions/hand_interaction_profile": "true",
        "openxr/extensions/meta/hand_tracking_aim": "true",
        "openxr/extensions/meta/dynamic_resolution": "true",
        "shaders/enabled": "true",
    },
}

OPTIONS: dict[str, str] = {
    "gradle_build/use_gradle_build": "true",
    "gradle_build/gradle_build_directory": '""',
    "gradle_build/android_source_template": '""',
    "gradle_build/compress_native_libraries": "false",
    "gradle_build/export_format": "0",
    "gradle_build/min_sdk": '"32"',
    "gradle_build/target_sdk": '"34"',
    "architectures/armeabi-v7a": "false",
    "architectures/arm64-v8a": "true",
    "architectures/x86": "false",
    "architectures/x86_64": "false",
    "package/unique_name": '"com.lololegeek.overfitinc.vr"',
    "package/name": '"Overfit Inc. VR"',
    "package/signed": "true",
    "package/app_category": "2",
    "package/retain_data_on_uninstall": "false",
    "package/exclude_from_recents": "false",
    "package/show_in_android_tv": "false",
    "package/show_in_app_library": "true",
    "package/show_as_launcher_app": "false",
    "launcher_icons/main_192x192": '"res://assets/branding/icon_192.png"',
    "launcher_icons/adaptive_foreground_432x432": '"res://assets/branding/icon_foreground_432.png"',
    "launcher_icons/adaptive_background_432x432": '"res://assets/branding/icon_background_432.png"',
    "graphics/opengl_debug": "false",
    "xr_features/xr_mode": "1",
    "xr_features/enable_meta_plugin": "true",
    "meta_xr_features/hand_tracking": "1",
    "meta_xr_features/hand_tracking_frequency": "1",
    "meta_xr_features/quest_2_support": "true",
    "meta_xr_features/quest_3_support": "true",
    "meta_xr_features/quest_pro_support": "true",
    "meta_xr_features/passthrough": "0",
    "meta_xr_features/eye_tracking": "0",
    "meta_xr_features/face_tracking": "0",
    "meta_xr_features/body_tracking": "0",
    "meta_xr_features/boundary_mode": "0",
    "screen/immersive_mode": "true",
    "permissions/internet": "false",
    "permissions/vibrate": "true",
}


def set_in_section(text: str, section: str, values: dict[str, str]) -> str:
    """Ajoute ou remplace des clés d'une section d'un fichier .godot."""
    header = f"[{section}]"
    if header not in text:
        text = text.rstrip() + f"\n\n{header}\n\n"
    start = text.index(header) + len(header)
    following = text.find("\n[", start)
    end = following if following >= 0 else len(text)
    body = text[start:end]
    for key, value in values.items():
        body = re.sub(rf"(?m)^{re.escape(key)}=.*\n?", "", body)
        body = body.rstrip("\n") + f"\n{key}={value}\n"
    return text[:start] + body + text[end:]


def main() -> None:
    project = Path(sys.argv[1])
    version = sys.argv[2]
    path = project / "project.godot"
    text = path.read_text(encoding="utf-8")
    for section, values in SETTINGS.items():
        text = set_in_section(text, section, values)
    text = re.sub(r'(?m)^run/main_scene=.*$', f'run/main_scene="{MAIN_SCENE}"', text)
    text = re.sub(r'(?m)^config/version=.*$', f'config/version="{version}"', text)
    path.write_text(text, encoding="utf-8")

    numbers = [int(part) for part in re.findall(r"\d+", version)[:3]] + [0, 0, 0]
    code = max(1, numbers[0] * 10000 + numbers[1] * 100 + numbers[2])
    options = dict(OPTIONS, **{"version/code": str(code), "version/name": f'"{version}"'})
    preset = [
        "[preset.0]", "", 'name="Quest"', 'platform="Android"', "runnable=true", "advanced_options=true",
        "dedicated_server=false", 'custom_features="quest"', 'export_filter="all_resources"',
        'include_filter="data/*.json"', 'exclude_filter="tests/*, tools/*, addons/gut/*, art/*"',
        'export_path=""', "encrypt_pck=false", "encrypt_directory=false", "script_export_mode=2", "",
        "[preset.0.options]", "",
    ] + [f"{key}={value}" for key, value in options.items()]
    (project / "export_presets.cfg").write_text("\n".join(preset) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
