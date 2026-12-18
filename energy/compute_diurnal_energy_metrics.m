function summary = compute_diurnal_energy_metrics(days, cfg, tag, P_beam_w, omega_night)
%COMPUTE_DIURNAL_ENERGY_METRICS  Exact diurnal energy and joint QoS metrics, Eqs. (3), (20)-(24).
%
%   Includes state-transition energy delta_{i,t} * E_tr inside total terrestrial
%   energy E_{i,t} per Eqs. (20)-(23), and also reports steady-state ESR without
%   transitions and transition energy share for diagnostic transparency.

    if nargin < 4 || isempty(P_beam_w)
        P_beam_w = cfg.derived.P_beam;
    end
    if nargin < 5 || isempty(omega_night)
        omega_night = 1.0;
    end

    [~, night_mask] = get_diurnal_profile();
    dt_s = cfg.power.delta_t_s;
    E_tr = cfg.derived.E_tr;
    N    = cfg.geom.N;
    nd   = numel(days);

    [esr_tot, esr_ss, net_esr, cov_haps, cov_all, rate_haps, rate_out, rsu_out, ...
     load_viol, c2_fail, F_sleep, K_bar, tr_share] = deal(zeros(nd, 1));

    for d = 1:nd
        rows = days{d};
        nh   = numel(rows);
        E_steady_J = 0.0;
        E_ref_J    = 0.0;
        E_haps_J   = 0.0;
        X_mat      = ones(N, nh);

        w_haps = zeros(nh, 1);
        c_haps = NaN(nh, 1);
        r_haps = zeros(nh, 1);
        n_tot_sum = 0; haps_short_sum = 0; rsu_short_sum = 0; uncov_haps_sum = 0;
        lv_cnt = 0; c2_cnt = 0; S_sum = 0; K_sum = 0;

        for h = 1:nh
            o = rows{h};
            t = o.(tag);
            hr_idx = mod(o.hour, 24) + 1;
            omega_t = 1.0;
            if night_mask(hr_idx)
                omega_t = omega_night;
            end

            E_steady_J = E_steady_J + t.P * dt_s;
            E_ref_J    = E_ref_J    + o.Pref * dt_s;
            E_haps_J   = E_haps_J   + omega_t * t.K * P_beam_w * dt_s;

            if isfield(t, 'x') && ~isempty(t.x)
                X_mat(:, h) = t.x(:);
            end
            w_haps(h) = t.n_haps;
            c_haps(h) = t.cov_haps;
            r_haps(h) = t.rate_viol;

            n_tot_sum      = n_tot_sum + t.n_tot;
            haps_short_sum = haps_short_sum + t.haps_short;
            rsu_short_sum  = rsu_short_sum + t.rsu_short;
            if t.n_haps > 0
                uncov_haps_sum = uncov_haps_sum + t.n_haps * (1.0 - t.cov_haps);
            end
            lv_cnt = lv_cnt + (t.load_viol > 0);
            c2_cnt = c2_cnt + (~t.C2_ok);
            S_sum  = S_sum + t.S;
            K_sum  = K_sum + t.K;
        end

        n_transitions = sum(sum(abs(diff(X_mat, 1, 2))));
        E_trans_J     = n_transitions * E_tr;
        E_total_J     = E_steady_J + E_trans_J;

        esr_tot(d)  = 1.0 - E_total_J / E_ref_J;
        esr_ss(d)   = 1.0 - E_steady_J / E_ref_J;
        net_esr(d)  = 1.0 - (E_total_J + E_haps_J) / E_ref_J;
        tr_share(d) = E_trans_J / E_ref_J;

        valid_h = w_haps > 0;
        if any(valid_h)
            cov_haps(d)  = sum(w_haps(valid_h) .* c_haps(valid_h)) / sum(w_haps(valid_h));
            rate_haps(d) = sum(w_haps(valid_h) .* r_haps(valid_h)) / sum(w_haps(valid_h));
        else
            cov_haps(d)  = NaN;
            rate_haps(d) = 0.0;
        end
        cov_all(d)   = 1.0 - uncov_haps_sum / max(n_tot_sum, 1);
        rate_out(d)  = (haps_short_sum + rsu_short_sum) / max(n_tot_sum, 1);
        rsu_out(d)   = rsu_short_sum / max(n_tot_sum, 1);
        load_viol(d) = lv_cnt / nh;
        c2_fail(d)   = c2_cnt / nh;
        F_sleep(d)   = S_sum / (nh * N);
        K_bar(d)     = K_sum / nh;
    end

    summary = struct( ...
        'esr',              ci95_stats(esr_tot), ...
        'esr_steady_state', ci95_stats(esr_ss), ...
        'net_esr',          ci95_stats(net_esr), ...
        'transition_share', ci95_stats(tr_share), ...
        'cov_haps',         ci95_stats(cov_haps), ...
        'cov_all',          ci95_stats(cov_all), ...
        'rate_viol',        ci95_stats(rate_haps), ...
        'rate_out',         ci95_stats(rate_out), ...
        'rsu_out',          ci95_stats(rsu_out), ...
        'snap_load_viol',   ci95_stats(load_viol), ...
        'c2_fail',          ci95_stats(c2_fail), ...
        'Fsleep',           ci95_stats(F_sleep), ...
        'Kbar',             ci95_stats(K_bar));
end
