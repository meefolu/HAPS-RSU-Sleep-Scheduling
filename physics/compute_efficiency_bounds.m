function [eta_lo, eta_hi] = compute_efficiency_bounds(cfg, rng_stream)
%COMPUTE_EFFICIENCY_BOUNDS  Extremal per-beam spectral efficiency bounds, Prop. 1.
%
%   [eta_lo, eta_hi] = compute_efficiency_bounds(cfg, rng_stream) evaluates:
%     eta_lo : minimum per-beam mean spectral efficiency when all N cells sleep
%              (densest co-channel tiling) on cfg.sim.eta_npts_all uniform points
%     eta_hi : maximum per-beam mean spectral efficiency when only the nadir cell
%              sleeps (minimal tiling) on cfg.sim.eta_npts_nadir uniform points

    n_all = cfg.sim.eta_npts_all;
    xs_all = linspace(0.0, cfg.geom.L, n_all + 2)';
    xs_all = xs_all(2:end - 1);
    res_all = evaluate_coupled_snapshot(1:cfg.geom.N, xs_all, cfg, rng_stream, n_all, true);
    a_all = res_all.assign(res_all.idx);
    eta_lo = min(arrayfun(@(j) mean(res_all.se(a_all == j)), unique(a_all)));

    c_nadir = floor(cfg.geom.N / 2) + 1;
    n_nad = cfg.sim.eta_npts_nadir;
    xs_nad = linspace((c_nadir - 1) * cfg.geom.d_RSU, c_nadir * cfg.geom.d_RSU, n_nad + 2)';
    xs_nad = xs_nad(2:end - 1);
    res_nad = evaluate_coupled_snapshot(c_nadir, xs_nad, cfg, rng_stream, n_nad, true);
    a_nad = res_nad.assign(res_nad.idx);
    eta_hi = max(arrayfun(@(j) mean(res_nad.se(a_nad == j)), unique(a_nad)));
end
