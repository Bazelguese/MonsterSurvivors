import sys; sys.path.insert(0,"/tmp/claude-0/s/030121839073/scratchpad/pad_wt/tools")
import padrone_model as pm, padrone_gesti as pp
from padrone_rig import Rig
m,s=pm.whole("up"); pp.learn(Rig(m,"up")); pm.write("up",m,s)
