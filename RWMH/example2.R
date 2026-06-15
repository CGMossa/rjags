## Example 2 from Spencer (2021)
## Banana-shaped distribution

library(rjags)

## For JAGS-5.0.0-beta2 and above EllipticalSlice takes precedence
set.factory("bugs::EllipticalSlice", FALSE, type="sampler")

jags.seed(0304)
m <- jags.model("example2.bug",
                data=list(Y=1),
                inits=list("X"=c(0,10)),
                n.chain=1,
                n.adapt=10000)
list.samplers(m)

update(m, 10000)
s <- jags.samples(m, c("X", "Z"),  n.iter=10000)

plot.default(s$X[1,,], s$X[2,,], type="l")
X <- as.mcmc.list(s$X)
Z <- as.mcmc.list(s$Z)
plot(X)


1 -  rejectionRate(X)

s <- jags.samples(m, "Z",  n.iter=100000, thin=100)
opar <- par(mfrow=c(1,2))
qqnorm(s$Z[1,,]); abline(0, 1, col="red")
qqnorm(s$Z[2,,]); abline(0, 1, col="red")
par(opar)

Z <- as.mcmc.list(s$Z)
autocorr.plot(Z, lag.max=50)

ks.test(s$Z[1,,], "pnorm")
ks.test(s$Z[2,,], "pnorm")
cor.test(s$Z[1,,], s$Z[2,,])
