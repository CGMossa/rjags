model in "salm-pareto.bug"
data in "salm-data.R"
compile, nchains(2)
inits in "salm-init.R"
initialize
update 10000 
monitor set alpha, thin(10)
monitor set beta, thin(10)
monitor set gamma, thin(10)
monitor set sigma, thin(10)
monitor set deviance, thin(10)
update 50000
coda *
