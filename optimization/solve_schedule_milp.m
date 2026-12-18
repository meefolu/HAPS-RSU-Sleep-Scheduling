function [x_opt, runtime_s, status] = solve_schedule_milp(r_carried, C_env, forced_on, cfg, c_load)
%SOLVE_SCHEDULE_MILP  Exact MILP solver for the load-certified restriction (Prop. 2) & relaxation (Prop. 3).
%
%   Normalizes the capacity-coupling inequality by C_RSU so all matrix entries
%   are O(1)-O(N), preventing intlinprog numerical/presolve failures (-1000@4)
%   while preserving exact mathematical equivalence.

    if nargin < 5
        c_load = [];
    end
    N  = cfg.geom.N;
    nz = numel(C_env);
    nv = N + nz;

    % Dimensionless scaling for capacity row (exact algebraic equivalence)
    cap_scale = max(cfg.traffic.C_RSU, 1.0);
    r_norm    = r_carried(:) / cap_scale;
    C_norm    = C_env(:)     / cap_scale;

    sigma = cfg.power.P0 + cfg.power.delta_p * cfg.power.P_max * r_norm - cfg.derived.P_sl;
    f_obj = [sigma; zeros(nz, 1)];

    % SOS-1 cardinality selection & linking constraints (Eq. 31)
    Aeq = [zeros(1, N), ones(1, nz); ...
           ones(1, N),  (0:nz - 1)];
    beq = [1.0; double(N)];

    % Capacity coupling (Eq. 32, scaled) & minimum active terrestrial fraction (Eq. 26)
    A_ineq = [-r_norm.',    -C_norm.'; ...
              -ones(1, N),   zeros(1, nz)];
    b_ineq = [-sum(r_norm); -ceil(N * cfg.power.l_B)];

    % Per-cell load certificates (Eq. 34)
    if ~isempty(c_load)
        n_max = cfg.derived.n_max;
        for i = 1:N
            ci = c_load(i, :);
            sum_ci = sum(ci);
            if sum_ci <= n_max
                continue;
            end
            row = [-ci, zeros(1, nz)];
            row(i) = row(i) - sum_ci;
            A_ineq = [A_ineq; row]; %#ok<AGROW>
            b_ineq = [b_ineq; n_max - sum_ci]; %#ok<AGROW>
        end
    end

    lb = [double(forced_on(:)); zeros(nz, 1)];
    ub = ones(nv, 1);

    t_start = tic;
    if exist('intlinprog', 'file') == 2 && exist('OCTAVE_VERSION', 'builtin') == 0
        rel_gap = max(cfg.sim.milp_rel_gap, 1.0e-12);
        abs_gap = max(cfg.sim.milp_abs_gap, 1.0e-9);
        [sol, status] = run_intlinprog_safe(f_obj, nv, A_ineq, b_ineq, Aeq, beq, lb, ub, ...
                                            rel_gap, abs_gap, cfg.sim.milp_max_time_s);
    else
        ctype = [repmat('U', size(A_ineq, 1), 1); repmat('S', 2, 1)];
        param.msglev = 0;
        param.tmlim  = round(1000 * cfg.sim.milp_max_time_s);
        param.presol = 1;
        [sol, ~, err, extra] = glpk(f_obj, [A_ineq; Aeq], [b_ineq; beq], lb, ub, ...
                                    ctype, repmat('I', nv, 1), 1, param);
        status = double(err ~= 0 || extra.status ~= 5);
    end
    runtime_s = toc(t_start);

    if status ~= 0 || isempty(sol)
        error('solve_schedule_milp:NotProvenOptimal', ...
              'MILP solver failed to prove optimality (status = %d).', status);
    end

    x_opt = round(sol(1:N));

    % Independent feasibility verification against unscaled constraints
    S_sol = sum(x_opt < 0.5);
    assert(sum(x_opt) >= ceil(N * cfg.power.l_B), ...
           'solve_schedule_milp:C1Violation', 'Returned schedule violated C1.');
    assert(sum(r_carried(x_opt < 0.5)) <= C_env(S_sol + 1) + 1.0e-6 * cap_scale, ...
           'solve_schedule_milp:C2Violation', 'Returned schedule violated C2.');
end

function [sol, status] = run_intlinprog_safe(f, nv, A, b, Aeq, beq, lb, ub, rel_gap, abs_gap, max_t)
    sol = [];
    status = 1;

    % Attempt 1: standard intlinprog on scaled problem
    opts1 = optimoptions('intlinprog', ...
        'Display',              'off', ...
        'RelativeGapTolerance', rel_gap, ...
        'AbsoluteGapTolerance', abs_gap, ...
        'MaxTime',              max_t);
    try
        [sol, ~, flag] = intlinprog(f, 1:nv, A, b, Aeq, beq, lb, ub, opts1);
        if flag == 1
            status = 0;
            return;
        end
    catch
        % Fall through to Attempt 2 on internal intlinprog error (-1000@*)
    end

    % Attempt 2: disable presolve/cuts/heuristics (pure exact branch-and-bound)
    opts2 = optimoptions('intlinprog', ...
        'Display',              'off', ...
        'RelativeGapTolerance', rel_gap, ...
        'AbsoluteGapTolerance', abs_gap, ...
        'MaxTime',              max_t, ...
        'CutGeneration',        'none', ...
        'Heuristics',           'none', ...
        'IntegerPreprocess',    'none', ...
        'LPPreprocess',         'none');
    [sol, ~, flag] = intlinprog(f, 1:nv, A, b, Aeq, beq, lb, ub, opts2);
    status = double(flag ~= 1);
end
