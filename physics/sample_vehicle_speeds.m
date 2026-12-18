function [v_kmh, f_D_hz, T_c_s] = sample_vehicle_speeds(n_veh, cfg, rng_stream)
%SAMPLE_VEHICLE_SPEEDS  Truncated Gaussian vehicle speed & Doppler coherence, Sec. 1.3 & 2.5.
%
%   [v_kmh, f_D_hz, T_c_s] = sample_vehicle_speeds(n_veh, cfg, rng_stream) draws
%   vehicle speeds v ~ N(90, 10^2) truncated to [60, 130] km/h using exact
%   rejection sampling on rng_stream, and computes maximum Doppler shift
%   f_D = v_ms / lambda and coherence time T_c = 0.423 / f_D.

    if n_veh <= 0
        v_kmh  = zeros(0, 1);
        f_D_hz = zeros(0, 1);
        T_c_s  = zeros(0, 1);
        return;
    end
    mu_v  = cfg.traffic.speed_mean_kmh;
    sig_v = cfg.traffic.speed_std_kmh;
    vmin  = cfg.traffic.speed_min_kmh;
    vmax  = cfg.traffic.speed_max_kmh;

    v_kmh = zeros(n_veh, 1);
    filled = 0;
    while filled < n_veh
        need = n_veh - filled;
        cand = mu_v + sig_v * randn(rng_stream, ceil(1.2 * need) + 8, 1);
        valid = cand(cand >= vmin & cand <= vmax);
        take = min(numel(valid), need);
        v_kmh(filled + 1:filled + take) = valid(1:take);
        filled = filled + take;
    end

    v_ms   = v_kmh / 3.6;
    f_D_hz = v_ms / cfg.derived.lambda;
    T_c_s  = 0.423 ./ max(f_D_hz, 1.0e-12);
end
