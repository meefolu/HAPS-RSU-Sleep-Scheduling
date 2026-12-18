function [is_day, elev_deg] = compute_solar_hours(lat_deg, doy, elev_min_deg)
%COMPUTE_SOLAR_HOURS  Solar elevation and direct-array daylight mask (Cooper declination).
%
%   [is_day, elev_deg] = compute_solar_hours(lat_deg, doy, elev_min_deg) returns
%   a 24 x 1 logical vector is_day (true when solar elevation at mid-hour h + 0.5
%   exceeds elev_min_deg) and the 24 x 1 solar elevation angles [deg].

    if nargin < 3 || isempty(elev_min_deg)
        elev_min_deg = 0.0;
    end
    validateattributes(lat_deg,      {'numeric'}, {'scalar', '>=', -90, '<=', 90});
    validateattributes(doy,          {'numeric'}, {'scalar', 'integer', '>=', 1, '<=', 366});
    validateattributes(elev_min_deg, {'numeric'}, {'scalar', '>=', 0, '<', 90});

    d2r = pi / 180.0;
    decl_rad = 23.45 * sin(2.0 * pi * (284 + doy) / 365.0) * d2r;
    hour_ang = 15.0 * ((0:23)' + 0.5 - 12.0) * d2r;
    phi_rad  = lat_deg * d2r;

    sin_el   = sin(phi_rad) * sin(decl_rad) + cos(phi_rad) * cos(decl_rad) * cos(hour_ang);
    elev_deg = asin(min(max(sin_el, -1.0), 1.0)) / d2r;
    is_day   = elev_deg > elev_min_deg;
end
