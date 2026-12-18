function audit = audit_envelope_robustness(stream_mgr, n_draws)
%AUDIT_ENVELOPE_ROBUSTNESS  Exhaustive N=12 envelope robustness & failure audit (Sec. 3.4).

    if nargin < 2 || isempty(n_draws)
        n_draws = 20;
    end
    q = build_config('geom.N', 12, 'geom.L', 24.0e3, 'sim.N_MC', 48);
    [lo, hi] = compute_efficiency_bounds(q, stream_mgr.get(190));
    [Cc, Ch] = compute_capacity_envelopes(q, lo, hi);

    Kviol  = zeros(n_draws, 1);
    below  = zeros(n_draws, 1);
    above  = zeros(n_draws, 1);
    rmin   = Inf(n_draws, 1);
    rmax   = -Inf(n_draws, 1);
    Sworst = zeros(n_draws, 1);
    rminS  = Inf(7, 1);
    rec    = zeros(0, 8);

    for d = 1:n_draws
        pos_m = sample_vehicle_positions(6.0, q, stream_mgr.get(700000 + d));
        r_vec = compute_offered_and_carried_load(pos_m, q);
        for S = 1:7
            [kc, kh] = compute_beam_envelopes(S, q);
            combos = nchoosek(1:q.geom.N, S);
            for c = 1:size(combos, 1)
                ev = evaluate_coupled_snapshot(combos(c, :), pos_m, q, stream_mgr.get(710000 + d));
                Kviol(d) = Kviol(d) + (ev.K < kc || ev.K > kh);
                below(d) = below(d) + (ev.C < Cc(S + 1) - 1.0e-3);
                above(d) = above(d) + (ev.C > Ch(S + 1) + 1.0e-3);
                ratio = ev.C / Cc(S + 1);
                rminS(S) = min(rminS(S), ratio);
                if ratio < rmin(d)
                    rmin(d) = ratio;
                    Sworst(d) = S;
                end
                rmax(d) = max(rmax(d), ev.C / Ch(S + 1));
                if ev.C < Cc(S + 1) - 1.0e-3
                    Roff = sum(r_vec(combos(c, :)));
                    rec(end + 1, :) = [d, S, ev.K, ratio, ev.C / max(Roff, eps), ...
                                       ev.load_viol, ev.max_load, Roff / 1.0e6]; %#ok<AGROW>
                end
            end
        end
    end

    epsS = max(0.0, 1.0 - rminS);
    audit.robustness_table = table((1:n_draws)', Kviol, below, rmin, Sworst, above, rmax, ...
        'VariableNames', {'draw_id', 'K_viol', 'C_below_lower', 'min_C_over_Cc', ...
                          'S_at_min', 'C_above_upper', 'max_C_over_Ch'});
    audit.failures_table = array2table(rec, 'VariableNames', ...
        {'draw_id', 'S', 'K', 'C_over_Cc', 'C_over_Roff', 'load_viol', 'max_load', 'Roff_Mbps'});
    audit.eps_by_S_table = table((1:7)', rminS, epsS, ...
        'VariableNames', {'S', 'min_C_over_Cc', 'eps_S'});
end
