library(rjags)

lambda <- 3 # Poisson rate parameter
pi <- 0.1 # Binomial probability parameter

Ymax <- floor(lambda * 3)

a <- b <- numeric(Ymax + 1)
for (i in 0:Ymax) {
    data <- list("lambda"=lambda, "pi"=pi, "Y"=i)
    m <- jags.model("poisson.bug", data=data, inits=list("X"=i))
    samplers <- names(list.samplers(m))
    if (samplers != "ShiftedPoisson") {
        stop("Using sampler ", samplers)
    }
    
    lambda.post <- lambda * (1 - pi)
    E <- i + lambda.post
    update(m, 1000)
    s <- coda.samples(m, "X", n.iter=10000)[[1]]
    Xmean <- apply(s, 2, mean)
    a[i+1] = E
    b[i+1] = Xmean
}
