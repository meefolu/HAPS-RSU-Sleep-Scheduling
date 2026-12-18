function run_all_experiments(cfg, stream_mgr, paths)
%RUN_ALL_EXPERIMENTS  Execute every deterministic, main-campaign, and Round-2 experiment.
%
%   Saves raw .mat and .csv outputs plus configuration, seed, and execution
%   metadata into paths.data so that tables and figures can be regenerated
%   independently without re-running simulations.

    t_total = tic;
    n_days = cfg.sim.n_days;

    % Save configuration and seed metadata immediately
    save_json_file(fullfile(paths.data, 'config.json'), cfg);
    seed_info = struct('generator', cfg.rng.generator, 'master_seed', cfg.rng.master_seed, ...
                       'n_days', n_days);
    save_json_file(fullfile(paths.data, 'seeds.json'), seed_info);

    % ---------------------------------------------------------------------
    % 1. Deterministic Tables & Analytical Characterization (Tables 2, 3, 4)
    % ---------------------------------------------------------------------
    fprintf('  [1/11] Deterministic array, link-budget, and break-even tables...\n');
    det = run_deterministic_tables(cfg);
    save(fullfile(paths.data, 'det_tables.mat'), 'det');

    % ---------------------------------------------------------------------
    % 2. Precomputed Datasets for Static/Illustrative Figures (Figs. 2, 3, 4, 10, 11)
    % ---------------------------------------------------------------------
    fprintf('  [2/11] Precomputing datasets for Figs. 2, 3, 4, 10, 11...\n');
    fig_data = run_illustrative_figure_datasets(cfg, stream_mgr);
    save(fullfile(paths.data, 'illustrative_figures.mat'), 'fig_data');

    % ---------------------------------------------------------------------
    % 3. Finite-Tiling Coverage Bound Validation (Fig. 5)
    % ---------------------------------------------------------------------
    fprintf('  [3/11] Finite-tiling coverage bound trials (Fig. 5)...\n');
    res_bound = exp_coverage_bound(stream_mgr, 200);
    save(fullfile(paths.data, 'exp_bound.mat'), 'res_bound');

    % ---------------------------------------------------------------------
    % 4. Reduced-Corridor Exact Enumeration Benchmark (Fig. 6)
    % ---------------------------------------------------------------------
    fprintf('  [4/11] Reduced-corridor N=12 exact enumeration (Fig. 6)...\n');
    res_exact = exp_exact_enumeration(stream_mgr);
    save(fullfile(paths.data, 'exp_exact.mat'), 'res_exact');

    % ---------------------------------------------------------------------
    % 5. Diurnal Scheduler Benchmark & Temporal Profile (Table 6, Fig. 9)
    % ---------------------------------------------------------------------
    fprintf('  [5/11] Diurnal scheduler benchmark & hourly profile (Table 6, Fig. 9)...\n');
    [res_bench, res_temporal, clear_days_by_rho] = exp_diurnal_benchmark(n_days, stream_mgr);
    save(fullfile(paths.data, 'exp_bench.mat'), 'res_bench');
    save(fullfile(paths.data, 'exp_temporal.mat'), 'res_temporal');

    % ---------------------------------------------------------------------
    % 6. Offloading Collapse Across Vehicle Density (Fig. 7)
    % ---------------------------------------------------------------------
    fprintf('  [6/11] Vehicle density collapse sweep (Fig. 7)...\n');
    res_density = exp_density_sweep(stream_mgr, 10);
    save(fullfile(paths.data, 'exp_density.mat'), 'res_density');

    % ---------------------------------------------------------------------
    % 7. Net-Energy & Break-Even Analysis (Table 7, Fig. 12)
    % ---------------------------------------------------------------------
    fprintf('  [7/11] Net-energy & break-even analysis (Table 7, Fig. 12)...\n');
    res_energy = exp_net_energy(n_days, stream_mgr);
    save(fullfile(paths.data, 'exp_energy.mat'), 'res_energy');

    % ---------------------------------------------------------------------
    % 8. Aperture Size & Active-Fraction Trade-off Sweep (Fig. 13)
    % ---------------------------------------------------------------------
    fprintf('  [8/11] Aperture size & minimum active fraction sweep (Fig. 13)...\n');
    res_sweep = exp_aperture_sweep(n_days, stream_mgr);
    save(fullfile(paths.data, 'exp_sweep.mat'), 'res_sweep');

    % ---------------------------------------------------------------------
    % 9. Channel & Pointing Sensitivity Analysis (Fig. 8, Sec. 5.6)
    % ---------------------------------------------------------------------
    fprintf('  [9/11] Channel, pointing, and rain sensitivity sweep (Fig. 8)...\n');
    res_sens = exp_channel_sensitivity(n_days, stream_mgr);
    save(fullfile(paths.data, 'exp_sens.mat'), 'res_sens');

    % ---------------------------------------------------------------------
    % 10. Round-2 Extensions (eps, rate, hold, rain, energy2)
    % ---------------------------------------------------------------------
    fprintf('  [10/11] Round-2 extensions (eps, rate, hold, rain, energy2)...\n');
    res_r2 = exp_round2_suite(n_days, stream_mgr, clear_days_by_rho);
    save(fullfile(paths.data, 'exp_round2.mat'), 'res_r2');

    % ---------------------------------------------------------------------
    % 11. Envelope Robustness & Failure Audit (N=12, 20 draws)
    % ---------------------------------------------------------------------
    fprintf('  [11/11] Envelope robustness audit over 20 vehicle draws...\n');
    env_audit = audit_envelope_robustness(stream_mgr, 20);
    save(fullfile(paths.data, 'exp_envelope_audit.mat'), 'env_audit');
    writetable(env_audit.robustness_table, fullfile(paths.data, 'envelope_robustness.csv'));
    writetable(env_audit.failures_table,   fullfile(paths.data, 'envelope_failures.csv'));
    writetable(env_audit.eps_by_S_table,   fullfile(paths.data, 'envelope_eps_by_S.csv'));

    % Save execution metadata
    if exist('OCTAVE_VERSION', 'builtin')
        env_str = ['GNU Octave ' OCTAVE_VERSION];
    else
        env_str = ['MATLAB R' version('-release')];
    end
    meta = struct( ...
        'environment',     env_str, ...
        'timestamp_utc',   datestr(now, 'yyyy-mm-dd HH:MM:SS'), ...
        'total_runtime_s', toc(t_total), ...
        'n_days',          n_days, ...
        'master_seed',     cfg.rng.master_seed);
    save_json_file(fullfile(paths.data, 'metadata.json'), meta);
