function all_passed = run_validation_suite(cfg, stream_mgr)
%RUN_VALIDATION_SUITE  Automated 8-category mathematical, physical, and RNG validation suite.

    if nargin < 1 || isempty(cfg)
        cfg = build_config();
    end
    if nargin < 2 || isempty(stream_mgr)
        stream_mgr = init_rng_streams(cfg);
    end

    all_passed = true;
    function check(cond, label)
        if cond
            fprintf('  [PASS] %s\n', label);
        else
            fprintf(2, '  [FAIL] %s\n', label);
            all_passed = false;
        end
    end

    % 1. Deterministic closed-form physical identities
    fprintf('--- Test Group 1: Deterministic Identities & Manuscript Benchmark Values ---\n');
    cfg_r2 = build_config('radio.reuse', 2);
    check(cfg.derived.n_max == 10 && cfg_r2.derived.n_max == 5, 'Per-beam user limits n_max (10 for rho=1, 5 for rho=2)');
    [~, K_nad] = provision_beams(8:17, cfg);
    [~, K_mid] = provision_beams(5:14, cfg);
    [~, K_ext] = provision_beams(16:25, cfg);
    check(K_nad == 21 && K_mid == 18 && K_ext == 13, '10-cell beam counts: nadir=21, outer-edge-17km=18, extremity=13');

    w0  = compute_beam_footprint(cfg.derived.x_nadir, cfg);
    w12 = compute_beam_footprint(cfg.derived.x_nadir + 12.5e3, cfg);
    w25 = compute_beam_footprint(cfg.derived.x_nadir + 25.0e3, cfg);
    check(abs(w0 - 885.93) < 0.2 && abs(w12 - 1452.93) < 0.2 && abs(w25 - 3634.60) < 0.3, ...
          'Along-corridor -3 dB footprint widths with H_e = H - h_r');
    check(abs(mean(compute_cell_masses(cfg)) - 1.41) < 0.005, 'Corridor-mean cell mass m_bar = 1.41');

    el_ref = atan2(cfg.derived.H_e, [0.0, 12.5e3, 25.0e3]);
    A001 = compute_rain_loss_db(el_ref, build_config('channel.rain_p', 0.01));
    A010 = compute_rain_loss_db(el_ref, build_config('channel.rain_p', 0.10));
    check(max(abs(A001 - [15.00, 16.62, 18.59])) < 0.02, 'ITU-R P.618-13 rain loss at 0.01% exceedance');
    check(max(abs(A010 - [5.24,  5.86,  6.63]))  < 0.02, 'ITU-R P.618-13 rain loss at 0.1% exceedance');

    dc40 = compute_crossover_outage_frac(cfg);
    dc20 = compute_crossover_outage_frac(build_config('radio.M', 20));
    check(abs(dc40 - 0.2134) < 5e-4 && abs(dc20 - 0.2137) < 5e-4, 'Crossover outage fraction delta_c (M=40 & M=20)');

    [kc7, kh7] = compute_beam_envelopes(7, build_config('geom.N', 12, 'geom.L', 24.0e3));
    check(kc7 == 13 && kh7 == 21, 'Lemma 1 beam-count envelope at N=12, S=7: [13, 21]');

    % 2. Limiting & boundary cases
    fprintf('--- Test Group 2: Limiting & Boundary Cases ---\n');
    pos_lim = sample_vehicle_positions(5.0, cfg, stream_mgr.get(901));
    ev_zero = evaluate_coupled_snapshot([], pos_lim, cfg, stream_mgr.get(902));
    check(ev_zero.K == 0 && ev_zero.C == 0 && ev_zero.n_haps == 0 && isnan(ev_zero.cov_haps), ...
          'Empty sleeping set (S=0) yields K=0, C=0, n_haps=0');
    pos_empty = sample_vehicle_positions(0.0, cfg, stream_mgr.get(903));
    check(isempty(pos_empty), 'Zero density lambda=0 produces zero vehicles');
    pos_dense = sample_vehicle_positions(30.0, cfg, stream_mgr.get(904));
    check(numel(pos_dense) > 1000 && all(isfinite(pos_dense)), ...
          'High-density Poisson sampling (mu=1500) succeeds without underflow');

    % 3. Reproducibility & Global RNG Invariance
    fprintf('--- Test Group 3: Reproducibility & Stream Isolation ---\n');
    rng_before = rng;
    ev_run1 = evaluate_coupled_snapshot(5:14, pos_lim, cfg, stream_mgr.get(910));
    ev_run2 = evaluate_coupled_snapshot(5:14, pos_lim, cfg, stream_mgr.get(910));
    ev_diff = evaluate_coupled_snapshot(5:14, pos_lim, cfg, stream_mgr.get(911));
    rng_after = rng;
    check(isequaln(ev_run1, ev_run2), 'Identical substream IDs produce bit-for-bit identical results');
    check(abs(ev_run1.C - ev_diff.C) > 1.0, 'Distinct substream IDs produce independent Monte Carlo draws');
    check(isequal(rng_before, rng_after), 'Global MATLAB RNG state is completely untouched');

    % 4. Two-sided MILP Bounds & Load Certificate Validity (Propositions 2 & 3)
    fprintf('--- Test Group 4: Optimization Feasibility & Proposition 2/3 Bounds ---\n');
    for rho = 1:2
        p_t = build_config('radio.reuse', rho, 'sim.N_MC', 64);
        [lo, hi] = compute_efficiency_bounds(p_t, stream_mgr.get(920 + rho));
        [env.Cc, env.Ch] = compute_capacity_envelopes(p_t, lo, hi);
        cbar = p_t.radio.alpha * (p_t.radio.B / rho) * mean(compute_cell_masses(p_t)) * hi;
        pos_t = sample_vehicle_positions(6.0, p_t, stream_mgr.get(930 + rho));
        o = run_snapshot_schedulers(p_t, pos_t, 940 + rho, stream_mgr, env, cbar);
        check(o.cert.load_viol == 0 && o.cert.C2_ok, sprintf('rho=%d load-certified schedule satisfies C2 & C3', rho));
        check(o.relax.P <= o.cert.P + 1e-6 && o.cert.P <= o.Pref + 1e-9, ...
              sprintf('rho=%d two-sided bound opt(P_hat) <= opt(P_check) <= P_ref', rho));
    end

    % 5. Round-2 Solar & Payload Power Identities
    fprintf('--- Test Group 5: Round-2 Solar & Payload DC Power Identities ---\n');
    check(abs(compute_payload_beam_power(1.0, 0.2, 1.0, 0.2) - 7.2) < 1e-12, ...
          'Payload DC power formula (P_tx/eta_PA + p_bb)*(1 + c_cool)');
    [is_day_eq, el_eq] = compute_solar_hours(0, 80, 0);
    [is_day_52, ~]     = compute_solar_hours(52, 355, 0);
    check(nnz(is_day_eq) == 12 && max(el_eq) > 80.0 && nnz(is_day_52) == 8, ...
          'Cooper solar elevation and daylight duration at equator & 52N');
end
