#include <rjags.h>
#include <function/ScalarFunction.h>
#include <module/Module.h>
#include <JRmath.h>

namespace {

class NormalDensity : public jags::ScalarFunction {
public:
    NormalDensity() : ScalarFunction("litmus.dnorm", 1) {}

    double evaluate(std::vector<double const *> const &args) const override
    {
        return dnorm(*args[0], 0.0, 1.0, 0);
    }
};

class LitmusModule : public jags::Module {
    NormalDensity density;

public:
    LitmusModule() : Module("rjagslitmus") { insert(&density); }
};

LitmusModule module;

}