end

% =========================================================================
% EXPERIMENT IMPLEMENTATIONS
% =========================================================================

function det = run_deterministic_tables(cfg)
    % Table 2: Array parameters
    M_vals = [20; 30; 40];
    T2 = zeros(numel(M_vals), 4);
    for idx = 1:numel(M_vals)
        c_m = build_config('radio.M', M_vals(idx));
        ap_side_m = c_m.radio.M * 0.5 * c_m.derived.lambda;
        Gmax_dbi  = 10.0 * log10(c_m.derived.G_max);
        Th0_deg   = asin(min(c_m.derived.Theta_0, 1.0)) * 180.0 / pi;
        T2(idx, :) = [M_vals(idx), ap_side_m, Gmax_dbi, Th0_deg];
    end
    det.array_table = array2table(T2, 'VariableNames', ...
        {'M', 'Aperture_Side_m', 'G_max_dBi', 'Theta0_deg'});

    % Table 3: Clear-sky downlink budget
    lb = compute_link_budget([0.0, 12.5e3, 25.0e3], cfg);
    det.link_budget = lb;

    % Table 4: Break-even marginal beam power P*_beam
    kb_vals = [1.5; 1.77; 2.0];
    u_vals  = [0.1, 0.4];
    cfg_light = build_config('power.sleep_state', 'light');
    cfg_deep  = build_config('power.sleep_state', 'deep');
    T4 = zeros(numel(kb_vals), 5);
    for r = 1:numel(kb_vals)
        T4(r, :) = [kb_vals(r), ...
            compute_breakeven_beam_power(kb_vals(r), u_vals(1), cfg_light), ...
            compute_breakeven_beam_power(kb_vals(r), u_vals(2), cfg_light), ...
            compute_breakeven_beam_power(kb_vals(r), u_vals(1), cfg_deep), ...
            compute_breakeven_beam_power(kb_vals(r), u_vals(2), cfg_deep)];
    end
    det.breakeven_table = array2table(T4, 'VariableNames', ...
        {'kappa_b', 'Light_u01_W', 'Light_u04_W', 'Deep_u01_W', 'Deep_u04_W'});
end

