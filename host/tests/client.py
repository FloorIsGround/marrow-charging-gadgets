import json

S = "charginggadgets:charging_station"
SCREEN = "com.marrow.mc264.MarrowScreen"


def scenario(name, scale=2):
    global data, steps
    steps = []
    data = {
        "version": 1,
        "id": name,
        "mc_versions": ["26.4.1"],
        "strict_input": True,
        "strict_logs": True,
        "timeout_ms": 200000,
        "mods": ["charginggadgets"],
        "viewport": [640 * scale, 360 * scale],
        "gui_scale": scale,
        "allow_log_patterns": [
            "Failed to fetch user properties",
            "Failed to fetch Realms feature flags",
            "MinecraftClientHttpException[type=HTTP_ERROR, status=401",
        ],
        "env": {"ALSOFT_DRIVERS": "null"},
        "options": {
            "tutorialStep": "none",
            "narrator": 0,
            "soundCategory_master": 0,
            "soundCategory_music": 0,
            "guiScale": scale,
            "overrideWidth": 640 * scale,
            "overrideHeight": 360 * scale,
            "bobView": False,
            "pauseOnLostFocus": False,
        },
        "world": {
            "name": name,
            "preset": "superflat",
            "mode": "creative",
            "cheats": True,
            "time": 6000,
            "weather": "clear",
            "difficulty": "peaceful",
        },
        "steps": steps,
        "assertions": [
            {"type": "state_eq", "field": "mc_version", "value": "26.4.1"},
            {"type": "state_eq", "field": "trap_count", "value": 0},
            {"type": "state_eq", "field": "quarantined_count", "value": 0},
            {"type": "ring_counters", "dropped_commands": 0},
            {
                "type": "logs_absent",
                "patterns": [
                    "TRAP_",
                    "CMD_EXEC_FAIL",
                    "HOOK_REENTRY_SKIPPED",
                    "Charging Station save unreadable",
                    "Charging Station checkpoint failed",
                    "Charging Station save failed",
                    "Charging Station drop refused",
                    "Charging Station could not",
                ],
            },
        ],
    }
    state("client.ready", True)
    state("client.screen_class", None)


def add(**entry):
    steps.append(entry)


def state(field, value):
    add(type="wait_state", field=field, value=value, timeout_ms=10000, poll_ms=35)


def screen(value=SCREEN):
    state("client.screen_class", value)


def act(t, **body):
    add(method="POST", path="/act", body=dict(type=t, **body))


def cmd(text):
    act("cmd", text="/" + text)


def wait(n=5):
    add(method="POST", path="/wait", body={"ticks": n})


def idle():
    state("client.synth_queue_len", 0)


def shot(name):
    wait(4)
    add(
        method="GET",
        path="/screenshot?stage=final",
        expect_status=200,
        expect_content_type="image/png",
        save=name + ".png",
    )
    add(type="pixel_sanity", file=name + ".png", reject_blank=True)


def key(k, action="tap"):
    act("key", key=k, action=action)
    idle()
    wait(2)


def hover(x, y):
    act("mouse_move", x=x, y=y, space="gui")
    idle()
    wait(3)


def click(x=320, y=180, b=0, move=True):
    if move:
        hover(x, y)
    act("click", button=b, action="tap", x=x, y=y, space="gui")
    idle()
    wait(5)


def shift(x, y):
    hover(x, y)
    key("ShiftLeft", "down")
    click(x, y, move=False)
    key("ShiftLeft", "up")


def inventory(item, n):
    add(type="item_total_eq", item=item, expected=n)


def at(x=0):
    act("teleport", pos=[x + 0.5, 64, 1.5], yaw=0, pitch=22, dim=0)
    idle()
    wait(10)


def select(n):
    act("select_hotbar", slot=n)
    idle()
    wait(4)


def setup(items):
    cmd("fill -5 63 -5 9 63 9 minecraft:stone")
    at()
    cmd("setblock 0 64 4 " + S + "[facing=north,active=false]")
    cmd("gamemode survival @p")
    for i, item in enumerate(items):
        cmd(f"item replace entity @p hotbar.{i} with " + item)
    select(8)
    wait(10)
    add(type="block_state", pos=[0, 64, 4], block=S)


def use():
    click(b=1, move=False)
    screen()
    wait(6)


def close():
    key("Escape")
    screen(None)
    wait(6)


def table(slot, shift=False):
    if shift:
        key("ShiftLeft", "down")
    add(type="click_node", id_suffix="table." + slot, button=0, action="tap")
    idle()
    wait(6)
    if shift:
        key("ShiftLeft", "up")


def save(path):
    with open(path, "w") as f:
        json.dump(data, f, indent=2)
