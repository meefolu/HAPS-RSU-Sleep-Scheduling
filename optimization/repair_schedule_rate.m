function x = repair_schedule_rate(x_init, pos_m, r_carried, cfg, substream_id, stream_mgr, tau, nsub)
%REPAIR_SCHEDULE_RATE  Wake sleeping RSUs until C2, C3, and per-vehicle rate target hold.

    if nargin < 7 || isempty(tau), tau = 0.0; end
    if nargin < 8 || isempty(nsub), nsub = 1000; end
    x = x_init(:);
    N = cfg.geom.N;
    cell_of = min(max(floor(pos_m(:) / cfg.geom.d_RSU) + 1, 1), N);

    for iter = 1:N %#ok<NASGU>
        cells = find(x < 0.5);
        if isempty(cells)
            return;
        end
        ev = evaluate_coupled_snapshot(cells, pos_m, cfg, stream_mgr.get(substream_id), nsub, true);
        if (ev.load_viol == 0) && (ev.C >= sum(r_carried(cells))) && (ev.rate_viol_frac <= tau)
            return;
        end
        srv = find(ismember(cell_of, cells));
        bad = srv(ev.idx(ev.rate < cfg.traffic.rho0));
        score = accumarray(cell_of(bad), 1, [N, 1]);
        if any(score(cells) > 0)
            [~, worst_idx] = max(score(cells));
        else
            [~, worst_idx] = max(r_carried(cells));
        end
        x(cells(worst_idx)) = 1;
    end
end