function fig_data = run_illustrative_figure_datasets(cfg, stream_mgr)
    % Fig. 2: Beam tiling along corridor for cells 5:14
    cells_demo = 5:14;
    x_grid = linspace(0.0, cfg.geom.L, 5001)';
    [u_beams, K_demo] = provision_beams(cells_demo, cfg);
    [~, th_grid, ~, u_grid] = compute_geometry(x_grid, cfg);
    G_beams = cfg.derived.G_max .* (cos(th_grid) .^ cfg.radio.element_q) .* ...
              compute_array_factor(u_grid - u_beams.', cfg.radio.M);
    G_serv = max(G_beams, [], 2);
    G_tot  = sum(G_beams, 2);
    sir_db = 10.0 * log10(G_serv ./ max(G_tot - G_serv, 1.0e-12));
    fig_data.fig02 = struct('x_m', x_grid, 'cells', cells_demo, 'K', K_demo, ...
        'G_beams', G_beams, 'G_serv', G_serv, 'G_int', max(G_tot - G_serv, 1.0e-12), ...
        'sir_db', sir_db, 'gamma_th_dB', cfg.radio.gamma_th_dB, 'x_nadir', cfg.derived.x_nadir);

    % Fig. 3: Ground-plane 2D contours
    [X, Y] = meshgrid(linspace(2.0e3, 34.0e3, 400), linspace(-2.4e3, 2.4e3, 160));
    [s_2d, th_2d, ~, U_2d, V_2d] = compute_geometry(X, cfg, Y); %#ok<ASGLU>
    G_3d = zeros([size(X), K_demo]);
    for j = 1:K_demo
        G_3d(:, :, j) = compute_antenna_gain(U_2d - u_beams(j), V_2d, cos(th_2d), cfg);
    end
    cmp_2d = max(G_3d, [], 3);
    tot_2d = sum(G_3d, 3);
    sir_2d = 10.0 * log10(cmp_2d ./ max(tot_2d - cmp_2d, 1.0e-12));
    fig_data.fig03 = struct('X_m', X, 'Y_m', Y, 'G_3d', G_3d, ...
        'cmp_dbi', 10.0 * log10(max(cmp_2d, 1.0e-12)), 'sir_db', sir_2d, ...
        'gamma_th_dB', cfg.radio.gamma_th_dB, 'K', K_demo);

    % Fig. 4: Envelopes vs exhaustive enumeration (N = 12, L = 24 km)
    q = build_config('geom.N', 12, 'geom.L', 24.0e3, 'sim.N_MC', 48);
    pos_f4 = sample_vehicle_positions(6.0, q, stream_mgr.get(1001));
    [lo_f4, hi_f4] = compute_efficiency_bounds(q, stream_mgr.get(1002));
    [Cc_f4, Ch_f4] = compute_capacity_envelopes(q, lo_f4, hi_f4);
    Sv = (1:7)';
    E_mat = zeros(numel(Sv), 6);
    for idx = 1:numel(Sv)
        S = Sv(idx);
        [kc, kh] = compute_beam_envelopes(S, q);
        combos = nchoosek(1:q.geom.N, S);
        Ks = zeros(size(combos, 1), 1);
        Cs = zeros(size(combos, 1), 1);
        for a = 1:size(combos, 1)
            ev = evaluate_coupled_snapshot(combos(a, :), pos_f4, q, stream_mgr.get(1003));
            Ks(a) = ev.K;
            Cs(a) = ev.C / 1.0e6;
        end
        E_mat(idx, :) = [kc, kh, min(Ks), max(Ks), min(Cs), max(Cs)];
    end
    fig_data.fig04 = struct('S', Sv, 'K_check', E_mat(:, 1), 'K_hat', E_mat(:, 2), ...
        'K_min', E_mat(:, 3), 'K_max', E_mat(:, 4), 'C_check_Mbps', Cc_f4(2:8) / 1.0e6, ...
        'C_hat_Mbps', Ch_f4(2:8) / 1.0e6, 'C_min_Mbps', E_mat(:, 5), 'C_max_Mbps', E_mat(:, 6));

    % Fig. 10: SNR vs ground range under clear sky, 0.1%, and 0.01% rain exceedance
    d_grid = linspace(0.0, 25.0e3, 501)';
    rp_vals = [0.0, 0.1, 0.01];
    snr_mat = zeros(numel(d_grid), numel(rp_vals));
    for idx = 1:numel(rp_vals)
        c_r = build_config('channel.rain_p', rp_vals(idx));
        lb_r = compute_link_budget(d_grid, c_r);
        snr_mat(:, idx) = lb_r.snr_db;
    end
    fig_data.fig10 = struct('d_m', d_grid, 'rain_p', rp_vals, 'snr_db', snr_mat, ...
        'gamma_th_dB', cfg.radio.gamma_th_dB);

    % Fig. 11: Per-vehicle ergodic SE and rate CDFs for S in {2, 5, 10, 15}
    p_cdf = build_config('sim.N_MC', 300);
    pos_cdf = sample_vehicle_positions(10.0, p_cdf, stream_mgr.get(1010));
    Ss = [2, 5, 10, 15];
    cdf_cases = cell(numel(Ss), 1);
    for idx = 1:numel(Ss)
        ev = evaluate_coupled_snapshot(5:(4 + Ss(idx)), pos_cdf, p_cdf, stream_mgr.get(1011), 400, true);
        cdf_cases{idx} = struct('S', Ss(idx), 'K', ev.K, 'se', sort(ev.se), ...
            'rate_Mbps', sort(ev.rate / 1.0e6), 'max_load', ev.max_load);
    end
    fig_data.fig11 = struct('cases', {cdf_cases}, 'rho0_Mbps', p_cdf.traffic.rho0 / 1.0e6);
end

function res = exp_coverage_bound(stream_mgr, n_trials)
    rows = {};
    for M = [20, 40]
        p = build_config('radio.M', M, 'radio.reuse', 1, 'sim.N_MC', 64, ...
                         'channel.sigma_cal_deg', 0.0, 'channel.sigma_plat_deg', 0.0);
        dc = compute_crossover_outage_frac(p);
        s_draw = stream_mgr.get(10000 + M);
        for t = 1:n_trials
            Sz = randi(s_draw, 15);
            cells = sort(randperm(s_draw, p.geom.N, Sz));
            xs = [];
            for c = cells
                g = linspace((c - 1) * p.geom.d_RSU, c * p.geom.d_RSU, 42);
                xs = [xs, g(2:end - 1)]; %#ok<AGROW>
            end
            ev = evaluate_coupled_snapshot(cells, xs(:), p, stream_mgr.get(11000 + 100 * M + t), numel(xs));
            ut = provision_beams(cells, p);
            bnd = compute_finite_tiling_bound(cells, ut, p, dc);
            rows{end + 1} = struct('M', M, 'S', Sz, 'K', ev.K, 'blocks', ev.blocks, ...
                                   'cov', ev.cov_haps, 'bound', bnd); %#ok<AGROW>
        end
    end
    res.rows = [rows{:}];
end

function res = exp_exact_enumeration(stream_mgr)
    rows = {};
    for rho = 1:2
        p = build_config('geom.N', 12, 'geom.L', 24.0e3, 'radio.reuse', rho, 'sim.N_MC', 64);
        [lo, hi] = compute_efficiency_bounds(p, stream_mgr.get(100 + rho));
        [env.Cc, env.Ch] = compute_capacity_envelopes(p, lo, hi);
        c_bar = p.radio.alpha * (p.radio.B / p.radio.reuse) * mean(compute_cell_masses(p)) * hi;
        for lam = [2, 4, 6, 8, 10]
            for k = 0:3
                sub_pos  = 20000 + 1000 * rho + 50 * lam + 2 * k + 1;
                sub_eval = 20000 + 1000 * rho + 50 * lam + 2 * k + 2;
                pos_m = sample_vehicle_positions(lam, p, stream_mgr.get(sub_pos));
                t_ex = tic;
                [P_opt, x_opt] = solve_exact_enumeration(pos_m, p, sub_eval, stream_mgr);
                tex = toc(t_ex);
                o = run_snapshot_schedulers(p, pos_m, sub_eval, stream_mgr, env, c_bar);
                row = struct('rho', rho, 'lam', lam, 'k', k, 'Pref', o.Pref, ...
                    'P_exact', P_opt, 'S_exact', sum(x_opt < 0.5), ...
                    'P_cert', o.cert.P, 'S_cert', o.cert.S, ...
                    'P_relax', o.relax.P, 'P_ged', o.ged.P, ...
                    'P_screp', o.sc_rep.P, 'P_cv', o.cv.P, ...
                    't_exact', tex, 't_cert', o.cert.runtime);
                assert(row.P_relax <= row.P_exact + 1.0e-6, 'Relaxation exceeded exact optimum.');
                assert(row.P_exact <= row.P_cert  + 1.0e-6, 'Exact optimum exceeded load-certified schedule.');
                rows{end + 1} = row; %#ok<AGROW>
            end
        end
    end
    res.rows = [rows{:}];
end

function [res_bench, res_temp, clear_days_by_rho] = exp_diurnal_benchmark(n_days, stream_mgr)
    tags = {'cert', 'cv', 'ged', 'sc_pred', 'sc_rep'};
    [lam24] = get_diurnal_profile();
    clear_days_by_rho = cell(2, 1);

    for rho = 1:2
        p = build_config('radio.reuse', rho, 'sim.n_days', n_days);
        [lo, hi] = compute_efficiency_bounds(p, stream_mgr.get(110 + rho));
        [env.Cc, env.Ch] = compute_capacity_envelopes(p, lo, hi);
        c_bar = p.radio.alpha * (p.radio.B / p.radio.reuse) * mean(compute_cell_masses(p)) * hi;

        days = cell(n_days, 1);
        for d = 1:n_days
            days{d} = run_diurnal_day(p, d - 1, stream_mgr, env, c_bar);
        end
        clear_days_by_rho{rho} = days;

        R = struct();
        for q = 1:numel(tags)
            R.(tags{q}) = compute_diurnal_energy_metrics(days, p, tags{q}, 10.0, 1.0);
        end
        gW = zeros(n_days, 1);
        gr = zeros(n_days, 1);
        rt = [];
        for d = 1:n_days
            Pc = cellfun(@(o) o.cert.P, days{d});
            Pr = cellfun(@(o) o.relax.P, days{d});
            gW(d) = mean(Pc - Pr);
            gr(d) = mean((Pc - Pr) ./ Pc);
            rt = [rt; cellfun(@(o) o.cert.runtime, days{d})]; %#ok<AGROW>
        end
        R.gap_W   = ci95_stats(gW);
        R.gap_rel = ci95_stats(gr);
        R.runtime_ms = struct('median', 1.0e3 * median(rt), 'p95', 1.0e3 * prctile_linear(rt, 95));
        R.eta_lo = lo;
        R.eta_hi = hi;
        R.cbar_Mbps = c_bar / 1.0e6;
        res_bench.(sprintf('rho%d', rho)) = R;

        hours = cell(24, 1);
        for h = 1:24
            Fs = cellfun(@(dy) dy{h}.cert.S / p.geom.N, days);
            es = cellfun(@(dy) 1.0 - dy{h}.cert.P / dy{h}.Pref, days);
            cv = cellfun(@(dy) conditional_cov(dy{h}.cert), days);
            hours{h} = struct('hour', h - 1, 'lam', lam24(h), 'Fsleep', ci95_stats(Fs), ...
                              'cov_haps', ci95_stats(cv), 'esr', ci95_stats(es));
        end
        res_temp.(sprintf('rho%d', rho)) = struct('hours', [hours{:}], 'day', R.cert);
    end
end

function res = exp_density_sweep(stream_mgr, n_snap)
    rows = {};
    for rho = 1:2
        p = build_config('radio.reuse', rho);
        [lo, hi] = compute_efficiency_bounds(p, stream_mgr.get(110 + rho));
        [env.Cc, env.Ch] = compute_capacity_envelopes(p, lo, hi);
        c_bar = p.radio.alpha * (p.radio.B / p.radio.reuse) * mean(compute_cell_masses(p)) * hi;
        for lam = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 16, 20]
            [Fs, es, cv, rv, Fcv, ecv] = deal(NaN(n_snap, 1));
            for k = 0:(n_snap - 1)
                sub_p = 30000 + 5000 * rho + 100 * lam + 2 * k + 1;
                sub_e = 30000 + 5000 * rho + 100 * lam + 2 * k + 2;
                pos_m = sample_vehicle_positions(lam, p, stream_mgr.get(sub_p));
                o = run_snapshot_schedulers(p, pos_m, sub_e, stream_mgr, env, c_bar, {'cert', 'cv'});
                Fs(k + 1)  = o.cert.S / p.geom.N;
                es(k + 1)  = 1.0 - o.cert.P / o.Pref;
                Fcv(k + 1) = o.cv.S / p.geom.N;
                ecv(k + 1) = 1.0 - o.cv.P / o.Pref;
                if o.cert.S > 0
                    cv(k + 1) = o.cert.cov_haps;
                    rv(k + 1) = o.cert.rate_viol;
                end
            end
            rows{end + 1} = struct('rho', rho, 'lam', lam, 'Fsleep', ci95_stats(Fs), ...
                'esr', ci95_stats(es), 'cov_haps', ci95_stats(cv), 'rate_viol', ci95_stats(rv), ...
                'Fsleep_cv', ci95_stats(Fcv), 'esr_cv', ci95_stats(ecv)); %#ok<AGROW>
        end
    end
    res.rows = [rows{:}];
