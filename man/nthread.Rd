\name{nthread}
\alias{nthread}
\alias{nthread<-}
\title{Get and set number of threads used by a JAGS model}

\usage{
nthread(model)
nthread(model) <- value
}

\arguments{
\item{model}{a \code{jags} model object}
\item{value}{A positive integer}
}

\value{
   The getter returns a scalar integer. The replacement function
   returns the model after setting the thread count.
}

\description{
  \code{nthread()} returns the number of parallel threads used by
  a JAGS model. A JAGS engine built with OpenMP supports parallel
  updates. A serial build uses one thread for all chains.
}

\seealso{
   \code{\link{jags.model}},
}
\keyword{manip}
