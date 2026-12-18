function pos_m = sample_vehicle_positions(lambda_per_km, cfg, rng_stream)
%SAMPLE_VEHICLE_POSITIONS  Homogeneous Poisson point process vehicle positions, Sec. 1.3.
%
%   pos_m = sample_vehicle_positions(lambda_per_km, cfg, rng_stream) draws the
%   vehicle count N_veh ~ Poisson(lambda_per_km * L_km) and places N_veh vehicles
%   uniformly on [0, L], sorted in ascending order [m].
%   Uses an explicit RandStream (no global RNG mutation) and requires no toolboxes:
%     - Knuth's exact product sampler for mean mu < 30
%     - Atkinson's (1979) exact rejection sampler for mean mu >= 30 (prevents
%       IEEE-754 underflow of exp(-mu) at high traffic densities).

    validateattributes(lambda_per_km, {'numeric'}, {'scalar', 'nonnegative'});
    mu = lambda_per_km * (cfg.geom.L / 1.0e3);
    n_veh = sample_poisson_exact(mu, rng_stream);
    if n_veh == 0
        pos_m = zeros(0, 1);
    else
        pos_m = sort(cfg.geom.L * rand(rng_stream, n_veh, 1));
    end
end

function k = sample_poisson_exact(mu, rng_stream)
    if mu <= 0.0
        k = 0;
        return;
    end
    if mu < 30.0
        L_thresh = exp(-mu);
        k = 0;
        prod_u = 1.0;
        while true
            k = k + 1;
            prod_u = prod_u * rand(rng_stream, 1, 1);
            if prod_u <= L_thresh
                k = k - 1;
                return;
            end
        end
    end

    % Atkinson (1979), Applied Statistics 28(1):29-35 — exact for all mu >= 30
    c_val   = 0.767 - 3.36 / mu;
    beta    = pi / sqrt(3.0 * mu);
    alpha   = beta * mu;
    k_const = log(c_val) - mu - log(beta);
    while true
        u = rand(rng_stream, 1, 1);
        if u <= 0.0 || u >= 1.0
            continue;
        end
        x = (alpha - log((1.0 - u) / u)) / beta;
        n = floor(x + 0.5);
        if n < 0
            continue;
        end
        v = rand(rng_stream, 1, 1);
        if v <= 0.0
            continue;
        end
        y = alpha - beta * x;
        lhs = y + log(v / ((1.0 + exp(y)) ^ 2));
        rhs = k_const + n * log(mu) - gammaln(n + 1.0);
        if lhs <= rhs
            k = n;
            return;
        end
    end
end
