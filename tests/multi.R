library(rjags)

p <- c(0.3, 0.7) #Multinomial probability parameter
N <- 26 # Multinomial size parameter
pi <- c(0.1, 0.2) #Binomial probability parameters

a <- b <- matrix(NA, N+1, N+1)
for (i in 0:(N+1)) {
    Y1 = ifelse(i == N+1, NA, i)
    for(j in 0:(N+1)) {
        Y2 <- ifelse(j == N+1, NA, j)

        Y <- c(Y1, Y2)
        Yz <- ifelse(is.na(Y), 0, Y)
        if (sum(Yz) <= N) {
            data <- list("p"=p, "N"=N, "pi"=pi, "Y"=c(Y1, Y2))

            ## Must have inits consistent with data and prior constraint
            if (!is.na(Y1)) {
                Xinit <- c(Y1, N - Y1)
            }
            else if (!is.na(Y2)) {
                Xinit <- c(N - Y2, Y2)
            }

            if (is.na(Y1) && is.na(Y2)) {
                m <- jags.model("multi.bug", data=data)
            }
            else  {
                m <- jags.model("multi.bug", data=data, inits=list("X"=Xinit))
                samplers <- names(list.samplers(m))
                if (samplers != "ShiftedMultinomial") {
                    stop("Using sampler ", samplers)
                }
            }
                
            
            ## Expected values
            piz <- ifelse(is.na(Y), 0, pi)
            ppost <- p * (1 - piz)
            ppost <- ppost / sum(ppost)
            E <- Yz + (N - sum(Yz)) * ppost
            if (!isTRUE(all.equal(sum(E), N))) {
                print(list("E"=E, "N"=N))
                stop("NOOOOOOOOO!")
            }
            update(m, 1000)
            s <- coda.samples(m, "X", n.iter=10000)[[1]]
            
            Xmean <- apply(s, 2, mean)
            if (!isTRUE(all.equal(sum(Xmean), N))) {
                print(list("Xmean"=Xmean, "N"=N))
                stop("NOOOOOOO!")
            }
            a[i, j] = E[1]
            b[i, j] = Xmean[1]
        
        }
    }
}
