"""Charge all three installed Mining Gadgets batteries via the public FE port."""

import sys

import client as c

c.scenario("charging_installed_cells", 3)
c.data["mods"].extend(["mininggadgets", "installed-meter"])
c.data["timeout_ms"] = 295000
c.setup([])
c.cmd("setblock 6 64 4 mininggadgets:modificationtable")
c.cmd("tick freeze")
c.wait(8)
tools = ["mininggadgets:mininggadget" + suffix for suffix in ("", "_simple", "_fancy")]
for i, tool in enumerate(tools):
    x = i * 2
    upgrade = "mininggadgets:upgrade_battery_" + str(i + 1)
    if x:
        c.cmd(f"setblock {x} 64 4 {c.S}[facing=north,active=false]")
    c.cmd("item replace entity @p hotbar.0 with " + tool)
    c.cmd("item replace entity @p hotbar.1 with " + upgrade)
    c.at(6)
    c.use()
    c.table("hotbar_0", True)
    c.inventory(tool, 0)
    c.table("hotbar_1", True)
    c.inventory(upgrade, 0)
    c.shot(f"installed_{i + 1}")
    c.table("gadget")
    c.table("hotbar_0")
    c.inventory(tool, 1)
    c.close()
    c.at(x)
    c.select(8)
    c.use()
    c.shift(248, 247)
    c.inventory(tool, 0)
    c.add(type="tree_has", label="Energy 0/1000000 FE")
    c.close()
c.cmd("setblock 7 64 4 minecraft:gold_block")
c.wait(8)
c.cmd("tick rate 100")
c.cmd("tick step 4040t")
for _ in range(83):
    c.wait(50)
c.cmd("tick rate 20")
c.wait(8)
for i, tool in enumerate(tools):
    x = i * 2
    c.at(x)
    c.add(type="block_state", pos=[x, 64, 4], block=c.S, props={"active": False})
    c.select(8)
    c.use()
    c.add(type="tree_has", label="Energy 33/1000000 FE")
    c.hover(441, 120)
    c.shot(f"occupied_{i + 1}")
    c.hover(359, 148)
    c.shot(f"charged_{i + 1}")
    c.shift(359, 148)
    c.inventory(tool, 1)
    c.add(type="meta_id_preserved", item=tool, require_nonzero_meta=True)
    c.close()
c.cmd("tick unfreeze")
c.wait(8)
c.save(sys.argv[1])
