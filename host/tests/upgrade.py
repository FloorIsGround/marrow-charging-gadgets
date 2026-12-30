"""Use the real modification table, then oversupply an upgraded tool."""

import sys

import client as c

tool = "mininggadgets:mininggadget"
battery = "mininggadgets:upgrade_battery_1"


c.scenario("charging_upgrade")
c.data["mods"].append("mininggadgets")
c.setup([tool, battery, "minecraft:coal_block 11"])
c.cmd("setblock 4 64 4 mininggadgets:modificationtable")
c.at(4)
c.use()
c.shot("table")
c.table("hotbar_0", True)
c.inventory(tool, 0)
c.table("hotbar_1", True)
c.inventory(battery, 0)
c.shot("installed")
c.table("gadget")
c.table("hotbar_0")
c.inventory(tool, 1)
c.close()
c.at()
c.select(8)
c.use()
c.cmd("tick freeze")
c.wait(8)
c.shift(248, 247)
c.inventory(tool, 0)
c.shift(284, 247)
c.inventory("minecraft:coal_block", 0)
c.shot("upgrade_begin")
c.close()
c.cmd("tick rate 100")
c.cmd("tick step 3520t")
for _ in range(72):
    c.wait(50)
c.cmd("tick rate 20")
c.wait(8)
c.add(type="block_state", pos=[0, 64, 4], block=c.S, props={"active": False})
c.use()
c.hover(359, 148)
c.shot("upgrade_full")
# Eleven coal blocks supply 2.2M FE. A base tool would leave 1M in the
# buffer and one block unburnt. Battery I must accept exactly 2M.
c.add(type="tree_has", label="Energy 200000/1000000 FE")
c.shift(359, 148)
c.shift(305, 148)
c.inventory(tool, 1)
c.inventory("minecraft:coal_block", 0)
c.add(type="meta_id_preserved", item=tool, require_nonzero_meta=True)
c.close()
c.cmd("tick unfreeze")
c.wait(8)
c.save(sys.argv[1])
