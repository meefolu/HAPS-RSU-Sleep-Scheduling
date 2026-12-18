function [L_up, l_lo, c_mat, V_cell] = compute_load_certificates(pos_m, cfg)
%COMPUTE_LOAD_CERTIFICATES  Exact sliding-window load bounds & neighbour coefficients, Eq. (33).
%
%   [L_up, l_lo, c_mat, V_cell] = compute_load_certificates(pos_m, cfg) computes:
%     L_up   : N x 1 integer vector, max_W |{v : u_v in W}| over all u-windows W of
%              width Theta_0 intersecting cell i (exact analytical event points)
%     l_lo   : N x 1 vector, V_i / (ceil(2*m_i) + 1) relaxation lower bound (Prop. 3)
%     c_mat  : N x N integer matrix, c_{ik} = max_W |{v in V_k : u_v in W}|
%     V_cell : N x 1 integer vector of vehicle counts per RSU cell

    N     = cfg.geom.N;
    d_RSU = cfg.geom.d_RSU;
    Th0   = cfg.derived.Theta_0;

    pos_col = pos_m(:);
    [~, ~, ~, u_veh] = compute_geometry(pos_col, cfg);
    [~, ~, ~, u_edges] = compute_geometry((0:N)' * d_RSU, cfg);

    m_cell = diff(u_edges) / Th0;
    cell_of = min(max(floor(pos_col / d_RSU) + 1, 1), N);
    V_cell = accumarray(cell_of, 1, [N, 1]);
    l_lo = V_cell ./ (ceil(2.0 * m_cell) + 1.0);

    u_sorted = sort(u_veh);
    u_by_cell = cell(N, 1);
    for k = 1:N
        u_by_cell{k} = sort(u_veh(cell_of == k));
    end

    L_up  = zeros(N, 1);
    c_mat = zeros(N, N);

    for i = 1:N
        w_min = u_edges(i) - Th0;
        w_max = u_edges(i + 1);

        % Exact candidate window left endpoints a in [w_min, w_max]:
        % Any maximum of |[a, a + Th0] \cap U| on [w_min, w_max] occurs at the
        % interval boundaries or when an element of U aligns with a or a + Th0.
        in_range_left  = u_sorted(u_sorted >= w_min & u_sorted <= w_max);
        in_range_right = u_sorted(u_sorted >= u_edges(i) & u_sorted <= w_max + Th0) - Th0;
        a_cand = unique([w_min; w_max; in_range_left; in_range_right]);
        a_cand = a_cand(a_cand >= w_min - 1.0e-15 & a_cand <= w_max + 1.0e-15);

        if ~isempty(u_sorted)
            cnt_all = sum(u_sorted.' <= a_cand + Th0, 2) - sum(u_sorted.' < a_cand, 2);
            L_up(i) = max(cnt_all);
        end

        % Candidate neighbour cells whose u-interval overlaps [w_min, w_max + Th0]
        k_first = max(1, find(u_edges(2:end) >= w_min, 1, 'first'));
        k_last  = min(N, find(u_edges(1:end-1) <= w_max + Th0, 1, 'last'));
        if ~isempty(k_first) && ~isempty(k_last)
            for k = k_first:k_last
                uk = u_by_cell{k};
                if isempty(uk)
                    continue;
                end
                cnt_k = sum(uk.' <= a_cand + Th0, 2) - sum(uk.' < a_cand, 2);
                c_mat(i, k) = max(cnt_k);
            end
        end
    end
end
