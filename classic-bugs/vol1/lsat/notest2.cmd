model in lsat2.bug
data in lsat-data.R
compile
inits in lsat2-init.R
initialize
update 1000 
monitor set delta, thin(10)
monitor set eta, thin(10)
update 10000 
coda *
exit
