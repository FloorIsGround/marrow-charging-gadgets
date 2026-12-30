import sys

import client as c

c.scenario("charging_deadline")
c.setup(["minecraft:coal 2", "minecraft:coal_block"])


def active(flag):
    c.add(
        type="block_state",
        pos=[0, 64, 4],
        block=c.S,
        props={"active": flag, "facing": "north"},
    )


def power(n):
    c.add(type="tree_has", label=f"Energy {n}/1000000 FE")


def step(n):
    c.cmd(f"tick step {n}t")
    c.wait(n + 8)


c.use()
c.cmd("tick freeze")
c.wait(7)
c.shift(248, 247)
power(0)
c.close()
active(True)
step(1)
step(31)
c.use()
power(20000)
c.close()
step(31)
active(True)
step(1)
active(False)
c.use()
power(40000)
c.hover(247, 148)
c.shot("deadline")
c.shift(266, 247)
c.close()
step(40)
active(True)
c.cmd("setblock 0 64 4 minecraft:air destroy")
c.wait(8)
c.cmd("setblock 0 64 4 " + c.S + "[facing=north,active=false]")
step(2)
c.use()
power(0)
c.close()
c.cmd("tick unfreeze")
c.save(sys.argv[1])
