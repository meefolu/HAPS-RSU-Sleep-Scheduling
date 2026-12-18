function af_sq = compute_array_factor(du, M)
%COMPUTE_ARRAY_FACTOR  Normalised |AF|^2 of an M-element lambda/2 ULA, Eq. (4).
%
%   af_sq = compute_array_factor(du, M) evaluates
%     |AF_1(du)|^2 = ( sin(M * pi * du / 2) / (M * sin(pi * du / 2)) )^2
%   with exact limit 1.0 at integer multiples of 2 (grating-lobe/boresight
%   singularities). For a separable M x M planar array, the 2D array factor
%   squared is compute_array_factor(du, M) .* compute_array_factor(dv, M).

    s = sin(0.5 * pi * du);
    n = sin(0.5 * M * pi * du);
    is_singular = abs(s) < 1.0e-12;
    s_safe = s;
    s_safe(is_singular) = 1.0;
    af_sq = (n ./ (M * s_safe)) .^ 2;
    af_sq(is_singular) = 1.0;
end
