function [s, theta, eps_rad, u, v] = compute_geometry(pos_along, cfg, pos_cross)
%COMPUTE_GEOMETRY  Exact 3D/2D link geometry from HAPS to ground points, Eq. (1).
%
%   [s, theta, eps_rad, u, v] = compute_geometry(pos_along, cfg) computes:
%     s       : slant range sqrt((p - x_nadir)^2 + H_e^2) [m]
%     theta   : polar off-boresight angle arctan(r_ground / H_e) [rad]
%     eps_rad : ground elevation angle pi/2 - theta [rad]
%     u       : along-corridor direction cosine sin(theta)*cos(phi) [-]
%     v       : cross-corridor direction cosine sin(theta)*sin(phi) [-]
%   using the effective platform height H_e = H - h_r (Section 1.2).
%
%   Optional third argument pos_cross [m] specifies cross-corridor offset
%   (default 0 for vehicles on the carriageway axis).

    if nargin < 3 || isempty(pos_cross)
        pos_cross = zeros(size(pos_along));
    end
    dx = pos_along - cfg.derived.x_nadir;
    dy = pos_cross;
    He = cfg.derived.H_e;

    r_ground = hypot(dx, dy);
    s        = hypot(r_ground, He);
    theta    = atan2(r_ground, He);
    eps_rad  = 0.5 * pi - theta;
    u        = dx ./ s;
    v        = dy ./ s;
end
