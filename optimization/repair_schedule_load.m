function x = repair_schedule_load(x_init, pos_m, r_carried, cfg, substream_id, stream_mgr)
%REPAIR_SCHEDULE_LOAD  Runtime repair for Static-Capacity (SC) reference, Sec. 3.7.

    x = x_init(:);
    N = cfg.geom.N;
    cell_of = min(max(floor(pos_m(:) / cfg.geom.d_RSU) + 1, 1), N);

    for iter = 1:N %#ok<NASGU>
        cells = find(x < 0.5);
        if isempty(cells)
            return;
        end
        ev = evaluate_coupled_snapshot(cells, pos_m, cfg, stream_mgr.get(substream_id));
        if (ev.load_viol == 0) && (ev.C >= sum(r_carried(cells)))
            return;
        end
        if ev.load_viol > 0
            [u_beams, K] = provision_beams(cells, cfg);
            srv = ismember(cell_of, cells);
            [~, ~, ~, u_srv] = compute_geometry(pos_m(srv), cfg);
            [~, assign] = min(abs(u_srv - u_beams.'), [], 2);
            ld = accumarray(assign, 1, [K, 1]);
            overloaded = ld(assign) > cfg.derived.n_max;
            c_srv = cell_of(srv);
            score = accumarray(c_srv(overloaded), 1, [N, 1]);
            [~, worst_idx] = max(score(cells));
        else
            [~, worst_idx] = max(r_carried(cells));
        end
        x(cells(worst_idx)) = 1;
    end
end
