import json
import sys
from pathlib import Path

screen = "com.marrow.mc264.MarrowScreen"
station = "charginggadgets:charging_station"
folder = Path(sys.argv[1])


def co(name):
    return {"type": "barrier", "name": name, "timeout_ms": 90000}


def cmd(text, expect=None, delay=240):
    d = {"type": "server_cmd", "text": text, "wait_ms": delay}
    if expect:
        d["expect_log"] = "[Server] " + expect
    return d


def block(flag, marker):
    return cmd(
        "execute if block 0 65 4 "
        + station
        + "[active="
        + flag
        + "] run say "
        + marker,
        marker,
    )


def inv(who, n, marker):
    return [
        cmd(
            "execute store result score #count cg run clear "
            + who
            + " minecraft:coal 0"
        ),
        cmd(
            "execute if score #count cg matches " + str(n) + " run say " + marker,
            marker,
        ),
    ]


def pause(ms=400):
    return {"type": "wait", "ms": ms}


def state(field, expected):
    return {
        "type": "assert_state",
        "path": field,
        "equals": expected,
        "timeout_ms": 10000,
    }


def click(x, y, button=0):
    return {
        "type": "click",
        "button": button,
        "x": x,
        "y": y,
        "action": "tap",
        "space": "gui",
    }


def shift(x, y):
    return [
        {"type": "mouse_move", "x": x, "y": y, "space": "gui"},
        pause(200),
        {"type": "key", "key": "ShiftLeft", "action": "down"},
        pause(180),
        click(x, y),
        pause(230),
        {"type": "key", "key": "ShiftLeft", "action": "up"},
        pause(600),
    ]


def shot(name):
    return {"type": "screenshot", "file": name + ".png"}


for sender in (True, False):
    steps = [co("joined")]
    if sender:
        steps.extend(
            [
                cmd("scoreboard objectives add cg dummy"),
                cmd("forceload add 0 0", delay=1500),
                cmd("fill -4 64 -3 4 64 10 minecraft:stone"),
                cmd("setblock 0 65 4 " + station + "[facing=north,active=false]"),
                cmd("tp StationA 0.5 65 1.5 0 22"),
                cmd("tp StationB 0.5 65 7.5 180 22"),
                cmd("gamemode survival @a"),
                cmd("item replace entity StationA hotbar.0 with minecraft:coal 8"),
                cmd("tick freeze"),
                block("false", "CG_INITIAL"),
            ]
        )
    steps.extend(
        [
            co("ready"),
            {"type": "select_hotbar", "slot": 8},
            pause(1000),
            click(320, 180, 1),
            state("client.screen_class", screen),
            co("opened"),
        ]
    )
    if sender:
        steps.extend(shift(248, 247))
        steps.extend(
            [
                block("true", "CG_STARTED"),
                *inv("StationA", 0, "CG_DEBIT"),
                cmd("tick step 1t", delay=800),
            ]
        )
    steps.extend(
        [
            co("burning"),
            pause(700),
            shot("shared"),
            state("client.screen_class", screen),
            co("both-see"),
        ]
    )
    if not sender:
        steps.extend(shift(305, 148))
        steps.extend(inv("StationB", 7, "CG_CREDIT"))
    steps.extend([co("received"), pause(500), shot("removed")])
    if sender:
        steps.extend(shift(305, 148))
        steps.extend(
            [
                *inv("StationA", 0, "CG_NO_DUPE"),
                cmd("tick step 31t", delay=2100),
                block("false", "CG_FINISHED"),
                cmd("setblock 0 65 4 minecraft:air destroy"),
                cmd("tick unfreeze"),
            ]
        )
    steps.extend(
        [
            co("broken"),
            state("client.screen_class", None),
            state("trap_count", 0),
            state("quarantined_count", 0),
            co("done"),
        ]
    )
    name = "StationA" if sender else "StationB"
    (folder / (name + ".json")).write_text(
        json.dumps(
            {
                "name": name,
                "steps": steps,
                "expect_shots": ["shared.png", "removed.png"],
                "expect_logs": ["Charging Gadgets 0.2.0 initialized"],
                "forbid_logs": [
                    "HOOK_REENTRY_SKIPPED",
                    "CMD_EXEC_FAIL",
                    "Charging Station save unreadable",
                ],
            },
            indent=2,
        )
    )
