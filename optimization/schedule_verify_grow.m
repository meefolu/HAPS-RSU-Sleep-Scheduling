function x = schedule_verify_grow(x_init, pos_m, r_carried, cfg, substream_id, stream_mgr, opts)
%SCHEDULE_VERIFY_GROW  Certify-then-Verify (CV) and rate-aware CV extension, Sec. 3.7.

    if nargin < 7
        opts = struct();
    end
    N = cfg.geom.N;
    force_on = false(N, 1);
    if isfield(opts, 'force_on')
        force_on = logical(opts.force_on(:));
    end
    has_rate_cap = isfield(opts, 'rate_tau') && ~isempty(opts.rate_tau);
    nsub = 1000;
    if isfield(opts, 'nsub')
        nsub = opts.nsub;
    end

    x = x_init(:);
    S_max = cfg.derived.S_max;
    sigma = cfg.power.P0 + cfg.power.delta_p * cfg.power.P_max * (r_carried(:) / cfg.traffic.C_RSU) - cfg.derived.P_sl;
    [~, order] = sort(-sigma);

    for idx = order.'
        if sum(x < 0.5) >= S_max
            break;
        end
        if x(idx) < 0.5 || force_on(idx)
            continue;
        end
        x_cand = x;
        x_cand(idx) = 0;
        cells = find(x_cand < 0.5);

        s_eval = stream_mgr.get(substream_id);
        if has_rate_cap
            ev = evaluate_coupled_snapshot(cells, pos_m, cfg, s_eval, nsub, false);
            ok = (ev.load_viol == 0) && (ev.C >= sum(r_carried(cells))) && ...
                 (ev.rate_viol_frac <= opts.rate_tau);
        else
            ev = evaluate_coupled_snapshot(cells, pos_m, cfg, s_eval);
            ok = (ev.load_viol == 0) && (ev.C >= sum(r_carried(cells)));
        end
        if ok
            x = x_cand;
        end
    end
end