end

function res = exp_net_energy(n_days, stream_mgr)
    rows = {};
    for rho = 1:2
        for st = {'light', 'deep'}
            p = build_config('radio.reuse', rho, 'power.sleep_state', st{1}, 'sim.n_days', n_days);
            [lo, hi] = compute_efficiency_bounds(p, stream_mgr.get(110 + rho));
            [env.Cc, env.Ch] = compute_capacity_envelopes(p, lo, hi);
            c_bar = p.radio.alpha * (p.radio.B / p.radio.reuse) * mean(compute_cell_masses(p)) * hi;
            days = cell(n_days, 1);
            for d = 1:n_days
                days{d} = run_diurnal_day(p, d - 1, stream_mgr, env, c_bar, {'cert'});
            end
            s = compute_diurnal_energy_metrics(days, p, 'cert', 10.0, 1.0);
            row = struct('rho', rho, 'sleep', st{1}, 'varsigma', p.derived.varsigma, ...
                'esr', s.esr, 'Kbar', s.Kbar, 'Fsleep', s.Fsleep, ...
                'transition_share', s.transition_share);
            for Pb = [5, 10, 15, 20]
                m_unw = compute_diurnal_energy_metrics(days, p, 'cert', Pb, 1.0);
                m_ngt = compute_diurnal_energy_metrics(days, p, 'cert', Pb, 1.0 / p.power.eta_rt);
                row.(sprintf('net_Pb%d', Pb))       = m_unw.net_esr;
                row.(sprintf('net_Pb%d_night', Pb)) = m_ngt.net_esr;
            end
            be = zeros(n_days, 1);
            for d = 1:n_days
                Es = sum(cellfun(@(o) o.Pref - o.cert.P, days{d}));
                Kh = sum(cellfun(@(o) o.cert.K, days{d}));
                be(d) = Es / max(Kh, eps);
            end
            row.Pbeam_breakeven = ci95_stats(be);
            rows{end + 1} = row; %#ok<AGROW>
        end
    end
    res.rows = [rows{:}];
