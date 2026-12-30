import sys

import client as c

c.scenario("station_save_reload")
c.setup(["minecraft:coal 2", "minecraft:lava_bucket"])
c.use()
c.cmd("tick freeze")
c.wait(10)
c.shift(248, 247)
c.cmd("tick step 12t")
c.wait(20)
c.add(type="tree_has", label="Energy 7500/1000000 FE")
c.hover(247, 148)
c.shot("presave")
c.close()
c.cmd("save-all flush")
c.wait(8)
c.data["relaunch"] = {"reuse_game_dir": True, "world": c.data["world"]["name"]}
c.steps = c.data["reload_steps"] = []
c.state("client.ready", True)
c.screen(None)
c.cmd("tick unfreeze")
c.wait(38)
c.wait(32)
c.add(
    type="block_state",
    pos=[0, 64, 4],
    block=c.S,
    props={"active": False, "facing": "north"},
)
c.select(8)
c.at()
c.use()
c.hover(247, 148)
c.shot("restored")
c.add(type="tree_has", label="Energy 40000/1000000 FE")
c.inventory("minecraft:coal", 0)
c.cmd("tick freeze")
c.wait(10)
c.shift(266, 247)
c.cmd("tick step 2t")
c.wait(10)
c.add(type="tree_has", label="Energy 41250/1000000 FE")
c.close()
# The station stays loaded. No real-time progress while the menu is
# closed and the server is frozen. See unload.py for a ticketed column.
for _ in range(3):
    c.wait(45)
c.at()
c.select(8)
c.use()
c.hover(247, 148)
c.shot("reopened")
c.add(type="tree_has", label="Energy 41250/1000000 FE")
c.cmd("tick step 1t")
c.wait(8)
c.add(type="tree_has", label="Energy 41875/1000000 FE")
c.cmd("setblock 0 64 4 minecraft:air destroy")
c.screen(None)
c.cmd("tick unfreeze")
c.wait(15)
c.inventory(c.S, 1)
c.inventory("minecraft:bucket", 1)
c.save(sys.argv[1])
