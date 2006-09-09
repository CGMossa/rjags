model in "pigs.bug"
data in "pigs-data.R"
compile
parameters in "pigs-inits.R"
initialize
update 1000
monitor set p, thin(5)
monitor set i[3], thin(5)
update 50000
coda *
exit
