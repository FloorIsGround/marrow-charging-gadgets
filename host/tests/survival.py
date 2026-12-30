import sys

import client as c

c.scenario("charging_survival")
c.cmd("fill -7 63 -7 11 63 10 minecraft:stone")
c.at()
c.cmd("setblock 0 64 4 minecraft:crafting_table")
c.cmd("gamemode survival @p")
items = [
    ("iron_ingot", 4),
    ("redstone", 2),
    ("lapis_lazuli", 2),
    ("coal_block", 1),
    ("iron_pickaxe", 1),
]
for k, (item, count) in enumerate(items):
    c.cmd(f"item replace entity @p hotbar.{k} with minecraft:{item} {count}")
c.select(8)
c.wait(10)
c.click(b=1, move=False)
c.screen("net.minecraft.client.gui.screens.inventory.CraftingScreen")
for i, targets in enumerate([[0, 2, 6, 8], [1, 4], [3, 5], [7]]):
    c.click(248 + 18 * i, 247)
    for j in targets:
        c.click(270 + (j % 3) * 18, 122 + (j // 3) * 18, b=1)
c.hover(364, 140)
c.shot("recipe")
c.click(364, 140)
c.click(248, 247)
c.close()
c.inventory(c.S, 1)
for name, count in items[:4]:
    c.inventory("minecraft:" + name, 0)
c.cmd("setblock 0 64 4 minecraft:air")
c.select(0)


def aim(x, z, yaw, pitch):
    c.act("teleport", pos=[x, 64, z], yaw=yaw, pitch=pitch, dim=0)
    c.idle()
    c.wait(8)


def place(x, z, yaw, face):
    aim(x, z, yaw, 28.4)
    c.click(b=1, move=False)
    c.add(
        type="block_state",
        pos=[0, 64, 4],
        block=c.S,
        props={"facing": face, "active": False},
    )
    aim(x, z, yaw, 21)
    c.shot(face)


def remove():
    c.select(4)
    c.act("click", button=0, action="down", space="gui", x=320, y=180)
    c.wait(15)
    c.act("click", button=0, action="up", space="gui", x=320, y=180)
    c.idle()
    c.wait(8)
    c.add(type="block_state", pos=[0, 64, 4], block="minecraft:air")
    aim(0.5, 4.5, 0, 0)
    c.wait(18)
    c.inventory(c.S, 1)


for x, z, yaw, face in [
    (3.5, 4.5, 90, "east"),
    (0.5, 7.5, 180, "south"),
    (-2.5, 4.5, -90, "west"),
]:
    c.select(0)
    place(x, z, yaw, face)
    remove()

c.select(0)
place(0.5, 1.5, 0, "north")
c.select(8)
c.cmd("item replace entity @p hotbar.1 with minecraft:lava_bucket")
c.wait(6)
c.use()
c.shift(266, 247)
c.wait(6)
c.hover(305, 148)
c.shot("remainder")
c.inventory("minecraft:lava_bucket", 0)
c.close()
c.shot("active")
c.add(
    type="block_state",
    pos=[0, 64, 4],
    block=c.S,
    props={"facing": "north", "active": True},
)
remove()
c.inventory("minecraft:bucket", 1)
c.save(sys.argv[1])
