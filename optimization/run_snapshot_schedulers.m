function out = run_snapshot_schedulers(cfg, pos_m, eval_substream, stream_mgr, env, c_bar, which, opts)
%RUN_SNAPSHOT_SCHEDULERS  Execute requested schedulers on a snapshot with Common Random Numbers.

    if nargin < 7 || isempty(which)
        which = {'cert', 'relax', 'ged', 'sc', 'cv'};
    end
    if nargin < 8
        opts = struct();
    end

    N = cfg.geom.N;
    force_on = false(N, 1);
    if isfield(opts, 'force_on')
        force_on = logical(opts.force_on(:));
    end
    tau = 0.0;
    if isfield(opts, 'rate_tau')
        tau = opts.rate_tau;
    end

    r_carried = compute_offered_and_carried_load(pos_m, cfg);
    [L_up, l_lo, c_load] = compute_load_certificates(pos_m, cfg);
    if isfield(opts, 'extra_pos')
        for k = 1:numel(opts.extra_pos)
            [L_k, ~, c_k] = compute_load_certificates(opts.extra_pos{k}, cfg);
            L_up   = max(L_up, L_k);
            c_load = max(c_load, c_k);
        end
    end

    need_cert = (L_up > cfg.derived.n_max);
    c_active  = bsxfun(@times, c_load, need_cert);
    on_cert   = (need_cert & (diag(c_active) > cfg.derived.n_max)) | force_on;
    on_relax  = (l_lo > cfg.derived.n_max) | force_on;

    out.Pref = sum(compute_rsu_power(ones(N, 1), r_carried, cfg));
    out.nveh = numel(pos_m);

    has = @(tag) any(strcmp(which, tag));
    if has('cert') || has('cv') || has('cvrate')
        [x_cert, rt_cert] = solve_schedule_milp(r_carried, env.Cc, on_cert, cfg, c_active);
        out.cert = evaluate_schedule_metrics(x_cert, pos_m, cfg, eval_substream, stream_mgr);
        out.cert.runtime = rt_cert;

        if has('cv')
            t_cv = tic;
            x_cv = schedule_verify_grow(x_cert, pos_m, r_carried, cfg, eval_substream, stream_mgr, ...
                                        struct('force_on', force_on));
            out.cv = evaluate_schedule_metrics(x_cv, pos_m, cfg, eval_substream, stream_mgr);
            out.cv.runtime = rt_cert + toc(t_cv);
        end
        if has('cvrate')
            t_cvr = tic;
            x_cvr = repair_schedule_rate(x_cert, pos_m, r_carried, cfg, eval_substream, stream_mgr, tau);
            x_cvr = schedule_verify_grow(x_cvr, pos_m, r_carried, cfg, eval_substream, stream_mgr, ...
                                         struct('force_on', force_on, 'rate_tau', tau));
            out.cvrate = evaluate_schedule_metrics(x_cvr, pos_m, cfg, eval_substream, stream_mgr);
            out.cvrate.runtime = rt_cert + toc(t_cvr);
        end
    end
    if has('relax')
        [x_rel, rt_rel] = solve_schedule_milp(r_carried, env.Ch, on_relax, cfg);
        out.relax = struct('P', sum(compute_rsu_power(x_rel, r_carried, cfg)), ...
                           'S', sum(x_rel < 0.5), 'runtime', rt_rel);
    end
    if has('ged')
        t_ged = tic;
        x_ged = schedule_ged(r_carried, env.Cc, on_cert, cfg, c_active);
        out.ged = evaluate_schedule_metrics(x_ged, pos_m, cfg, eval_substream, stream_mgr);
        out.ged.runtime = toc(t_ged);
    end
    if has('sc')
        C_static = c_bar * (0:numel(env.Cc) - 1)';
        [x_sc, rt_sc] = solve_schedule_milp(r_carried, C_static, false(N, 1), cfg);
        out.sc_pred = evaluate_schedule_metrics(x_sc, pos_m, cfg, eval_substream, stream_mgr);
        out.sc_pred.runtime = rt_sc;

        t_rep = tic;
        x_rep = repair_schedule_load(x_sc, pos_m, r_carried, cfg, eval_substream, stream_mgr);
        out.sc_rep = evaluate_schedule_metrics(x_rep, pos_m, cfg, eval_substream, stream_mgr);
        out.sc_rep.runtime = rt_sc + toc(t_rep);
    end
end
