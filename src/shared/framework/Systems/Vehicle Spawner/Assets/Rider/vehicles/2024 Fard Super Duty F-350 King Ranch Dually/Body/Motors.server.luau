local fl = Instance.new("Motor", script.Parent.Parent.Misc.FL.Door.SS) --doors
local fr = Instance.new("Motor", script.Parent.Parent.Misc.FR.Door.SS)
local rl = Instance.new("Motor", script.Parent.Parent.Misc.RL.Door.SS)
local rr = Instance.new("Motor", script.Parent.Parent.Misc.RR.Door.SS)
local fk = Instance.new("Motor", script.Parent.Parent.Misc.FK.Door.SS)

fk.MaxVelocity = 0.04
fk.Part0 = script.Parent.FK
fk.Part1 = fk.Parent

fl.MaxVelocity = 0.03
fl.Part0 = script.Parent.FL
fl.Part1 = fl.Parent

fr.MaxVelocity = 0.03
fr.Part0 = script.Parent.FR
fr.Part1 = fr.Parent

rl.MaxVelocity = 0.03
rl.Part0 = script.Parent.RL
rl.Part1 = rl.Parent

rr.MaxVelocity = 0.03
rr.Part0 = script.Parent.RR
rr.Part1 = rr.Parent

local rg = Instance.new("Motor", script.Parent.Parent.Misc.RG.SS)
rg.MaxVelocity = 0.01
rg.Part0 = script.Parent.RG
rg.Part1 = rg.Parent
local ml = Instance.new("Motor", script.Parent.Parent.Misc.FL.Mirror.SS)
local mr = Instance.new("Motor", script.Parent.Parent.Misc.FR.Mirror.SS)
local flm = Instance.new("Motor", script.Parent.Parent.Misc.FL.Flip.SS)
local frm = Instance.new("Motor", script.Parent.Parent.Misc.FR.Flip.SS)
ml.MaxVelocity = 0.03
ml.Part0 = script.Parent.Parent.Misc.FL.Door.ML
ml.Part1 = ml.Parent

flm.MaxVelocity = 0.03
flm.Part0 = script.Parent.Parent.Misc.FL.Mirror.FF
flm.Part1 = flm.Parent

frm.MaxVelocity = 0.03
frm.Part0 = script.Parent.Parent.Misc.FR.Mirror.FF
frm.Part1 = frm.Parent

mr.MaxVelocity = 0.03
mr.Part0 = script.Parent.Parent.Misc.FR.Door.MR
mr.Part1 = mr.Parent

local wfl = Instance.new("Motor", script.Parent.Parent.Misc.FL.Window.SS)


wfl.MaxVelocity = 0.01
wfl.Part0 = script.Parent.Parent.Misc.FL.Door.FL
wfl.Part1 = wfl.Parent

local wfr = Instance.new("Motor", script.Parent.Parent.Misc.FR.Window.SS)

wfr.MaxVelocity = 0.01
wfr.Part0 = script.Parent.Parent.Misc.FR.Door.FR
wfr.Part1 = wfr.Parent

local wrl = Instance.new("Motor", script.Parent.Parent.Misc.RL.Window.SS)


wrl.MaxVelocity = 0.01
wrl.Part0 = script.Parent.Parent.Misc.RL.Door.RL
wrl.Part1 = wrl.Parent

local wrr = Instance.new("Motor", script.Parent.Parent.Misc.RR.Window.SS)

wrr.MaxVelocity = 0.01
wrr.Part0 = script.Parent.Parent.Misc.RR.Door.RR
wrr.Part1 = wrr.Parent

local sr1 = Instance.new("Motor", script.Parent.Parent.Misc.SR1.SS)
local sr2 = Instance.new("Motor", script.Parent.Parent.Misc.SR2.SS)

sr1.MaxVelocity = 0.01
sr1.Part0 = script.Parent.SR
sr1.Part1 = sr1.Parent

sr2.MaxVelocity = 0.01
sr2.Part0 = script.Parent.Parent.Misc.SR1.SR
sr2.Part1 = sr2.Parent

local tg = Instance.new("Motor", script.Parent.Parent.Misc.TG.SS)

tg.MaxVelocity = 0.03
tg.Part0 = script.Parent.TG
tg.Part1 = tg.Parent

local da = Instance.new("Motor", script.Parent.Parent.Misc.DA.Pivot.SS)
local st = Instance.new("Motor", script.Parent.Parent.Misc.DA.Step.SS)
local pa = Instance.new("Motor", script.Parent.Parent.Misc.PA.Pivot.SS)
local sh = Instance.new("Motor", script.Parent.Parent.Misc.PA.Step.SS)

da.MaxVelocity = 0.03
da.Part0 = script.Parent.DA
da.Part1 = da.Parent

st.MaxVelocity = 0.03
st.Part0 = script.Parent.Parent.Misc.DA.Pivot.ST
st.Part1 = st.Parent

pa.MaxVelocity = 0.03
pa.Part0 = script.Parent.PA
pa.Part1 = pa.Parent

sh.MaxVelocity = 0.03
sh.Part0 = script.Parent.Parent.Misc.PA.Pivot.SH
sh.Part1 = sh.Parent



