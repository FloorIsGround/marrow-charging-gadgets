import sys

import client as c

BG = "buildinggadgets2:gadget_building"
IJ = "ironjetpacks:jetpack"


def energy(n):
    c.add(type="tree_has", label="Energy " + str(n) + "/1000000 FE")


def charged(name):
    c.add(type="meta_id_preserved", item=name, require_nonzero_meta=True)


c.scenario("charging_interop")
c.data["mods"] += ["buildinggadgets2", "ironjetpacks"]
c.setup(["minecraft:coal 2", BG, "minecraft:stone 16"])
c.cmd("execute as @p run ironjetpacks give wood jetpack 0")
c.wait(10)
c.use()
c.shot("trio")
c.shift(248, 247)
c.wait(40)
c.wait(40)
c.hover(247, 148)
c.shot("charged_buffer")
energy(40000)
c.shift(302, 247)
c.wait(12)
c.hover(359, 148)
c.shot("jetpack")
energy(20000)
c.inventory(IJ, 0)
c.shift(359, 148)
c.hover(392, 247)
c.shot("jetpack_returned")
c.inventory(IJ, 1)
charged(IJ)
c.shift(266, 247)
c.wait(12)
c.hover(359, 148)
c.shot("gadget")
energy(0)
c.inventory(BG, 0)
c.shift(359, 148)
c.hover(374, 247)
c.shot("gadget_returned")
c.inventory(BG, 1)
charged(BG)
c.close()
c.wait(8)
c.save(sys.argv[1])
