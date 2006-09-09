model in "litters.bug"
data in "litters-data.R"
compile 
inits in "litters-init.R"
initialize
update  5000
monitor set mu, thin(50)
monitor set theta, thin(50)
update 50000 
coda *
exit
