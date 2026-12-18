function m = compute_cell_masses(cfg)
%COMPUTE_CELL_MASSES  Beam demand mass m_i = Delta u_i / Theta_0 per RSU cell, Sec. 2.2.
%
%   m = compute_cell_masses(cfg) returns an N x 1 vector of dimensionless beam
%   demand masses m_i = integral_{U_i} nu(p) dp = (u_{i+1} - u_i) / Theta_0.

    edges_m = (0:cfg.geom.N)' * cfg.geom.d_RSU;
    [~, ~, ~, u_edges] = compute_geometry(edges_m, cfg);
    m = diff(u_edges) / cfg.derived.Theta_0;
end
