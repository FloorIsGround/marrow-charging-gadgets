"""Server-observed cursor and player slot actions while the station is open."""

import sys

import client as c


def verify(slot, item, count, marker, index):
    # Conditional marker in a spare row. Avoid dumping any player data.
    c.cmd(
        f'execute if data entity @p Inventory[{{Slot:{slot}b,id:"minecraft:{item}",count:{count}}}] '
        f"run item replace entity @p inventory.{index} with minecraft:{marker}"
    )
    c.wait(6)
    c.inventory("minecraft:" + marker, 1)


c.scenario("charging_gestures")
c.setup(["minecraft:coal 8", "minecraft:dirt 9"])
c.use()
c.cmd("tick freeze")
c.wait(6)
c.click(266, 247, b=1)
c.click(305, 148)
c.click(359, 148)
c.click(284, 247, b=1)
c.click(302, 247)
c.shot("split")
verify(1, "dirt", 4, "feather", 1)
verify(2, "dirt", 1, "diamond", 2)
verify(3, "dirt", 4, "amethyst_shard", 3)
c.click(302, 247)
c.hover(320, 247)
c.act("drag", points=[[320, 247], [338, 247]], button=0, space="gui", step_ticks=4)
c.idle()
c.wait(8)
c.shot("drag")
verify(4, "dirt", 2, "emerald", 4)
verify(5, "dirt", 2, "gold_ingot", 5)
c.hover(305, 148)
c.key("1")
c.wait(6)
c.shot("hotbar")
c.inventory("minecraft:coal", 0)
c.key("F")
c.wait(6)
c.cmd(
    "execute if items entity @p weapon.offhand minecraft:coal "
    "run item replace entity @p inventory.6 with minecraft:copper_ingot"
)
c.wait(6)
c.inventory("minecraft:copper_ingot", 1)
c.key("F")
c.wait(6)
c.inventory("minecraft:coal", 0)
c.key("1")
c.wait(6)
verify(0, "coal", 8, "iron_ingot", 7)
c.click(284, 247)
c.close()
c.inventory("minecraft:dirt", 9)
c.inventory("minecraft:coal", 8)
c.cmd("tick unfreeze")
c.wait(6)
c.save(sys.argv[1])