end

function res = exp_aperture_sweep(n_days, stream_mgr)
    rows = {};
    for M = [20, 30, 40]
        for rho = 1:2
            for lB = [0.3, 0.4, 0.5, 0.7]
                p = build_config('radio.M', M, 'radio.reuse', rho, 'power.l_B', lB, 'sim.n_days', n_days);
                [lo, hi] = compute_efficiency_bounds(p, stream_mgr.get(aperture_eta_substream(M, rho)));
                [env.Cc, env.Ch] = compute_capacity_envelopes(p, lo, hi);
                c_bar = p.radio.alpha * (p.radio.B / p.radio.reuse) * mean(compute_cell_masses(p)) * hi;
                days = cell(n_days, 1);
                for d = 1:n_days
                    days{d} = run_diurnal_day(p, d - 1, stream_mgr, env, c_bar, {'cert'});
                end
                s10 = compute_diurnal_energy_metrics(days, p, 'cert', 10.0, 1.0);
                s5  = compute_diurnal_energy_metrics(days, p, 'cert', 5.0,  1.0);
                s10.net_esr_Pb10 = s10.net_esr;
                s10.net_esr_Pb5  = s5.net_esr;
                s10.M   = M;
                s10.rho = rho;
                s10.lB  = lB;
                rows{end + 1} = s10; %#ok<AGROW>
            end
        end
    end
    res.rows = [rows{:}];
