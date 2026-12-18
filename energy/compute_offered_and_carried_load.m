function [r_carried, r_offered, r_blocked, V_cell, P_cov_rsu] = compute_offered_and_carried_load(pos_m, cfg)
%COMPUTE_OFFERED_AND_CARRIED_LOAD  Terrestrial traffic load and admission coverage, Eqs. (2)-(3).
%
%   [r_carried, r_offered, r_blocked, V_cell, P_cov_rsu] = compute_offered_and_carried_load(pos_m, cfg)
%   computes per-RSU vehicle counts V_cell (N x 1), offered load r_offered = V_cell * rho0 [bit/s],
%   carried load r_carried = min(r_offered, C_RSU) [bit/s], blocked demand r_blocked [bit/s],
%   and terrestrial admission coverage P_cov_rsu (Eq. 3).

    N     = cfg.geom.N;
    d_RSU = cfg.geom.d_RSU;
    rho0  = cfg.traffic.rho0;
    C_RSU = cfg.traffic.C_RSU;

    pos_col = pos_m(:);
    if isempty(pos_col)
        V_cell = zeros(N, 1);
    else
        cell_of = min(max(floor(pos_col / d_RSU) + 1, 1), N);
        V_cell  = accumarray(cell_of, 1, [N, 1]);
    end

    r_offered = V_cell * rho0;
    r_carried = min(r_offered, C_RSU);
    r_blocked = r_offered - r_carried;

    total_veh = sum(V_cell);
    if total_veh == 0
        P_cov_rsu = 1.0;
    else
        P_cov_rsu = 1.0 - sum(r_blocked / rho0) / total_veh;
    end
end
