function adjusted = holm_bonferroni(p)
%HOLM_BONFERRONI Family-wise error adjusted p-values, Holm (1979) step-down.
%   adjusted = HOLM_BONFERRONI(p). Sort the m p-values, p_(1) <= ... <= p_(m); each becomes
%   p_(k) * (m - k + 1), then each is raised to the largest value at its rank or below, and
%   capped at 1. Calling every test with adjusted p < 0.05 significant keeps the chance of
%   even one false positive at or below 5%. Stricter than Benjamini-Hochberg, less strict
%   than Bonferroni. NaN p-values are left as NaN.
    adjusted = nan(size(p));
    ok = ~isnan(p);
    [sorted, order] = sort(p(ok));
    m = numel(sorted);
    values = min(1, cummax(sorted(:) .* (m - (1:m)' + 1)));
    out = zeros(m, 1);
    out(order) = values;
    adjusted(ok) = out;
end