end

function res = exp_channel_sensitivity(n_days, stream_mgr)
    specs = { ...
        'channel.sigma_plat_deg', [0.05, 0.2, 0.5, 1.0]; ...
        'channel.sigma_cal_deg',  [0.0, 0.05, 0.1, 0.2]; ...
        'channel.kappa_dB',       [5, 10, 15, 20]; ...
        'channel.rain_p',         [0.0, 0.1, 0.01]; ...
        'channel.R001',           [22, 26, 32]};
    short_names = {'sigma_plat_deg', 'sigma_cal_deg', 'kappa_dB', 'rain_p', 'R001'};
    res = struct();

    for rho = 1:2
        for q = 1:size(specs, 1)
            field_path = specs{q, 1};
            vals       = specs{q, 2};
            rr = {};
            for idx = 1:numel(vals)
                v = vals(idx);
                args = {'radio.reuse', rho, field_path, v, 'sim.n_days', n_days};
                if strcmp(short_names{q}, 'R001')
                    args = [args, {'channel.rain_p', 0.1}]; %#ok<AGROW>
                end
                p = build_config(args{:});
                [lo, hi] = compute_efficiency_bounds(p, stream_mgr.get(160 + 10 * rho + q));
                [env.Cc, env.Ch] = compute_capacity_envelopes(p, lo, hi);
                c_bar = p.radio.alpha * (p.radio.B / p.radio.reuse) * mean(compute_cell_masses(p)) * hi;
                days = cell(n_days, 1);
                for d = 1:n_days
                    days{d} = run_diurnal_day(p, d - 1, stream_mgr, env, c_bar, {'cert'});
                end
                s = compute_diurnal_energy_metrics(days, p, 'cert', 10.0, 1.0);
                s.val = v;
                rr{end + 1} = s; %#ok<AGROW>
            end
            res.(sprintf('%s_rho%d', short_names{q}, rho)) = [rr{:}];
        end
    end
end

