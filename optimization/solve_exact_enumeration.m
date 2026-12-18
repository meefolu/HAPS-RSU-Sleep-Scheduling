function [P_opt, x_opt, n_feasible] = solve_exact_enumeration(pos_m, cfg, substream_id, stream_mgr)
%SOLVE_EXACT_ENUMERATION  Pruned branch-and-bound exact optimum of P0 (N <= 15), Sec. 3.7.

    N = cfg.geom.N;
    if N > 15
        error('solve_exact_enumeration:TooLarge', 'Exact enumeration is restricted to N <= 15.');
    end
    r_carried = compute_offered_and_carried_load(pos_m, cfg);
    S_max = cfg.derived.S_max;
    P_all = sum(compute_rsu_power(ones(N, 1), r_carried, cfg));
    P_opt = P_all;
    x_opt = ones(N, 1);
    n_feasible = 0;

    sigma = cfg.power.P0 + cfg.power.delta_p * cfg.power.P_max * (r_carried / cfg.traffic.C_RSU) - cfg.derived.P_sl;
    for S = S_max:-1:1
        combos = nchoosek(1:N, S);
        for q = 1:size(combos, 1)
            A = combos(q, :);
            P_cand = P_all - sum(sigma(A));
            if P_cand >= P_opt - 1.0e-9
                continue;
            end
            ev = evaluate_coupled_snapshot(A, pos_m, cfg, stream_mgr.get(substream_id));
            if (ev.load_viol == 0) && (ev.C >= sum(r_carried(A)))
                n_feasible = n_feasible + 1;
                x_opt = ones(N, 1);
                x_opt(A) = 0;
                P_opt = P_cand;
            end
        end
    end
end
