function stats = ci95_stats(x)
%CI95_STATS  Sample mean and 95% confidence interval half-width [mean, 1.96 * SE].

    v = x(isfinite(x));
    n = numel(v);
    if n == 0
        stats = [NaN, NaN];
    elseif n == 1
        stats = [v(1), NaN];
    else
        stats = [mean(v), 1.96 * std(v) / sqrt(n)];
    end
end