function r2 = exp_round2_suite(n_days, stream_mgr, clear_days_by_rho)
    % 1. Capacity margin eps
    eps_vals = [0.0, 0.05, 0.10, 0.20, 0.26];
    for rho = 1:2
        p = build_config('radio.reuse', rho, 'sim.n_days', n_days);
        [lo, hi] = compute_efficiency_bounds(p, stream_mgr.get(110 + rho));
        [Cc0, Ch0] = compute_capacity_envelopes(p, lo, hi);
        c_bar = p.radio.alpha * (p.radio.B / p.radio.reuse) * mean(compute_cell_masses(p)) * hi;
        rows = {};
        for e = eps_vals
            env = struct('Cc', Cc0 * (1.0 - e), 'Ch', Ch0 * (1.0 + e));
            days = cell(n_days, 1);
            for d = 1:n_days
                days{d} = run_diurnal_day(p, d - 1, stream_mgr, env, c_bar, {'cert', 'relax'});
            end
            s = compute_diurnal_energy_metrics(days, p, 'cert', 10.0, 1.0);
            g = zeros(n_days, 1);
            for d = 1:n_days
                Pc = cellfun(@(o) o.cert.P, days{d});
                Pr = cellfun(@(o) o.relax.P, days{d});
                g(d) = mean((Pc - Pr) ./ Pc);
            end
            s.gap_rel = ci95_stats(g);
            s.eps = e;
            rows{end + 1} = s; %#ok<AGROW>
        end
        r2.eps.(sprintf('rho%d', rho)) = [rows{:}];
    end

    % 2. Joint rate outage including rate-aware CV ('cvrate')
    tags_rate = {'ref', 'cert', 'cv', 'cvrate', 'ged', 'sc_pred', 'sc_rep'};
    for rho = 1:2
        p = build_config('radio.reuse', rho, 'sim.n_days', n_days);
        [lo, hi] = compute_efficiency_bounds(p, stream_mgr.get(110 + rho));
        [env.Cc, env.Ch] = compute_capacity_envelopes(p, lo, hi);
        c_bar = p.radio.alpha * (p.radio.B / p.radio.reuse) * mean(compute_cell_masses(p)) * hi;
        days = cell(n_days, 1);
        for d = 1:n_days
            days{d} = run_diurnal_day(p, d - 1, stream_mgr, env, c_bar, ...
                {'cert', 'cv', 'cvrate', 'ged', 'sc'}, struct('rate_tau', 0.0));
        end
        R = struct();
        for q = 1:numel(tags_rate)
            R.(tags_rate{q}) = compute_diurnal_energy_metrics(days, p, tags_rate{q}, 10.0, 1.0);
        end
        r2.rate.(sprintf('rho%d', rho)) = R;
    end

    % 3. Temporal scope: snapshot hold & scenario-based hour-level certificate
    J_eval = 5;
    J_plan = 20;
    for rho = 1:2
        p = build_config('radio.reuse', rho, 'sim.n_days', n_days);
        [lo, hi] = compute_efficiency_bounds(p, stream_mgr.get(110 + rho));
        [env.Cc, env.Ch] = compute_capacity_envelopes(p, lo, hi);
        c_bar = p.radio.alpha * (p.radio.B / p.radio.reuse) * mean(compute_cell_masses(p)) * hi;
        days = cell(n_days, 1);
        for d = 1:n_days
            days{d} = run_diurnal_day(p, d - 1, stream_mgr, env, c_bar, {'cert', 'cv'});
            for h = 1:numel(days{d})
                o = days{d}{h};
                ex_pos = cell(J_plan, 1);
                for j = 1:J_plan
                    sub_jp = 500000 + 10000 * rho + 500 * d + 20 * h + j;
                    ex_pos{j} = sample_vehicle_positions(o.lam, p, stream_mgr.get(sub_jp));
                end
                oh = run_snapshot_schedulers(p, o.pos, o.eval_substream, stream_mgr, env, c_bar, ...
                    {'cert'}, struct('extra_pos', {ex_pos}));
                days{d}{h}.cert_hr = oh.cert;
            end
        end

        R = struct();
        for tg = {'cert', 'cv', 'cert_hr'}
            [lv0, c20, rv0, lv, c2, rv] = deal([]);
            for d = 1:n_days
                for h = 1:numel(days{d})
                    o = days{d}{h};
                    t = o.(tg{1});
                    if t.S == 0
                        continue;
                    end
                    lv0(end + 1) = t.load_viol > 0; %#ok<AGROW>
                    c20(end + 1) = ~t.C2_ok; %#ok<AGROW>
                    rv0(end + 1) = t.rate_viol; %#ok<AGROW>
                    for j = 1:J_eval
                        sub_jd = 600000 + 10000 * rho + 500 * d + 20 * h + 2 * j + 1;
                        sub_je = 600000 + 10000 * rho + 500 * d + 20 * h + 2 * j + 2;
                        pos_j = sample_vehicle_positions(o.lam, p, stream_mgr.get(sub_jd));
                        e = evaluate_schedule_metrics(t.x, pos_j, p, sub_je, stream_mgr);
                        lv(end + 1) = e.load_viol > 0; %#ok<AGROW>
                        c2(end + 1) = ~e.C2_ok; %#ok<AGROW>
                        rv(end + 1) = e.rate_viol; %#ok<AGROW>
                    end
                end
            end
            if isempty(lv0)
                [lv0, c20, rv0, lv, c2, rv] = deal(0);
            end
            s = compute_diurnal_energy_metrics(days, p, tg{1}, 10.0, 1.0);
            R.(tg{1}) = struct('esr', s.esr, 'net_esr', s.net_esr, ...
                'n_snap', numel(lv0), 'n_redraw', numel(lv), ...
                'snapshot', struct('load_viol', ci95_stats(lv0(:)), 'c2_fail', ci95_stats(c20(:)), 'rate_viol', ci95_stats(rv0(:))), ...
                'held',     struct('load_viol', ci95_stats(lv(:)),  'c2_fail', ci95_stats(c2(:)),  'rate_viol', ci95_stats(rv(:))));
        end
        r2.hold.(sprintf('rho%d', rho)) = R;
    end

    % 4. Rain-aware coverage Pareto front
    states = [0.0, 0.1, 0.01];
    gammas = [0.0, 0.3, 0.5, 0.7, 0.9];
    for rho = 1:2
        clear_days = clear_days_by_rho{rho};
        R = struct();
        for si = 1:numel(states)
            ps = build_config('radio.reuse', rho, 'channel.rain_p', states(si), 'sim.n_days', n_days);
            [los, his] = compute_efficiency_bounds(ps, stream_mgr.get(rain_eta_substream(rho, si)));
            [envs.Cc, envs.Ch] = compute_capacity_envelopes(ps, los, his);
            cbars = ps.radio.alpha * (ps.radio.B / ps.radio.reuse) * mean(compute_cell_masses(ps)) * his;
            covc = compute_cell_coverage_proxy(ps, stream_mgr.get(200 + 10 * rho + si));

            ev_days = clear_days;
            for d = 1:n_days
                for h = 1:numel(ev_days{d})
                    o = ev_days{d}{h};
                    ev_days{d}{h}.cert = evaluate_schedule_metrics(o.cert.x, o.pos, ps, o.eval_substream, stream_mgr);
                end
            end
            st = struct('rain_p', states(si), 'cov_proxy', covc, ...
                        'clear_plan', compute_diurnal_energy_metrics(ev_days, ps, 'cert', 10.0, 1.0));
            fr = {};
            for g = gammas
                force = covc < g;
                days = cell(n_days, 1);
                for d = 1:n_days
                    days{d} = run_diurnal_day(ps, d - 1, stream_mgr, envs, cbars, {'cert'}, struct('force_on', force));
                end
                s = compute_diurnal_energy_metrics(days, ps, 'cert', 10.0, 1.0);
                nw = [];
                for d = 1:n_days
                    for h = 1:numel(days{d})
                        xc = clear_days{d}{h}.cert.x;
                        xr = days{d}{h}.cert.x;
                        nw(end + 1) = sum(xr > 0.5 & xc < 0.5); %#ok<AGROW>
                    end
                end
                s.gamma = g;
                s.n_forced = nnz(force);
                s.wake_cells_per_event = ci95_stats(nw(:));
                s.wake_J_per_event = mean(nw) * ps.derived.E_tr;
                fr{end + 1} = s; %#ok<AGROW>
            end
            st.front = [fr{:}];
            R.(sprintf('s%d', si)) = st;
        end
        r2.rain.(sprintf('rho%d', rho)) = R;
    end

    % 5. Payload DC power decomposition & solar-daylight storage weighting
    etaPA = [0.10, 0.14, 0.20, 0.30];
    pbb   = [0.0, 0.5, 1.0, 2.0];
    cool  = [0.0, 0.2, 0.4];
    sites = struct('name', {'52N_summer', '52N_winter', 'equator_equinox'}, ...
                   'lat', {52, 52, 0}, 'doy', {172, 355, 80});
    eta_rt = [0.80, 0.90, 0.95];
    elev_min = 10.0;

    for rho = 1:2
        p = build_config('radio.reuse', rho, 'sim.n_days', n_days);
        days = clear_days_by_rho{rho};
        H = numel(days{1});
        Ps = zeros(n_days, H);
        K  = zeros(n_days, H);
        Pr = zeros(n_days, H);
        for d = 1:n_days
            for h = 1:H
                o = days{d}{h};
                Pr(d, h) = o.Pref;
                Ps(d, h) = o.cert.P;
                K(d, h)  = o.cert.K;
            end
        end
        [A, B, C] = ndgrid(etaPA, pbb, cool);
        Pb = compute_payload_beam_power(p.radio.P_tx, A, B, C);
        net = zeros([size(Pb), 2]);
        for idx = 1:numel(Pb)
            v = 1.0 - (sum(Ps, 2) + Pb(idx) * sum(K, 2)) ./ sum(Pr, 2);
            c = ci95_stats(v);
            [i1, i2, i3] = ind2sub(size(Pb), idx);
            net(i1, i2, i3, :) = reshape(c, 1, 1, 1, 2);
        end
        be = ci95_stats(sum(Pr - Ps, 2) ./ max(sum(K, 2), eps));
        st = {};
        for s_idx = 1:numel(sites)
            dayh = compute_solar_hours(sites(s_idx).lat, sites(s_idx).doy, elev_min);
            hrs  = cellfun(@(o) mod(o.hour, 24) + 1, days{1});
            for e = eta_rt
                w = ones(1, H);
                w(~dayh(hrs)) = 1.0 / e;
                bes = ci95_stats(sum(Pr - Ps, 2) ./ max(sum(K .* w, 2), eps));
                n10 = ci95_stats(1.0 - (sum(Ps, 2) + 10.0 * sum(K .* w, 2)) ./ sum(Pr, 2));
                st{end + 1} = struct('site', sites(s_idx).name, 'lat', sites(s_idx).lat, ...
                    'doy', sites(s_idx).doy, 'n_sun_hours', nnz(dayh), 'eta_rt', e, ...
                    'breakeven_W', bes, 'net_Pb10', n10); %#ok<AGROW>
            end
        end
        r2.energy2.(sprintf('rho%d', rho)) = struct('etaPA', etaPA, 'p_bb', pbb, 'c_cool', cool, ...
            'P_beam', Pb, 'net_esr', net, 'breakeven_unweighted', be, 'storage', [st{:}], ...
            'esr', ci95_stats(1.0 - sum(Ps, 2) ./ sum(Pr, 2)), 'Kbar', mean(K(:)));
    end
