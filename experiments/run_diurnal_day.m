function day_rows = run_diurnal_day(cfg, day_index, stream_mgr, env, c_bar, which, opts)
%RUN_DIURNAL_DAY  Simulate one 24-hour diurnal cycle using isolated substreams.
%
%   day_rows = run_diurnal_day(cfg, day_index, stream_mgr, env, c_bar, which, opts)
%   draws 24 independent hourly vehicle snapshots and evaluates all requested
%   schedulers with Common Random Numbers. Substream IDs are deterministic
%   functions of (day_index, hour) so results are invariant to execution order.

    if nargin < 6 || isempty(which)
        which = {'cert', 'cv', 'ged', 'sc', 'relax'};
    end
    if nargin < 7
        opts = struct();
    end

    [strata, ~, hours] = get_diurnal_profile();
    nh = numel(strata);
    day_rows = cell(nh, 1);

    for h = 1:nh
        sub_draw = 100000 + 1000 * day_index + 10 * h + 1;
        sub_eval = 100000 + 1000 * day_index + 10 * h + 2;

        pos_m = sample_vehicle_positions(strata(h), cfg, stream_mgr.get(sub_draw));
        rec = run_snapshot_schedulers(cfg, pos_m, sub_eval, stream_mgr, env, c_bar, which, opts);
        rec.ref = evaluate_schedule_metrics(ones(cfg.geom.N, 1), pos_m, cfg, sub_eval, stream_mgr);
        rec.hour = hours(h);
        rec.lam  = strata(h);
        rec.pos  = pos_m;
        rec.eval_substream = sub_eval;
        day_rows{h} = rec;
    end
end
