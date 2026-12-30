import sys

import client as c

scale = int(sys.argv[1])
c.scenario("charging_review_" + str(scale), scale)


def energy(n):
    c.add(type="tree_has", label="Energy " + str(n) + "/1000000 FE")


def active(value):
    c.add(
        type="block_state",
        pos=[0, 64, 4],
        block=c.S,
        props={"facing": "north", "active": value},
    )


c.setup(["minecraft:coal_block 6", "minecraft:dirt 3"])
c.cmd("setblock 4 64 4 minecraft:furnace[facing=north]")
c.at(4)
c.click(b=1, move=False)
c.screen("net.minecraft.client.gui.screens.inventory.FurnaceScreen")
c.hover(441, 120)
c.shot("furnace")
c.close()
c.at()
c.use()
c.hover(441, 120)
c.shot("empty")
c.hover(359, 148)
c.shot("charge_hover")
c.hover(305, 148)
c.shot("fuel_hover")
energy(0)
c.hover(266, 247)
c.shot("item")
c.click(266, 247, move=False)
c.hover(330, 120)
c.shot("carried")
c.hover(359, 148)
c.shot("over_slot")
c.click(304, 148)
c.click(359, 148)
c.click(266, 247)
c.cmd("tick freeze")
c.wait(8)
c.shift(248, 247)
c.hover(441, 120)
c.shot("frozen")
energy(0)
active(True)
c.cmd("tick step 1t")
c.wait(10)
c.shot("step")
energy(625)
c.cmd("tick rate 100")
c.cmd("tick step 799t")
for _ in range(18):
    c.wait(50)
c.shot("half")
c.hover(304, 128)
c.shot("flame_tooltip")
c.hover(247, 148)
c.shot("tooltip")
energy(500000)
c.cmd("tick step 800t")
for _ in range(18):
    c.wait(50)
c.hover(441, 120)
c.shot("full")
energy(1000000)
active(False)
c.cmd("tick rate 20")
c.cmd("tick unfreeze")
c.shift(305, 148)
c.key("E")
c.screen(None)
c.inventory("minecraft:coal_block", 1)
c.inventory("minecraft:dirt", 3)
c.use()
c.cmd("tick freeze")
c.wait(6)
c.click(266, 247)
c.click(490, 147, b=1)
c.shot("right_drop")
c.cmd(
    'execute if entity @e[type=minecraft:item,nbt={Item:{id:"minecraft:dirt",count:1}}] run item replace entity @p inventory.0 with minecraft:feather'
)
c.wait(5)
c.inventory("minecraft:feather", 1)
c.click(482, 185)
c.shot("left_drop")
c.cmd(
    'execute if entity @e[type=minecraft:item,nbt={Item:{id:"minecraft:dirt",count:2}}] run item replace entity @p inventory.1 with minecraft:stick'
)
c.wait(5)
c.inventory("minecraft:stick", 1)
c.close()
c.cmd("tick unfreeze")
c.wait(5)
c.save(sys.argv[2])
