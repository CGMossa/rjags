/* Same as test2.cmd but we use NIMBLE truncation syntax in the model */
model in "eyes2b.bug" 
data in "eyes-data.R"
compile, nchains(2)
parameters in "eyes-inits.R"
initialize
update 1000 
monitor P, thin(20)
monitor lambda, thin(20) 
monitor sigma, thin(20) 
update 40000 
coda *

