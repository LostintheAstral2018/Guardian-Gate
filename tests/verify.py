"""Offline checks. Run from the project root with Python 3 and lupa."""
from pathlib import Path
from struct import unpack_from
from lupa.lua51 import LuaRuntime
root=Path('GuardianGate')
toc=(root/'GuardianGate.toc').read_text().splitlines()
modules=[line.strip() for line in toc if line.endswith('.lua')]
assert modules==['Core.lua','Policies.lua','Family.lua','Client.lua']
assert set(modules)=={p.name for p in root.glob('*.lua')}
assert '## Interface: 16001' in toc
for name,size in [('Gate',1024),('Symbol',256)]:
    data=(root/'Media'/(name+'.tga')).read_bytes()
    w,h,depth=unpack_from('<HHB',data,12)
    assert (w,h)==(size,size) and data[2]==2 and depth in (24,32)
    assert len(data)>=18+data[0]+w*h*depth//8
    print(name,w,h,depth,'bit',flush=True)
for test in ('core','policies','family','client'):
    vm=LuaRuntime()
    assert vm.eval('_VERSION')=='Lua 5.1'
    vm.execute(Path('tests',test+'.lua').read_text())
