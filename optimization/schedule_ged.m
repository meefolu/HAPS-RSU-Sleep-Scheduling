function x = schedule_ged(r_carried, C_check, forced_on, cfg, c_load)
%SCHEDULE_GED  Greedy Energy-Descending Sleep Scheduler, Algorithm 1.

    if nargin < 5
        c_load = [];
    end
    N     = cfg.geom.N;
    S_max = cfg.derived.S_max;
    n_max = cfg.derived.n_max;

    sigma = cfg.power.P0 + cfg.power.delta_p * cfg.power.P_max * (r_carried(:) / cfg.traffic.C_RSU) - cfg.derived.P_sl;
    [~, order] = sort(-sigma);

    x     = ones(N, 1);
    R_off = 0.0;
    S     = 0;

    for idx = order.'
        if S >= S_max
            break;
        end
        if forced_on(idx)
            continue;
        end
        if R_off + r_carried(idx) > C_check(S + 2)
            continue;
        end
        if ~isempty(c_load)
            x_cand = x;
            x_cand(idx) = 0;
            asleep_mask = (x_cand < 0.5);
            violated = false;
            for k = find(asleep_mask).'
                if any(c_load(k, :)) && sum(c_load(k, :) .* asleep_mask.') > n_max
                    violated = true;
                    break;
                end
            end
            if violated
                continue;
            end
        end
        x(idx) = 0;
        R_off  = R_off + r_carried(idx);
        S      = S + 1;
    end
end
