"""Charge each variant of a real, unmodified Mining Gadgets tool."""

import sys

import client as c

c.scenario("charging_mining_gadgets")
c.data["mods"].append("mininggadgets")
tools = ["mininggadgets:mininggadget" + suffix for suffix in ("", "_simple", "_fancy")]
c.setup(["minecraft:coal 3", *tools])
c.use()
c.cmd("tick freeze")
c.wait(6)
c.shift(248, 247)
c.cmd("tick step 96t")
for _ in range(3):
    c.wait(37)
c.add(type="tree_has", label="Energy 60000/1000000 FE")
for i, name in enumerate(tools):
    c.shift(266 + i * 18, 247)
    c.inventory(name, 0)
    c.cmd("tick step 8t")
    c.wait(15)
    c.hover(359, 148)
    c.shot(name.split(":")[1])
    amount = 40000 - i * 20000
    c.add(type="tree_has", label=f"Energy {amount}/1000000 FE")
    c.shift(359, 148)
    c.inventory(name, 1)
    c.add(type="meta_id_preserved", item=name, require_nonzero_meta=True)
c.close()
c.cmd("tick unfreeze")
c.wait(10)
c.save(sys.argv[1])
