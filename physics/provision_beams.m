function [u_beams, K] = provision_beams(sleeping_cells, cfg)
%PROVISION_BEAMS  Contiguous -3 dB direction-cosine beam tiling, Eq. (8).
%
%   [u_beams, K] = provision_beams(sleeping_cells, cfg) partitions the sleeping
%   set into maximal contiguous blocks B(A_t), provisions K_b = ceil(Delta u_b / Theta_0)
%   beams per block, and places beam centres at equally spaced direction cosines
%   with spacing Delta_b = Delta u_b / K_b <= Theta_0 (outermost centres at
%   Delta_b / 2 inside the block boundaries).

    blocks = find_contiguous_blocks(sleeping_cells);
    u_beams = zeros(0, 1);
    Th0 = cfg.derived.Theta_0;
    d_RSU = cfg.geom.d_RSU;

    for b = 1:size(blocks, 1)
        p_left  = (blocks(b, 1) - 1) * d_RSU;
        p_right = blocks(b, 2) * d_RSU;
        [~, ~, ~, u_a] = compute_geometry(p_left, cfg);
        [~, ~, ~, u_b] = compute_geometry(p_right, cfg);
        du_b = u_b - u_a;
        K_b = ceil(du_b / Th0 - 1.0e-12);
        step_b = du_b / K_b;
        u_centers = u_a + step_b * ((0:K_b - 1)' + 0.5);
        u_beams = [u_beams; u_centers]; %#ok<AGROW>
    end
    K = numel(u_beams);
end
