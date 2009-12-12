model in "epil2.bug"
data in epil-data.R
data in BT-data.R
load glm
compile, nchains(2)
inits in epil-inits.R
initialize
update 1000
monitor set alpha0
monitor set alpha.Base
monitor set alpha.Trt
monitor set alpha.BT 
monitor set alpha.Age 
monitor set alpha.V4 
monitor set sigma.b1 
update 1000
coda *
