"""Install the standalone NOVA scene in the local OBS collection while OBS is closed."""
import datetime
import json
import os
from pathlib import Path
import subprocess
import sys
import uuid

SCENE = "NOVA Overlay"
SOURCE = "NOVA Stream Code"
HTML = Path(__file__).resolve().with_name("overlay.html")
COLLECTION = Path(os.environ["APPDATA"]) / "obs-studio/basic/scenes/Untitled.json"


def check_closed():
    result = subprocess.check_output(
        ["tasklist.exe", "/FI", "IMAGENAME eq obs64.exe", "/FO", "CSV", "/NH"]
    )
    if b"obs64.exe" in result.lower():
        raise SystemExit("Close OBS before running the installer.")


def extend(data):
    existing = {src["name"]: src for src in data["sources"]}
    if SCENE in existing or SOURCE in existing:
        raise SystemExit("A NOVA overlay source or scene already exists. No changes made.")
    parent = existing[data["current_scene"]]
    width, height = data["resolution"]["x"], data["resolution"]["y"]
    left, top = width - 640 - 36, 32
    def source(name, kind, settings):
        return dict(name=name, id=kind, versioned_id=kind, uuid=str(uuid.uuid4()),
                    prev_ver=parent["prev_ver"], settings=settings, mixers=0, sync=0,
                    flags=0, volume=1.0, balance=0.5, enabled=True, muted=False,
                    hotkeys={}, private_settings={})
    browser = source(SOURCE, "browser_source", {
        "is_local_file": True, "local_file": HTML.as_posix(),
        "width": 640, "height": 232, "shutdown": True,
        "restart_when_active": False, "webpage_control_level": 0,
    })
    def xy(x, y):
        return dict(x=x, y=y)
    item = dict(name=SOURCE, source_uuid=browser["uuid"], id=1, visible=True,
                locked=False, rot=0.0, align=5, bounds_type=0, bounds_align=0,
                bounds_crop=False, crop_left=0, crop_right=0, crop_top=0, crop_bottom=0,
                pos=xy(left, top), pos_rel=xy((2*left-width)/height, 2*top/height-1),
                scale_ref=xy(width, height), scale=xy(1,1), scale_rel=xy(1,1),
                bounds=xy(0,0), bounds_rel=xy(0,0), group_item_backup=False,
                scale_filter="disable", blend_method="default", blend_type="normal",
                show_transition={"duration":0}, hide_transition={"duration":0}, private_settings={})
    scene = source(SCENE, "scene", dict(id_counter=1, custom_size=False, items=[item]))
    scene["canvas_uuid"] = parent["canvas_uuid"]
    data["sources"].extend([browser, scene])
    data["scene_order"].append({"name":SCENE})


def install():
    check_closed()
    original = COLLECTION.read_bytes()
    data = json.loads(original)
    assert data["name"] == "Untitled" and data["version"] == 2
    assert HTML.is_file() and HTML.with_name("display.js").is_file()
    extend(data)
    payload = json.dumps(data, ensure_ascii=False, indent=4, allow_nan=False).encode("utf-8")
    verify = json.loads(payload)
    assert verify == data
    del verify["sources"][-2:]
    verify["scene_order"].pop()
    assert verify == json.loads(original)
    if "--apply" not in sys.argv:
        print("Validated scene addition. Dry run only.")
        return
    stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    backup = COLLECTION.with_suffix(".json.before-nova-" + stamp + ".bak")
    temporary = COLLECTION.with_suffix(".json.nova-" + stamp + ".tmp")
    with backup.open("xb") as file:
        file.write(original)
    with temporary.open("xb") as file:
        file.write(payload)
    check_closed()
    if COLLECTION.read_bytes() != original or backup.read_bytes() != original:
        raise SystemExit("Collection changed, stopped before replacing it.")
    os.replace(temporary, COLLECTION)
    assert COLLECTION.read_bytes() == payload
    print(f"Installed {SCENE} with browser source {SOURCE}. Current scene unchanged.")
    print(f"Backup: {backup}")


if __name__ == "__main__":
    install()
