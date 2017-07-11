model in inhaler3.bug
data in inhaler-data.R
load glm
compile, nchains(2)
parameters in inhaler-inits2.R
initialize
samplers to foo-samplers.txt
update 1000
monitor a, thin(10)
monitor beta, thin(10)
monitor kappa, thin(10)
monitor log.sigma, thin(10)
monitor pi, thin(10)
monitor sigma, thin(10)
update 10000
coda *
exit
