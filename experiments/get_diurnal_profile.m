function [lambda_per_km, night_mask, hours] = get_diurnal_profile()
%GET_DIURNAL_PROFILE  24-hour vehicle density profile [veh/km] & night mask, Fig. 9 & Eq. (23).
%
%   [lambda_per_km, night_mask, hours] = get_diurnal_profile() returns:
%     lambda_per_km : 24 x 1 hourly vehicle linear densities in [2, 30] veh/km
%     night_mask    : 24 x 1 logical mask (true for 00:00-05:59 and 20:00-23:59)
%     hours         : 24 x 1 integer vector (0:23)'

    hours = (0:23)';
    lambda_per_km = [3; 2; 2; 2; 3; 6; 14; 26; 30; 22; 15; 14; ...
                     15; 16; 18; 22; 28; 30; 24; 16; 10; 7; 5; 4];
    night_mask = (hours < 6) | (hours >= 20);
end