end

function id = aperture_eta_substream(M, rho)
%APERTURE_ETA_SUBSTREAM  Efficiency-bound substream for the aperture sweep.
%   M = 40 is the default array and reuses the benchmark substream 110 + rho
%   (the bounds do not depend on l_B). Other apertures use 300 + M + rho, which
%   avoids the former overlap of 140 + M + rho with the sensitivity sweep
%   (160 + 10 rho + q) and the round-2 parts.
    if M == 40
        id = 110 + rho;
    else
        id = 300 + M + rho;
    end
end

function id = rain_eta_substream(rho, si)
%RAIN_ETA_SUBSTREAM  Efficiency-bound substream for rain state si (1 = clear sky).
%   Clear sky reuses the benchmark substream 110 + rho, so that the clear-sky
%   schedules of every part are identical. Rain states reuse the substream of
%   the rain_p sweep of EXP_CHANNEL_SENSITIVITY (160 + 10 rho + 4), so that the
%   rain-aware plans without coverage rule coincide with Fig. 8.
    if si == 1
        id = 110 + rho;
    else
        id = 160 + 10 * rho + 4;
    end
end

function c = conditional_cov(t)
    if t.S > 0
        c = t.cov_haps;
    else
        c = NaN;
    end
end

function q = prctile_linear(x, pc)
    x = sort(x(:));
    n = numel(x);
    pos = 1.0 + (n - 1.0) * pc / 100.0;
    lo = floor(pos);
    hi = min(lo + 1, n);
    q = x(lo) + (pos - lo) * (x(hi) - x(lo));
end

function save_json_file(filepath, data)
    fid = fopen(filepath, 'w');
    assert(fid ~= -1, 'Could not open %s for writing.', filepath);
    fprintf(fid, '%s', jsonencode(data));
    fclose(fid);
end
