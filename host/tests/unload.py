"""Check actual server chunk residency in an integrated world."""

import sys

import client as c

c.scenario("charging_unload")
c.data["mods"].append("station-unload")
c.cmd("fill -5 63 -5 9 63 9 minecraft:stone")
c.at()
c.cmd("forceload add 1027 -1021")
for _ in range(3):
    c.wait(40)
c.cmd("setblock 1027 200 -1021 " + c.S + "[facing=north,active=false]")
c.wait(15)
c.cmd(
    'setblock 1027 201 -1021 minecraft:hopper[facing=down]{Items:[{Slot:0b,id:"minecraft:coal_block",count:5}]}'
)
c.wait(48)
c.cmd("tick freeze")
c.wait(10)
c.cmd("setblock 0 204 2 minecraft:gold_block")
c.shot("before_release")
c.cmd("forceload remove 1027 -1021")
c.wait(12)
c.cmd("tick rate 100")
c.cmd("tick step 400t")
for _ in range(9):
    c.wait(50)
c.cmd("save-all flush")
c.wait(20)
c.cmd("setblock 0 204 2 minecraft:lapis_block")
c.shot("away")
c.cmd("tick step 120t")
for _ in range(3):
    c.wait(50)
c.cmd("tick rate 20")
c.cmd("forceload add 1027 -1021")
c.wait(50)
c.cmd("setblock 0 204 2 minecraft:diamond_block")
c.wait(20)
c.cmd("fill 1026 199 -1025 1028 199 -1020 minecraft:stone")
c.act("teleport", pos=[1027.5, 200, -1023.5], yaw=0, pitch=22, dim=0)
c.idle()
c.wait(35)
c.add(type="block_state", pos=[1027, 200, -1021], block=c.S, props={"active": True})
c.use()
c.hover(247, 148)
c.shot("after_reload")
c.close()
c.cmd("tick unfreeze")
c.wait(8)
c.save(sys.argv[1])
